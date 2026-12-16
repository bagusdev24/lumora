/// CPU composition of an original foreground image and a real alpha mask.
/// Kept separate from widgets and the inference runtime.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../processing/pixel_renderer.dart';

enum ProductBackgroundKind { transparent, solid, linearGradient, image }

enum GradientAxis { horizontal, vertical }

class ProductBackground {
  const ProductBackground.transparent()
    : kind = ProductBackgroundKind.transparent,
      argb = 0,
      endArgb = 0,
      axis = GradientAxis.vertical,
      image = null,
      imageTransform = const ProductTransform();

  const ProductBackground.solid(this.argb)
    : kind = ProductBackgroundKind.solid,
      endArgb = argb,
      axis = GradientAxis.vertical,
      image = null,
      imageTransform = const ProductTransform();

  const ProductBackground.linearGradient(
    this.argb,
    this.endArgb, {
    this.axis = GradientAxis.vertical,
  }) : kind = ProductBackgroundKind.linearGradient,
       image = null,
       imageTransform = const ProductTransform();

  ProductBackground.image(
    this.image, {
    this.imageTransform = const ProductTransform(),
  }) : kind = ProductBackgroundKind.image,
       argb = 0,
       endArgb = 0,
       axis = GradientAxis.vertical;

  final ProductBackgroundKind kind;

  /// Packed ARGB color for a solid background.
  final int argb;
  final int endArgb;
  final GradientAxis axis;
  final RgbaBuffer? image;
  final ProductTransform imageTransform;
}

class ProductTransform {
  const ProductTransform({
    this.centerX = 0.5,
    this.centerY = 0.5,
    this.scale = 1,
    this.rotationRadians = 0,
  });

  final double centerX;
  final double centerY;
  final double scale;
  final double rotationRadians;

  ProductTransform copyWith({
    double? centerX,
    double? centerY,
    double? scale,
    double? rotationRadians,
  }) => ProductTransform(
    centerX: centerX ?? this.centerX,
    centerY: centerY ?? this.centerY,
    scale: scale ?? this.scale,
    rotationRadians: rotationRadians ?? this.rotationRadians,
  );

  @override
  bool operator ==(Object other) =>
      other is ProductTransform &&
      other.centerX == centerX &&
      other.centerY == centerY &&
      other.scale == scale &&
      other.rotationRadians == rotationRadians;

  @override
  int get hashCode => Object.hash(centerX, centerY, scale, rotationRadians);
}

class ProductShadow {
  const ProductShadow({
    this.opacity = 0,
    this.offsetX = 0,
    this.offsetY = 0,
    this.softness = 0,
    this.argb = 0xFF000000,
  });

  final double opacity;
  final double offsetX;
  final double offsetY;

  /// Blur radius as a fraction of the output's shorter edge (0–0.05).
  final double softness;
  final int argb;

  ProductShadow copyWith({
    double? opacity,
    double? offsetX,
    double? offsetY,
    double? softness,
    int? argb,
  }) => ProductShadow(
    opacity: opacity ?? this.opacity,
    offsetX: offsetX ?? this.offsetX,
    offsetY: offsetY ?? this.offsetY,
    softness: softness ?? this.softness,
    argb: argb ?? this.argb,
  );

  @override
  bool operator ==(Object other) =>
      other is ProductShadow &&
      other.opacity == opacity &&
      other.offsetX == offsetX &&
      other.offsetY == offsetY &&
      other.softness == softness &&
      other.argb == argb;

  @override
  int get hashCode => Object.hash(opacity, offsetX, offsetY, softness, argb);
}

/// A pure pixel operation; callers run large compositions in a worker isolate.
RgbaBuffer composeProduct({
  required RgbaBuffer foreground,
  required Uint8List mask,
  required int canvasWidth,
  required int canvasHeight,
  ProductBackground background = const ProductBackground.transparent(),
  ProductTransform transform = const ProductTransform(),
  ProductShadow shadow = const ProductShadow(),
}) {
  if (foreground.width <= 0 ||
      foreground.height <= 0 ||
      foreground.pixels.length != foreground.width * foreground.height * 4 ||
      mask.length != foreground.width * foreground.height ||
      canvasWidth <= 0 ||
      canvasHeight <= 0 ||
      canvasWidth * canvasHeight > 25 * 1000 * 1000 ||
      !transform.centerX.isFinite ||
      transform.centerX < 0 ||
      transform.centerX > 1 ||
      !transform.centerY.isFinite ||
      transform.centerY < 0 ||
      transform.centerY > 1 ||
      !transform.scale.isFinite ||
      transform.scale <= 0 ||
      transform.scale > 8 ||
      !transform.rotationRadians.isFinite ||
      !shadow.opacity.isFinite ||
      shadow.opacity < 0 ||
      shadow.opacity > 1 ||
      !shadow.offsetX.isFinite ||
      shadow.offsetX < -1 ||
      shadow.offsetX > 1 ||
      !shadow.offsetY.isFinite ||
      shadow.offsetY < -1 ||
      shadow.offsetY > 1 ||
      !shadow.softness.isFinite ||
      shadow.softness < 0 ||
      shadow.softness > 0.05 ||
      (background.kind == ProductBackgroundKind.image &&
          (background.image == null ||
              background.image!.width <= 0 ||
              background.image!.height <= 0 ||
              background.image!.pixels.length !=
                  background.image!.width * background.image!.height * 4 ||
              !background.imageTransform.centerX.isFinite ||
              background.imageTransform.centerX < 0 ||
              background.imageTransform.centerX > 1 ||
              !background.imageTransform.centerY.isFinite ||
              background.imageTransform.centerY < 0 ||
              background.imageTransform.centerY > 1 ||
              !background.imageTransform.scale.isFinite ||
              background.imageTransform.scale <= 0 ||
              background.imageTransform.scale > 8 ||
              !background.imageTransform.rotationRadians.isFinite))) {
    throw ArgumentError('Invalid composition dimensions or buffers');
  }
  final output = Uint8List(canvasWidth * canvasHeight * 4);
  final fit = math.min(
    canvasWidth / foreground.width,
    canvasHeight / foreground.height,
  );
  final drawScale = fit * transform.scale;
  final centerX = 0.5 + (canvasWidth - 1) * transform.centerX;
  final centerY = 0.5 + (canvasHeight - 1) * transform.centerY;
  final cosine = math.cos(transform.rotationRadians);
  final sine = math.sin(transform.rotationRadians);
  final blurRadius = (shadow.softness * math.min(canvasWidth, canvasHeight))
      .round();
  if (blurRadius > 128) {
    throw ArgumentError('Shadow softness exceeds output budget');
  }
  int? sourceIndex(double x, double y) {
    final dx = x + 0.5 - centerX;
    final dy = y + 0.5 - centerY;
    final sx =
        ((cosine * dx + sine * dy) / drawScale + (foreground.width - 1) / 2)
            .round();
    final sy =
        ((-sine * dx + cosine * dy) / drawScale + (foreground.height - 1) / 2)
            .round();
    if (sx < 0 || sy < 0 || sx >= foreground.width || sy >= foreground.height) {
      return null;
    }
    return sy * foreground.width + sx;
  }

  Uint8List? shadowMask;
  if (shadow.opacity > 0) {
    shadowMask = Uint8List(canvasWidth * canvasHeight);
    for (var y = 0; y < canvasHeight; y++) {
      for (var x = 0; x < canvasWidth; x++) {
        final index = sourceIndex(
          x - shadow.offsetX * (canvasWidth - 1),
          y - shadow.offsetY * (canvasHeight - 1),
        );
        if (index != null) {
          shadowMask[y * canvasWidth + x] =
              (foreground.pixels[index * 4 + 3] * mask[index] / 255).round();
        }
      }
    }
    if (blurRadius > 0) {
      shadowMask = _boxBlur(shadowMask, canvasWidth, canvasHeight, blurRadius);
    }
  }

  for (var y = 0; y < canvasHeight; y++) {
    for (var x = 0; x < canvasWidth; x++) {
      final out = (y * canvasWidth + x) * 4;
      final t = background.kind == ProductBackgroundKind.linearGradient
          ? background.axis == GradientAxis.vertical
                ? (canvasHeight == 1 ? 0.0 : y / (canvasHeight - 1))
                : (canvasWidth == 1 ? 0.0 : x / (canvasWidth - 1))
          : 0.0;
      int channel(int shift) =>
          (((background.argb >> shift) & 0xff) * (1 - t) +
                  ((background.endArgb >> shift) & 0xff) * t)
              .round();
      var bgA =
          background.kind == ProductBackgroundKind.transparent ||
              background.kind == ProductBackgroundKind.image
          ? 0.0
          : channel(24) / 255;
      var bgR = channel(16).toDouble();
      var bgG = channel(8).toDouble();
      var bgB = channel(0).toDouble();
      if (background.image case final image?) {
        final imageFit = math.max(
          canvasWidth / image.width,
          canvasHeight / image.height,
        );
        final imageScale = imageFit * background.imageTransform.scale;
        final imageX =
            0.5 + (canvasWidth - 1) * background.imageTransform.centerX;
        final imageY =
            0.5 + (canvasHeight - 1) * background.imageTransform.centerY;
        final angle = background.imageTransform.rotationRadians;
        final bx = x + 0.5 - imageX, by = y + 0.5 - imageY;
        final ix =
            ((math.cos(angle) * bx + math.sin(angle) * by) / imageScale +
                    (image.width - 1) / 2)
                .round();
        final iy =
            ((-math.sin(angle) * bx + math.cos(angle) * by) / imageScale +
                    (image.height - 1) / 2)
                .round();
        if (ix >= 0 && iy >= 0 && ix < image.width && iy < image.height) {
          final offset = (iy * image.width + ix) * 4;
          bgR = image.pixels[offset].toDouble();
          bgG = image.pixels[offset + 1].toDouble();
          bgB = image.pixels[offset + 2].toDouble();
          bgA = image.pixels[offset + 3] / 255;
        }
      }
      if (shadowMask != null) {
        final maskValue = shadowMask[y * canvasWidth + x];
        if (maskValue > 0) {
          final shadowAlpha =
              maskValue /
              255 *
              shadow.opacity *
              ((shadow.argb >> 24) & 0xff) /
              255;
          final combined = shadowAlpha + bgA * (1 - shadowAlpha);
          if (combined > 0) {
            bgR =
                (((shadow.argb >> 16) & 0xff) * shadowAlpha +
                    bgR * bgA * (1 - shadowAlpha)) /
                combined;
            bgG =
                (((shadow.argb >> 8) & 0xff) * shadowAlpha +
                    bgG * bgA * (1 - shadowAlpha)) /
                combined;
            bgB =
                ((shadow.argb & 0xff) * shadowAlpha +
                    bgB * bgA * (1 - shadowAlpha)) /
                combined;
            bgA = combined;
          }
        }
      }
      final dx = x + 0.5 - centerX;
      final dy = y + 0.5 - centerY;
      final sx =
          (cosine * dx + sine * dy) / drawScale + (foreground.width - 1) / 2;
      final sy =
          (-sine * dx + cosine * dy) / drawScale + (foreground.height - 1) / 2;
      var fgA = 0.0;
      var premR = 0.0, premG = 0.0, premB = 0.0;
      if (sx >= -0.5 &&
          sy >= -0.5 &&
          sx <= foreground.width - 0.5 &&
          sy <= foreground.height - 0.5) {
        final px = sx.clamp(0.0, (foreground.width - 1).toDouble());
        final py = sy.clamp(0.0, (foreground.height - 1).toDouble());
        final x0 = px.floor(), y0 = py.floor();
        final x1 = math.min(x0 + 1, foreground.width - 1);
        final y1 = math.min(y0 + 1, foreground.height - 1);
        final fx = px - x0, fy = py - y0;
        for (final (ix, iy, weight) in [
          (x0, y0, (1 - fx) * (1 - fy)),
          (x1, y0, fx * (1 - fy)),
          (x0, y1, (1 - fx) * fy),
          (x1, y1, fx * fy),
        ]) {
          if (weight == 0) continue;
          final index = iy * foreground.width + ix;
          final offset = index * 4;
          final a =
              foreground.pixels[offset + 3] *
              mask[index] /
              (255 * 255) *
              weight;
          fgA += a;
          premR += foreground.pixels[offset] * a;
          premG += foreground.pixels[offset + 1] * a;
          premB += foreground.pixels[offset + 2] * a;
        }
      }
      final alpha = fgA + bgA * (1 - fgA);
      if (alpha == 0) continue;
      output[out] = ((premR + bgR * bgA * (1 - fgA)) / alpha).round().clamp(
        0,
        255,
      );
      output[out + 1] = ((premG + bgG * bgA * (1 - fgA)) / alpha).round().clamp(
        0,
        255,
      );
      output[out + 2] = ((premB + bgB * bgA * (1 - fgA)) / alpha).round().clamp(
        0,
        255,
      );
      output[out + 3] = (alpha * 255).round().clamp(0, 255);
    }
  }
  return RgbaBuffer(canvasWidth, canvasHeight, output);
}

Uint8List _boxBlur(Uint8List source, int width, int height, int radius) {
  final temporary = Uint8List(source.length);
  final result = Uint8List(source.length);
  final diameter = radius * 2 + 1;
  for (var y = 0; y < height; y++) {
    var sum = 0;
    for (var x = 0; x <= radius && x < width; x++) {
      sum += source[y * width + x];
    }
    for (var x = 0; x < width; x++) {
      temporary[y * width + x] = (sum / diameter).round();
      if (x - radius >= 0) sum -= source[y * width + x - radius];
      if (x + radius + 1 < width) sum += source[y * width + x + radius + 1];
    }
  }
  for (var x = 0; x < width; x++) {
    var sum = 0;
    for (var y = 0; y <= radius && y < height; y++) {
      sum += temporary[y * width + x];
    }
    for (var y = 0; y < height; y++) {
      result[y * width + x] = (sum / diameter).round();
      if (y - radius >= 0) sum -= temporary[(y - radius) * width + x];
      if (y + radius + 1 < height) {
        sum += temporary[(y + radius + 1) * width + x];
      }
    }
  }
  return result;
}
