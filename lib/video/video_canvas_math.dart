/// Geometry shared by the preview and the crop tools.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../multimedia/timeline.dart';
import 'video_asset.dart';

/// Where a picture of size [visible] is drawn on [canvas], centred. The export
/// uses the same rule (`Presentation` fit, or fit with crop).
Rect placeClip(Size canvas, Size visible, {required bool fill}) {
  final x = canvas.width / visible.width, y = canvas.height / visible.height;
  final scale = fill ? math.max(x, y) : math.min(x, y);
  return Rect.fromCenter(
    center: canvas.center(Offset.zero),
    width: visible.width * scale,
    height: visible.height * scale,
  );
}

/// The largest centred crop that looks like [aspect] after the clip is
/// turned. Null means the whole picture.
Rect cropForAspect(
  VideoInfo info,
  double? aspect, {
  required int quarterTurns,
}) {
  if (aspect == null) return ClipLook.whole;
  final wanted = quarterTurns.isOdd ? 1 / aspect : aspect;
  final source = info.width / info.height;
  final w = math.min(1.0, wanted / source), h = math.min(1.0, source / wanted);
  return Rect.fromLTRB((1 - w) / 2, (1 - h) / 2, (1 + w) / 2, (1 + h) / 2);
}
