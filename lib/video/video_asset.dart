/// What Lumora knows about an imported video, and what it accepts.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../projects/project_model.dart' show isProjectId;

/// Starting limits, to be tuned on devices.
abstract final class VideoLimits {
  static const maxBytes = 2 * 1024 * 1024 * 1024;

  /// For one file and for the whole timeline.
  static const maxDurationUs = 30 * 60 * 1000000;
  static const minDurationUs = 100000;
  static const maxLongEdge = 4096, maxShortEdge = 2304;
  static const maxClips = 50;

  /// Files of one project, and their size together. Files of removed clips
  /// count until the project is closed, because undo can bring them back.
  static const maxAssets = maxClips;
  static const maxProjectBytes = 8 * 1024 * 1024 * 1024;

  /// Kept free beyond the file being written.
  static const storageReserve = 256 * 1024 * 1024;
}

enum VideoProblem {
  // About the file.
  unreadable,
  noVideo,
  protected,
  unsupportedVideo,
  unsupportedHdr,
  tooShort,
  tooLong,
  frameTooLarge,
  fileTooLarge,

  // About getting the file.
  cancelled,
  permissionDenied,
  inaccessible,
  insufficientStorage,
  interrupted,
  pickerUnavailable,
  failed;

  /// Reads a platform error code.
  static VideoProblem ofCode(String code) =>
      VideoProblem.values.asNameMap()[code] ??
      switch (code) {
        'unsupportedFormat' => unsupportedVideo,
        'invalidMedia' => unreadable,
        _ => failed,
      };
}

class VideoException implements Exception {
  const VideoException(this.problem);
  final VideoProblem problem;

  @override
  String toString() => 'VideoException(${problem.name})';
}

/// Measured by the native inspector. Null means the file or the device did
/// not say; it is never replaced with a guess.
@immutable
class VideoInfo {
  const VideoInfo({
    required this.durationUs,
    required this.width,
    required this.height,
    required this.rotation,
    required this.byteSize,
    required this.videoMime,
    this.container,
    this.videoDecoder = true,
    this.frameRate,
    this.hdr,
    this.hdrSupported = true,
    this.audioMime,
    this.audioDecoder = false,
    this.channels,
    this.sampleRate,
  });

  /// Reads an untrusted reply. Throws [VideoException].
  factory VideoInfo.fromPlatform(Object? reply) {
    if (reply is! Map) throw const VideoException(VideoProblem.unreadable);
    if (reply['videoMime'] == null) {
      throw const VideoException(VideoProblem.noVideo);
    }
    try {
      return VideoInfo.fromJson(reply);
    } on FormatException {
      throw const VideoException(VideoProblem.unreadable);
    }
  }

  /// Throws [FormatException].
  factory VideoInfo.fromJson(Map<Object?, Object?> map) {
    int whole(String key, int min, int max) {
      final v = map[key];
      if (v is! int || v < min || v > max) {
        throw FormatException('Invalid $key');
      }
      return v;
    }

    int? optional(String key, int max) =>
        map[key] == null ? null : whole(key, 1, max);
    String? mime(String key) {
      final v = map[key];
      if (v == null) return null;
      if (v is! String || v.length > 100) {
        throw FormatException('Invalid $key');
      }
      return v;
    }

    final rotation = map['rotation'] ?? 0;
    if (!const [0, 90, 180, 270].contains(rotation)) {
      throw const FormatException('Invalid rotation');
    }
    final fps = map['frameRate'];
    final known = fps is num && fps.isFinite && fps > 0 && fps <= 1000;
    return VideoInfo(
      durationUs: whole('durationUs', 1, 1 << 50),
      width: whole('width', 1, 1 << 16),
      height: whole('height', 1, 1 << 16),
      rotation: rotation as int,
      byteSize: whole('byteSize', 1, 1 << 50),
      container: mime('container'),
      videoMime: mime('videoMime') ?? (throw const FormatException('No video')),
      videoDecoder: map['videoDecoder'] == true,
      frameRate: known ? fps.toDouble() : null,
      hdr: map['hdr'] is bool ? map['hdr']! as bool : null,
      hdrSupported: map['hdrSupported'] == true,
      audioMime: mime('audioMime'),
      audioDecoder: map['audioDecoder'] == true,
      channels: optional('channels', 64),
      sampleRate: optional('sampleRate', 1 << 20),
    );
  }

  final int durationUs, byteSize;

  /// Upright size, after [rotation].
  final int width, height;

  /// Clockwise degrees a player must turn the stored picture.
  final int rotation;
  final String? container;
  final String videoMime;

  /// Whether the device offers a decoder for this exact track.
  final bool videoDecoder;
  final double? frameRate;
  final bool? hdr;

  /// Whether the device can convert HDR to SDR for export.
  final bool hdrSupported;
  final String? audioMime;
  final bool audioDecoder;
  final int? channels, sampleRate;

  /// Sound that can be played and exported.
  bool get hasAudio => audioMime != null && audioDecoder;

  /// Why this file cannot be edited here, or null.
  VideoProblem? problem() {
    if (!videoDecoder) return VideoProblem.unsupportedVideo;
    if (hdr == true && !hdrSupported) return VideoProblem.unsupportedHdr;
    if (byteSize > VideoLimits.maxBytes) return VideoProblem.fileTooLarge;
    if (durationUs < VideoLimits.minDurationUs) return VideoProblem.tooShort;
    if (durationUs > VideoLimits.maxDurationUs) return VideoProblem.tooLong;
    if (math.max(width, height) > VideoLimits.maxLongEdge ||
        math.min(width, height) > VideoLimits.maxShortEdge) {
      return VideoProblem.frameTooLarge;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'durationUs': durationUs,
    'width': width,
    'height': height,
    'rotation': rotation,
    'byteSize': byteSize,
    'container': ?container,
    'videoMime': videoMime,
    'videoDecoder': videoDecoder,
    'frameRate': ?frameRate,
    'hdr': ?hdr,
    'hdrSupported': hdrSupported,
    'audioMime': ?audioMime,
    'audioDecoder': audioDecoder,
    'channels': ?channels,
    'sampleRate': ?sampleRate,
  };
}

/// One imported file, owned by the project.
@immutable
class VideoAsset {
  VideoAsset({required this.id, required this.name, required this.info}) {
    if (!isProjectId(id)) throw const FormatException('Invalid asset ID');
    if (name.length > maxNameLength) {
      throw const FormatException('Name too long');
    }
  }

  static const maxNameLength = 120;

  final String id;

  /// Original file name, for display only. Never used as a path.
  final String name;
  final VideoInfo info;

  /// Name inside the project's `assets` folder.
  String get fileName => '$id.media';

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'info': info.toJson(),
  };

  static VideoAsset fromJson(Object? data) {
    if (data is! Map) throw const FormatException('Invalid asset');
    final id = data['id'], name = data['name'], info = data['info'];
    if (id is! String || name is! String || info is! Map) {
      throw const FormatException('Invalid asset');
    }
    return VideoAsset(id: id, name: name, info: VideoInfo.fromJson(info));
  }
}
