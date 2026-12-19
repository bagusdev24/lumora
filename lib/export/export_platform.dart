/// Platform boundary for export: storage locations, device resources,
/// encoding, the Android gallery, and the share sheet.
///
/// Android implements everything through the `lumora/export` channel. Other
/// platforms (and widget tests) use [HostExportPlatform], which encodes PNG with
/// the Flutter engine and reports gallery saving and sharing as unavailable.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'export_format.dart';

class DeviceResources {
  const DeviceResources({
    required this.availableMemory,
    required this.freeStorage,
    this.lowMemory = false,
    this.gallerySupported = false,
    this.shareSupported = false,
  });

  /// Memory the system reports as available, in bytes, or null when unknown.
  final int? availableMemory;

  /// Free bytes on the volume that holds exports, or null when unknown.
  final int? freeStorage;
  final bool lowMemory;
  final bool gallerySupported;
  final bool shareSupported;

  /// Pixel-buffer budget for one export: half of available memory, capped.
  int get memoryBudget {
    final available = availableMemory;
    if (available == null) return 512 * 1024 * 1024;
    final half = available ~/ 2;
    return half.clamp(64 * 1024 * 1024, 1536 * 1024 * 1024);
  }
}

/// Raised by the platform with a stable [code].
class ExportPlatformException implements Exception {
  const ExportPlatformException(this.code, [this.detail]);

  /// One of `unsupported`, `insufficientStorage`, `encodeFailed`,
  /// `galleryFailed`, `shareFailed`, `unavailable`.
  final String code;
  final String? detail;

  @override
  String toString() => 'ExportPlatformException($code, $detail)';
}

abstract interface class ExportPlatform {
  Future<DeviceResources> resources();

  /// Encodes premultiplied RGBA8888 at [rawPath] into [outputPath].
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required ExportFormat format,
    required int quality,
    required String outputPath,
  });

  /// Publishes a finished file to the shared Pictures collection. Completes
  /// only after the platform confirms the item is visible to other apps.
  Future<void> saveToGallery({
    required String path,
    required String displayName,
    required ExportFormat format,
  });

  /// Opens the system share sheet for [path]. Completes when the sheet opened;
  /// what the user does next is not observable.
  Future<void> share({required String path, required ExportFormat format});

  /// Opens the system share sheet for a finished ZIP archive in the exports
  /// directory. Like [share], completing means only that the sheet opened.
  Future<void> shareArchive({required String path});
}

class AndroidExportPlatform implements ExportPlatform {
  const AndroidExportPlatform();

  static const _channel = MethodChannel('lumora/export');

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (error) {
      throw ExportPlatformException(error.code, error.message);
    } on MissingPluginException {
      throw const ExportPlatformException('unavailable');
    }
  }

  @override
  Future<DeviceResources> resources() async {
    final map = await _call<Map<Object?, Object?>>('resources');
    return DeviceResources(
      availableMemory: (map?['availableMemory'] as num?)?.toInt(),
      freeStorage: (map?['freeStorage'] as num?)?.toInt(),
      lowMemory: map?['lowMemory'] == true,
      gallerySupported: map?['gallerySupported'] == true,
      shareSupported: true,
    );
  }

  @override
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required ExportFormat format,
    required int quality,
    required String outputPath,
  }) => _call<void>('encode', {
    'rawPath': rawPath,
    'width': width,
    'height': height,
    'format': format.name,
    'quality': quality,
    'outputPath': outputPath,
  });

  @override
  Future<void> saveToGallery({
    required String path,
    required String displayName,
    required ExportFormat format,
  }) => _call<void>('saveToGallery', {
    'path': path,
    'displayName': displayName,
    'mimeType': format.mimeType,
  });

  @override
  Future<void> share({required String path, required ExportFormat format}) =>
      _call<void>('share', {'path': path, 'mimeType': format.mimeType});

  @override
  Future<void> shareArchive({required String path}) =>
      _call<void>('share', {'path': path, 'mimeType': 'application/zip'});
}

/// Engine-backed PNG encoding for non-Android hosts and tests. JPEG encoding,
/// the gallery, and sharing are reported as unsupported rather than faked.
class HostExportPlatform implements ExportPlatform {
  const HostExportPlatform({this.freeStorage, this.availableMemory});

  final int? freeStorage;
  final int? availableMemory;

  @override
  Future<DeviceResources> resources() async => DeviceResources(
    availableMemory: availableMemory,
    freeStorage: freeStorage,
  );

  @override
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required ExportFormat format,
    required int quality,
    required String outputPath,
  }) async {
    if (format != ExportFormat.png) {
      throw const ExportPlatformException('unsupported');
    }
    final pixels = await File(rawPath).readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw const ExportPlatformException('encodeFailed');
      await File(outputPath)
          .writeAsBytes(Uint8List.sublistView(data), flush: true);
    } finally {
      image.dispose();
    }
  }

  @override
  Future<void> saveToGallery({
    required String path,
    required String displayName,
    required ExportFormat format,
  }) async => throw const ExportPlatformException('unsupported');

  @override
  Future<void> share({
    required String path,
    required ExportFormat format,
  }) async => throw const ExportPlatformException('unsupported');

  @override
  Future<void> shareArchive({required String path}) async =>
      throw const ExportPlatformException('unsupported');
}
