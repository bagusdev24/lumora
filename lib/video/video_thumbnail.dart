/// The library thumbnail of a video project: the first clip as edited.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'video_canvas_math.dart';
import 'video_project.dart';

/// Draws [frame], a frame of the first clip, the way the project shows it.
Future<Uint8List?> renderVideoThumbnail(
  File frame,
  VideoProjectData data, {
  double longEdge = 320,
}) async {
  final codec = await instantiateImageCodec(await frame.readAsBytes());
  final Image image;
  try {
    image = (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
  final aspect = data.aspectRatio;
  final size = aspect >= 1
      ? Size(longEdge, math.max(1, longEdge / aspect))
      : Size(math.max(1, longEdge * aspect), longEdge);
  final clip = data.clips.first, crop = clip.look.crop;
  final turns = clip.look.quarterTurns;
  final place = placeClip(size, data.visibleSize(clip), fill: data.canvas.fill);
  final recorder = PictureRecorder();
  final target = Rect.fromCenter(
    center: Offset.zero,
    width: turns.isOdd ? place.height : place.width,
    height: turns.isOdd ? place.width : place.height,
  );
  Canvas(recorder)
    ..clipRect(Offset.zero & size)
    ..drawColor(const Color(0xFF000000), BlendMode.src)
    ..translate(place.center.dx, place.center.dy)
    ..rotate(turns * math.pi / 2)
    ..drawImageRect(
      image,
      Rect.fromLTRB(
        crop.left * image.width,
        crop.top * image.height,
        crop.right * image.width,
        crop.bottom * image.height,
      ),
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
  final picture = recorder.endRecording();
  final result = await picture.toImage(size.width.round(), size.height.round());
  try {
    final png = await result.toByteData(format: ImageByteFormat.png);
    return png == null ? null : Uint8List.sublistView(png);
  } finally {
    result.dispose();
    picture.dispose();
    image.dispose();
  }
}
