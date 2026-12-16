/// Non-destructive image import.
///
/// The Android side copies the selected content URI into application-private
/// storage and never writes to the source. This layer validates the private
/// copy, extracts metadata, and decodes a bounded preview. Every failure path
/// discards the private copy.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'media_inspection.dart';
import 'media_model.dart';

enum MediaSource { photoPicker, files }

/// A private working copy produced by the platform picker.
class PickedMedia {
  const PickedMedia({
    required this.id,
    required this.path,
    required this.byteSize,
    this.displayName,
    this.reportedMimeType,
  });

  final String id;
  final String path;
  final int byteSize;
  final String? displayName;

  /// Provider-reported MIME type. Informational; content is sniffed.
  final String? reportedMimeType;
}

abstract interface class MediaPickerPlatform {
  /// Opens the system picker. Returns null when the user cancels.
  Future<PickedMedia?> pick(MediaSource source, {required int maxBytes});

  /// Requests cancellation of an in-progress copy.
  Future<void> cancel();

  /// Deletes a private working copy created by [pick].
  Future<void> discard(String path);

  /// Deletes session imports left by an interrupted or terminated process.
  Future<int> cleanupAbandoned();
}

/// Android implementation backed by `MainActivity`'s media channel.
class AndroidMediaPicker implements MediaPickerPlatform {
  const AndroidMediaPicker();

  static const _channel = MethodChannel('lumora/media_import');

  @override
  Future<PickedMedia?> pick(MediaSource source, {required int maxBytes}) async {
    final Map<Object?, Object?>? result;
    try {
      result = await _channel.invokeMapMethod<Object?, Object?>('pick', {
        'source': source == MediaSource.photoPicker ? 'gallery' : 'files',
        'maxBytes': maxBytes,
      });
    } on PlatformException catch (error) {
      throw MediaImportException(_errorFor(error.code), error.message);
    } on MissingPluginException {
      throw const MediaImportException(MediaImportError.pickerUnavailable);
    }
    if (result == null) return null;
    return PickedMedia(
      id: result['id']! as String,
      path: result['path']! as String,
      byteSize: (result['byteSize']! as num).toInt(),
      displayName: result['displayName'] as String?,
      reportedMimeType: result['mimeType'] as String?,
    );
  }

  static MediaImportError _errorFor(String code) =>
      MediaImportError.values.firstWhere(
        (value) => value.name == code,
        orElse: () => MediaImportError.processingFailed,
      );

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      return;
    }
  }

  @override
  Future<void> discard(String path) async {
    try {
      await _channel.invokeMethod<void>('discard', {'path': path});
    } on MissingPluginException {
      return;
    }
  }

  @override
  Future<int> cleanupAbandoned() async {
    try {
      return await _channel.invokeMethod<int>('cleanup') ?? 0;
    } on MissingPluginException {
      return 0;
    }
  }
}

/// A validated import and its bounded preview. Owned by one screen at a time.
class ImportedMedia {
  ImportedMedia._(this.source, this.preview, this._discard);

  final SourceMedia source;

  /// Downscaled, orientation-correct preview. Separate from the source file.
  final ui.Image preview;
  final Future<void> Function(String path) _discard;
  bool _released = false;
  bool _transferred = false;

  bool get isReleased => _released;

  /// True once a project owns the source file. Releasing then only frees the
  /// preview, so session cleanup can never delete project media.
  bool get isTransferred => _transferred;

  /// Records that the working copy was moved into a project.
  void transferOwnership() => _transferred = true;

  /// Frees the preview and deletes the private working copy unless a project
  /// owns it. Idempotent.
  Future<void> release() async {
    if (_released) return;
    _released = true;
    preview.dispose();
    if (_transferred) return;
    try {
      await _discard(source.internalPath);
    } catch (error) {
      // The next launch's abandoned-import sweep removes the file.
      debugPrint('Lumora: working copy cleanup failed: $error');
    }
  }
}

class MediaImporter {
  MediaImporter(this.platform, {this.limits = const MediaImportLimits()});

  final MediaPickerPlatform platform;
  final MediaImportLimits limits;
  bool _busy = false;

  bool get isBusy => _busy;

  Future<void> cancel() => platform.cancel();

  /// Runs one import at a time. Throws [MediaImportException].
  Future<ImportedMedia> importImage(MediaSource source) async {
    if (_busy) {
      throw const MediaImportException(
        MediaImportError.processingFailed,
        'import already running',
      );
    }
    _busy = true;
    try {
      final picked = await platform.pick(source, maxBytes: limits.maxBytes);
      if (picked == null) {
        throw const MediaImportException(MediaImportError.cancelled);
      }
      try {
        return await _inspect(picked);
      } catch (_) {
        await platform.discard(picked.path);
        rethrow;
      }
    } finally {
      _busy = false;
    }
  }

  /// Validates and previews a project-owned source. The file is never deleted
  /// by the returned media, which is marked as transferred.
  Future<ImportedMedia> openOwned(String path, {String? displayName}) async {
    final file = File(path);
    final int length;
    try {
      length = await file.length();
    } on FileSystemException catch (error) {
      throw MediaImportException(MediaImportError.inaccessible, '$error');
    }
    final media = await _inspect(
      PickedMedia(
        id: 'project',
        path: path,
        byteSize: length,
        displayName: displayName,
      ),
    );
    media.transferOwnership();
    return media;
  }

  Future<ImportedMedia> _inspect(PickedMedia picked) async {
    final file = File(picked.path);
    final Uint8List bytes;
    try {
      final length = await file.length();
      if (length > limits.maxBytes) {
        throw const MediaImportException(MediaImportError.fileTooLarge);
      }
      bytes = await file.readAsBytes();
    } on FileSystemException catch (error) {
      throw MediaImportException(MediaImportError.inaccessible, '$error');
    }

    final format = sniffImageFormat(bytes);
    if (format == null) {
      throw MediaImportException(
        MediaImportError.unsupportedFormat,
        describeUnsupportedContainer(bytes) ?? picked.reportedMimeType,
      );
    }
    if (!isStructurallyComplete(bytes, format)) {
      throw const MediaImportException(MediaImportError.corrupted);
    }
    final orientation = readExifOrientation(bytes);

    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    try {
      try {
        descriptor = await ui.ImageDescriptor.encoded(buffer);
      } catch (error) {
        throw MediaImportException(MediaImportError.invalidMedia, '$error');
      }
      final width = descriptor.width;
      final height = descriptor.height;
      if (width <= 0 || height <= 0) {
        throw const MediaImportException(MediaImportError.invalidMedia);
      }
      if (width > limits.maxEdge ||
          height > limits.maxEdge ||
          width * height > limits.pixelLimitFor(format)) {
        throw const MediaImportException(MediaImportError.dimensionsTooLarge);
      }

      final preview = await _decodePreview(descriptor, width, height);
      final source = SourceMedia(
        id: picked.id,
        kind: MediaKind.image,
        format: format,
        displayName: sanitizeDisplayName(picked.displayName),
        byteSize: bytes.length,
        pixelWidth: width,
        pixelHeight: height,
        exifOrientation: orientation,
        importedAt: DateTime.now(),
        internalPath: picked.path,
      );
      return ImportedMedia._(source, preview, platform.discard);
    } finally {
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  Future<ui.Image> _decodePreview(
    ui.ImageDescriptor descriptor,
    int width,
    int height,
  ) async {
    final scale = math.min(
      1.0,
      limits.previewLongEdge / math.max(width, height),
    );
    ui.Codec? codec;
    try {
      codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (width * scale).round()),
        targetHeight: math.max(1, (height * scale).round()),
      );
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (error) {
      throw MediaImportException(MediaImportError.previewFailed, '$error');
    } finally {
      codec?.dispose();
    }
  }
}
