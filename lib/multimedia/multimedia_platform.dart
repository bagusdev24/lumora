/// Platform boundary for video and audio. Today it only asks the device what
/// it supports; playback and export commands join it in Phase 10B. Media never
/// crosses this channel, only validated references and small values.
library;

import 'package:flutter/services.dart';

import 'media_codecs.dart';
import 'video_export.dart';

/// A failed query throws [PlatformException]. It never looks like a device
/// that supports nothing.
abstract interface class MultimediaPlatform {
  Future<DeviceCodecs> codecs();

  /// Name of an encoder that accepts exactly this size, frame rate and
  /// bitrate, or null. A yes is the device's claim, not a tested export.
  Future<String?> videoEncoderFor(VideoExportSettings settings);
}

class AndroidMultimediaPlatform implements MultimediaPlatform {
  const AndroidMultimediaPlatform();

  static const _channel = MethodChannel('lumora/multimedia');

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // Not Android: nothing is supported.
    }
  }

  @override
  Future<DeviceCodecs> codecs() async =>
      DeviceCodecs.fromPlatform(await _call<Object>('codecs'));

  @override
  Future<String?> videoEncoderFor(VideoExportSettings settings) =>
      _call<String>('videoEncoderFor', {
        'mime': MediaCodecId.h264.mime,
        'width': settings.width,
        'height': settings.height,
        'fps': settings.fps,
        'bitrate': settings.videoBitrate,
      });
}
