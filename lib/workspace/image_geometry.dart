/// Non-destructive geometry parameters and their coordinate mapping.
///
/// Operation semantics, applied to the EXIF-oriented source:
///
/// 1. Rotate clockwise by [ImageGeometry.quarterTurns] × 90°.
/// 2. Mirror horizontally when [ImageGeometry.flipHorizontal] is set.
/// 3. Crop to [ImageGeometry.crop], normalized to the transformed frame.
///
/// Rotation and flips form the dihedral group of the square, so any sequence
/// is stored in this canonical form. A vertical flip equals a horizontal flip
/// plus a half turn. Crop rectangles move with every transform so they keep
/// covering the same source pixels. Full-resolution rendering in a later phase
/// applies the same order through [ImageGeometry.sourceRegion].
library;

import 'dart:math' as math;
import 'dart:ui';

enum CropAspect {
  original(null, null),
  free(null, null),
  square(1, 1),
  portrait4x5(4, 5),
  portrait3x4(3, 4),
  story9x16(9, 16),
  wide16x9(16, 9);

  const CropAspect(this.width, this.height);
  final int? width;
  final int? height;

  bool get isFixed => width != null;

  /// Fixed, non-square ratios turn with the image.
  bool get turnsWithImage => isFixed && width != height;
}

enum CropHandle { topLeft, topRight, bottomLeft, bottomRight }

const _unit = Rect.fromLTRB(0, 0, 1, 1);

/// Minimum crop edge in frame pixels.
const minimumCropPixels = 16.0;

class ImageGeometry {
  const ImageGeometry({
    this.quarterTurns = 0,
    this.flipHorizontal = false,
    this.crop = _unit,
    this.aspect = CropAspect.free,
    this.aspectTurned = false,
  }) : assert(quarterTurns >= 0 && quarterTurns < 4);

  static const identity = ImageGeometry();

  final int quarterTurns;
  final bool flipHorizontal;
  final Rect crop;
  final CropAspect aspect;

  /// True when a fixed ratio was turned by an odd number of rotations.
  final bool aspectTurned;

  bool get isIdentity => this == identity;

  Size frameSize(Size source) =>
      quarterTurns.isOdd ? Size(source.height, source.width) : source;

  ImageGeometry _copy({
    int? quarterTurns,
    bool? flipHorizontal,
    Rect? crop,
    CropAspect? aspect,
    bool? aspectTurned,
  }) {
    final nextAspect = aspect ?? this.aspect;
    return ImageGeometry(
      quarterTurns: quarterTurns ?? this.quarterTurns,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      crop: _clean(crop ?? this.crop),
      aspect: nextAspect,
      aspectTurned: nextAspect.turnsWithImage
          ? aspectTurned ?? this.aspectTurned
          : false,
    );
  }

  ImageGeometry rotateClockwise() => _copy(
    // R ∘ F^f ∘ R^q equals F^f ∘ R^(q ± 1) because F R F = R⁻¹.
    quarterTurns: (quarterTurns + (flipHorizontal ? 3 : 1)) % 4,
    crop: Rect.fromLTRB(1 - crop.bottom, crop.left, 1 - crop.top, crop.right),
    aspectTurned: !aspectTurned,
  );

  ImageGeometry flipHorizontally() => _copy(
    flipHorizontal: !flipHorizontal,
    crop: Rect.fromLTRB(1 - crop.right, crop.top, 1 - crop.left, crop.bottom),
  );

  ImageGeometry flipVertically() => _copy(
    flipHorizontal: !flipHorizontal,
    quarterTurns: (quarterTurns + 2) % 4,
    crop: Rect.fromLTRB(crop.left, 1 - crop.bottom, crop.right, 1 - crop.top),
  );

  /// Pixel width-to-height ratio enforced by [aspect], or null when free.
  double? aspectRatio(Size source) {
    if (aspect == CropAspect.free) return null;
    if (aspect == CropAspect.original) {
      final frame = frameSize(source);
      return frame.width / frame.height;
    }
    final ratio = aspect.width! / aspect.height!;
    return aspectTurned ? 1 / ratio : ratio;
  }

  /// Selects an aspect and fits the largest centered crop of that ratio.
  ImageGeometry withAspect(CropAspect value, Size source) {
    final next = _copy(aspect: value, aspectTurned: false);
    final ratio = next.aspectRatio(source);
    if (ratio == null) return next;
    final frame = frameSize(source);
    final frameRatio = frame.width / frame.height;
    final width = frameRatio > ratio ? ratio / frameRatio : 1.0;
    final height = frameRatio > ratio ? 1.0 : frameRatio / ratio;
    return next._copy(
      crop: Rect.fromCenter(
        center: const Offset(0.5, 0.5),
        width: width,
        height: height,
      ),
    );
  }

  ImageGeometry withCrop(Rect value, Size source) {
    final clamped = value.intersect(_unit);
    if (clamped.width <= 0 || clamped.height <= 0) return this;
    return _copy(crop: clamped);
  }

  /// The crop expressed in oriented source pixels.
  Rect sourceRegion(Size source) {
    var rect = crop;
    if (flipHorizontal) {
      rect = Rect.fromLTRB(
        1 - rect.right,
        rect.top,
        1 - rect.left,
        rect.bottom,
      );
    }
    for (var i = 0; i < quarterTurns; i++) {
      // Counter-clockwise turn, the inverse of the clockwise mapping.
      rect = Rect.fromLTRB(
        rect.top,
        1 - rect.right,
        rect.bottom,
        1 - rect.left,
      );
    }
    return Rect.fromLTRB(
      rect.left * source.width,
      rect.top * source.height,
      rect.right * source.width,
      rect.bottom * source.height,
    );
  }

  /// Output size of the configured crop at source resolution.
  Size outputSize(Size source) {
    final frame = frameSize(source);
    return Size(crop.width * frame.width, crop.height * frame.height);
  }

  @override
  bool operator ==(Object other) =>
      other is ImageGeometry &&
      other.quarterTurns == quarterTurns &&
      other.flipHorizontal == flipHorizontal &&
      other.crop == crop &&
      other.aspect == aspect &&
      other.aspectTurned == aspectTurned;

  @override
  int get hashCode =>
      Object.hash(quarterTurns, flipHorizontal, crop, aspect, aspectTurned);

  @override
  String toString() =>
      'ImageGeometry(turns: $quarterTurns, flip: $flipHorizontal, '
      'crop: $crop, aspect: ${aspect.name}, turned: $aspectTurned)';
}

/// Snaps floating-point noise so equal geometry compares equal.
Rect _clean(Rect rect) {
  double snap(double value) => (value * 1e9).roundToDouble() / 1e9;
  return Rect.fromLTRB(
    snap(rect.left).clamp(0, 1),
    snap(rect.top).clamp(0, 1),
    snap(rect.right).clamp(0, 1),
    snap(rect.bottom).clamp(0, 1),
  );
}

/// Translates a normalized crop and keeps it inside the frame.
Rect moveCrop(Rect crop, Offset delta) {
  final dx = (delta.dx).clamp(-crop.left, 1 - crop.right);
  final dy = (delta.dy).clamp(-crop.top, 1 - crop.bottom);
  return crop.shift(Offset(dx.toDouble(), dy.toDouble()));
}

/// Drags [handle] to [point] while the opposite corner stays anchored.
///
/// [frame] is the transformed frame in pixels. [ratio] is an optional pixel
/// width-to-height constraint.
Rect resizeCrop(
  Rect crop,
  CropHandle handle,
  Offset point, {
  required Size frame,
  double? ratio,
}) {
  final right =
      handle == CropHandle.topRight || handle == CropHandle.bottomRight;
  final down =
      handle == CropHandle.bottomLeft || handle == CropHandle.bottomRight;
  final anchor = Offset(
    right ? crop.left : crop.right,
    down ? crop.top : crop.bottom,
  );
  final maxWidth = (right ? 1 - anchor.dx : anchor.dx) * frame.width;
  final maxHeight = (down ? 1 - anchor.dy : anchor.dy) * frame.height;
  final minWidth = math.min(minimumCropPixels, maxWidth);
  final minHeight = math.min(minimumCropPixels, maxHeight);

  final px = point.dx.clamp(0.0, 1.0);
  final py = point.dy.clamp(0.0, 1.0);
  var width = ((right ? px - anchor.dx : anchor.dx - px) * frame.width).clamp(
    minWidth,
    maxWidth,
  );
  var height = ((down ? py - anchor.dy : anchor.dy - py) * frame.height).clamp(
    minHeight,
    maxHeight,
  );

  if (ratio != null) {
    if (width / height > ratio) {
      width = height * ratio;
    } else {
      height = width / ratio;
    }
    // Grow to the minimum along the ratio, then shrink into the frame.
    final grow = math.max(minWidth / width, minHeight / height);
    if (grow > 1) {
      width *= grow;
      height *= grow;
    }
    final shrink = math.min(maxWidth / width, maxHeight / height);
    if (shrink < 1) {
      width *= shrink;
      height *= shrink;
    }
  }

  final w = width / frame.width;
  final h = height / frame.height;
  return Rect.fromLTRB(
    right ? anchor.dx : anchor.dx - w,
    down ? anchor.dy : anchor.dy - h,
    right ? anchor.dx + w : anchor.dx,
    down ? anchor.dy + h : anchor.dy,
  );
}
