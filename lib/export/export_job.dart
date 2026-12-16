/// One export from a project's source file to an encoded image.
///
/// Stages report real work: decoding and encoding are indeterminate because
/// the engine and the platform encoder do not report progress; rendering
/// reports finished rows from the worker isolate. Cancellation kills the
/// worker immediately; during platform encoding it takes effect when the
/// encoder returns, and the output is then deleted. A result is published (the
/// final file name appears) only after the encoder finished and the file was
/// renamed into place, so a partial file is never presented as an export.
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../processing/adjustments.dart';
import '../processing/pixel_renderer.dart';
import '../workspace/image_geometry.dart';
import 'export_format.dart';
import 'export_pipeline.dart';
import 'export_platform.dart';

enum ExportStage {
  preparing,
  decoding,
  rendering,
  encoding,
  finalizing,
  completed,
  cancelled,
  failed,
}

enum ExportFailure {
  missingSource,
  insufficientStorage,
  insufficientMemory,
  decodeFailed,
  encodeFailed,
  unsupportedFormat,
  failed,
}

class ExportResult {
  const ExportResult({
    required this.file,
    required this.format,
    required this.width,
    required this.height,
    required this.byteSize,
  });

  final File file;
  final ExportFormat format;
  final int width;
  final int height;
  final int byteSize;

  String get fileName => file.uri.pathSegments.last;
}

/// Bytes kept free beyond the export's own files.
const exportStorageReserve = 32 * 1024 * 1024;

class ExportJob extends ChangeNotifier {
  ExportJob({
    required this.source,
    required this.sourceSize,
    required this.geometry,
    required this.recipe,
    required this.settings,
    required this.fileName,
    required this.exportsDir,
    required this.platform,
  }) : plan = planExport(sourceSize, geometry, settings);

  final File source;
  final ui.Size sourceSize;
  final ImageGeometry geometry;
  final RenderRecipe recipe;
  final ExportSettings settings;

  /// Cleaned name including the extension.
  final String fileName;
  final Directory exportsDir;
  final ExportPlatform platform;
  final ExportPlan plan;

  ExportStage _stage = ExportStage.preparing;
  double? _progress;
  ExportFailure? _failure;
  ExportResult? _result;
  bool _cancelRequested = false;
  Isolate? _worker;
  final Stopwatch elapsed = Stopwatch();

  ExportStage get stage => _stage;

  /// Measured progress of the current stage, or null when indeterminate.
  double? get progress => _progress;
  ExportFailure? get failure => _failure;
  ExportResult? get result => _result;
  bool get isRunning => switch (_stage) {
    ExportStage.completed ||
    ExportStage.cancelled ||
    ExportStage.failed => false,
    _ => true,
  };

  void _set(ExportStage stage, [double? progress]) {
    _stage = stage;
    _progress = progress;
    notifyListeners();
  }

  void cancel() {
    if (!isRunning || _cancelRequested) return;
    _cancelRequested = true;
    _worker?.kill(priority: Isolate.immediate);
    notifyListeners();
  }

  bool get cancelRequested => _cancelRequested;

  Future<void> run() async {
    elapsed.start();
    final work = Directory('${exportsDir.path}/.work');
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final raw = File('${work.path}/$stamp.rgba');
    final partial = File('${work.path}/$stamp.part');
    try {
      _set(ExportStage.preparing);
      await work.create(recursive: true);
      if (!await source.exists()) throw ExportFailure.missingSource;
      final canvasBytes = plan.canvasWidth * plan.canvasHeight * 4;
      // Unknown free space is checked again by the writes themselves.
      final free = await _freeStorage();
      if (free != null && free < canvasBytes * 2 + exportStorageReserve) {
        throw ExportFailure.insufficientStorage;
      }
      _checkCancel();

      _set(ExportStage.decoding);
      final decoded = await _decode();
      _checkCancel();

      _set(ExportStage.rendering, 0);
      await _render(decoded, raw);
      _checkCancel();

      _set(ExportStage.encoding);
      try {
        await platform.encode(
          rawPath: raw.path,
          width: plan.canvasWidth,
          height: plan.canvasHeight,
          format: settings.format,
          quality: settings.quality,
          outputPath: partial.path,
        );
      } on ExportPlatformException catch (error) {
        throw switch (error.code) {
          'unsupported' => ExportFailure.unsupportedFormat,
          'insufficientStorage' => ExportFailure.insufficientStorage,
          _ => ExportFailure.encodeFailed,
        };
      }
      await _delete(raw);
      _checkCancel();

      _set(ExportStage.finalizing);
      final target = await _uniqueTarget();
      await partial.rename(target.path);
      _result = ExportResult(
        file: target,
        format: settings.format,
        width: plan.canvasWidth,
        height: plan.canvasHeight,
        byteSize: await target.length(),
      );
      elapsed.stop();
      _set(ExportStage.completed);
    } on _Cancelled {
      elapsed.stop();
      _set(ExportStage.cancelled);
    } on ExportFailure catch (failure) {
      elapsed.stop();
      _failure = failure;
      _set(ExportStage.failed);
    } on Object catch (error) {
      debugPrint('Lumora: export failed: ${error.runtimeType}');
      elapsed.stop();
      _failure = error is FileSystemException && _isNoSpace(error)
          ? ExportFailure.insufficientStorage
          : ExportFailure.failed;
      _set(ExportStage.failed);
    } finally {
      _worker = null;
      await _delete(raw);
      await _delete(partial);
    }
  }

  Future<int?> _freeStorage() async {
    try {
      return (await platform.resources()).freeStorage;
    } on ExportPlatformException {
      return null;
    }
  }

  static bool _isNoSpace(FileSystemException error) =>
      error.osError?.errorCode == 28 ||
      (error.osError?.message.contains('No space') ?? false);

  void _checkCancel() {
    if (_cancelRequested) throw const _Cancelled();
  }

  Future<RgbaBuffer> _decode() async {
    final bytes = await source.readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      // The engine reports and decodes EXIF-oriented dimensions.
      if (descriptor.width != sourceSize.width.round() ||
          descriptor.height != sourceSize.height.round()) {
        throw ExportFailure.decodeFailed;
      }
      codec = await descriptor.instantiateCodec(
        targetWidth: plan.decodeWidth,
        targetHeight: plan.decodeHeight,
      );
      image = (await codec.getNextFrame()).image;
      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (data == null) throw ExportFailure.decodeFailed;
      return RgbaBuffer(image.width, image.height, Uint8List.sublistView(data));
    } on ExportFailure {
      rethrow;
    } on Object {
      throw ExportFailure.decodeFailed;
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  Future<void> _render(RgbaBuffer decoded, File raw) async {
    final port = ReceivePort();
    final done = Completer<void>();
    final exit = ReceivePort();
    final error = ReceivePort();
    port.listen((message) {
      if (message is double) {
        _progress = message;
        notifyListeners();
      } else if (message == 'done' && !done.isCompleted) {
        done.complete();
      }
    });
    exit.listen((_) {
      if (!done.isCompleted) {
        done.completeError(
          _cancelRequested ? const _Cancelled() : ExportFailure.failed,
        );
      }
    });
    error.listen((e) {
      if (!done.isCompleted) done.completeError(ExportFailure.failed);
    });
    try {
      _worker = await Isolate.spawn(
        _renderWorker,
        _RenderRequest(
          port.sendPort,
          TransferableTypedData.fromList([decoded.pixels]),
          decoded.width,
          decoded.height,
          plan,
          geometry,
          recipe,
          settings,
          raw.path,
        ),
        onExit: exit.sendPort,
        onError: error.sendPort,
        errorsAreFatal: true,
      );
      if (_cancelRequested) _worker?.kill(priority: Isolate.immediate);
      await done.future;
    } finally {
      port.close();
      exit.close();
      error.close();
    }
  }

  Future<File> _uniqueTarget() async {
    final dot = fileName.lastIndexOf('.');
    final base = fileName.substring(0, dot);
    final ext = fileName.substring(dot);
    var candidate = File('${exportsDir.path}/$fileName');
    for (var i = 2; await candidate.exists(); i++) {
      candidate = File('${exportsDir.path}/$base ($i)$ext');
    }
    return candidate;
  }

  static Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The launch sweep of the work directory removes leftovers.
    }
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

class _RenderRequest {
  const _RenderRequest(
    this.reply,
    this.pixels,
    this.width,
    this.height,
    this.plan,
    this.geometry,
    this.recipe,
    this.settings,
    this.rawPath,
  );

  final SendPort reply;
  final TransferableTypedData pixels;
  final int width;
  final int height;
  final ExportPlan plan;
  final ImageGeometry geometry;
  final RenderRecipe recipe;
  final ExportSettings settings;
  final String rawPath;
}

void _renderWorker(_RenderRequest request) {
  final decoded = RgbaBuffer(
    request.width,
    request.height,
    request.pixels.materialize().asUint8List(),
  );
  var last = -1.0;
  final canvas = renderExport(
    decoded,
    request.plan,
    request.geometry,
    request.recipe,
    request.settings,
    onProgress: (fraction) {
      if (fraction - last >= 0.02 || fraction == 1) {
        last = fraction;
        request.reply.send(fraction);
      }
    },
  );
  // Platform encoders read premultiplied pixels.
  premultiplyInPlace(canvas.pixels);
  final file = File(request.rawPath).openSync(mode: FileMode.write);
  try {
    file.writeFromSync(canvas.pixels);
    file.flushSync();
  } finally {
    file.closeSync();
  }
  request.reply.send('done');
}

/// Removes leftover work files and exports older than [maxAge].
Future<int> sweepExports(
  Directory exportsDir, {
  Duration maxAge = const Duration(days: 1),
}) async {
  if (!await exportsDir.exists()) return 0;
  var removed = 0;
  final now = DateTime.now();
  await for (final entity in exportsDir.list(followLinks: false)) {
    if (entity is Directory && entity.path.endsWith('/.work')) {
      await entity.delete(recursive: true);
      removed++;
    } else if (entity is File) {
      final modified = await entity.lastModified();
      if (now.difference(modified) > maxAge) {
        await entity.delete();
        removed++;
      }
    }
  }
  return removed;
}

/// Bytes used by temporary exports.
Future<int> exportsUsage(Directory exportsDir) async {
  if (!await exportsDir.exists()) return 0;
  var total = 0;
  await for (final entity in exportsDir.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is File) total += await entity.length();
  }
  return total;
}

/// Deletes every temporary export. Gallery copies are separate and kept.
Future<void> clearExports(Directory exportsDir) async {
  if (await exportsDir.exists()) await exportsDir.delete(recursive: true);
}
