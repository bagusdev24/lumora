/// The first export target: MP4 with H.264 video and AAC audio.
///
/// Settings are never adjusted behind the person's back. Every problem is
/// returned so the screen can name it and offer a choice.
library;

import 'dart:math' as math;

enum ExportIssue {
  /// H.264 4:2:0 needs even sides.
  oddDimensions,
  tooLarge,
  upscales,
  frameRate,
  raisesFrameRate,
  bitrate,
}

class VideoExportSettings {
  const VideoExportSettings({
    required this.width,
    required this.height,
    required this.fps,
    this._videoBitrate,
    this.audioBitrate = 192000,
  });

  static const maxLongEdge = 1920, maxShortEdge = 1080;
  static const frameRates = {24, 30, 60};
  static const minBitrate = 500000, maxBitrate = 50000000;

  final int width, height, fps;
  final int? _videoBitrate;
  final int audioBitrate;

  /// Starting values to be tuned on devices: 5 Mbps up to 720p and 10 Mbps
  /// above, half as much again at 60 fps.
  int get videoBitrate {
    final base = math.min(width, height) <= 720 ? 5000000 : 10000000;
    return _videoBitrate ?? (fps > 30 ? base * 3 ~/ 2 : base);
  }

  /// Problems that need no device to find. The source size is the visible,
  /// rotated and cropped part.
  Set<ExportIssue> issues({
    required int sourceWidth,
    required int sourceHeight,
    required double sourceFps,
  }) {
    final long = math.max(width, height), short = math.min(width, height);
    return {
      if (width.isOdd || height.isOdd) ExportIssue.oddDimensions,
      if (long > maxLongEdge || short > maxShortEdge || short <= 0)
        ExportIssue.tooLarge,
      if (long > math.max(sourceWidth, sourceHeight) ||
          short > math.min(sourceWidth, sourceHeight))
        ExportIssue.upscales,
      if (!frameRates.contains(fps))
        ExportIssue.frameRate
      // 29.97 counts as 30.
      else if (fps > sourceFps + .5)
        ExportIssue.raisesFrameRate,
      if (videoBitrate < minBitrate || videoBitrate > maxBitrate)
        ExportIssue.bitrate,
    };
  }

  /// Output size for the storage check, with 10% for the container and for
  /// encoders that overshoot.
  int estimatedBytes(int durationUs) =>
      (videoBitrate + audioBitrate) * durationUs ~/ 8000000 * 11 ~/ 10;
}
