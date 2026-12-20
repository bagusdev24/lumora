/// Full-resolution export: planning and pixel processing.
///
/// Export reuses the Phase 05 color engine ([PixelRenderer]) and applies
/// geometry to real source pixels in the order defined by [ImageGeometry]:
/// rotate, mirror, crop. Rotations and flips are exact pixel permutations, so
/// they never resample. The crop is then scaled once to the output size, effects
/// are rendered relative to the edit crop (as in the editor preview), and the
/// result is composed onto the output canvas for social sizes.
///
/// Everything here is pure Dart and synchronous so it can run in an isolate
/// and be tested against the preview pipeline.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Size;

import '../processing/adjustments.dart';
import '../text_cleaning.dart';
import '../processing/pixel_renderer.dart';
import '../workspace/image_geometry.dart';
import 'export_format.dart';

enum ResolutionChoice { original, long4096, long2048, long1080, custom }

extension ResolutionEdge on ResolutionChoice {
  int? get longEdge => switch (this) {
    ResolutionChoice.long4096 => 4096,
    ResolutionChoice.long2048 => 2048,
    ResolutionChoice.long1080 => 1080,
    _ => null,
  };
}

/// Convenient output sizes. They are starting points, not platform rules.
enum SocialPreset {
  square(1080, 1080),
  portrait(1080, 1350),
  story(1080, 1920),
  landscape(1920, 1080),
  portraitPhoto(1080, 1440),
  marketplace(2000, 2000);

  const SocialPreset(this.width, this.height);
  final int width;
  final int height;
}

/// How a photo meets a social canvas of another aspect ratio.
enum CompositionFit {
  /// Covers the canvas; the parts outside are trimmed, positioned by alignment.
  fill,

  /// Shows the whole photo; the remaining canvas uses the background.
  pad,
}

enum ExportBackground {
  white(255),
  black(0),
  transparent(null);

  const ExportBackground(this.level);
  final int? level;
}

class ExportSettings {
  const ExportSettings({
    this.format = ExportFormat.jpeg,
    this.quality = 90,
    this.resolution = ResolutionChoice.original,
    this.customLongEdge,
    this.social,
    this.fit = CompositionFit.fill,
    this.alignX = 0,
    this.alignY = 0,
    this.background = ExportBackground.white,
  });

  final ExportFormat format;

  /// JPEG quality, 1–100. Ignored by PNG, which is lossless.
  final int quality;
  final ResolutionChoice resolution;
  final int? customLongEdge;
  final SocialPreset? social;
  final CompositionFit fit;

  /// Position of a filled photo inside the canvas, -1 (start) to 1 (end).
  final double alignX;
  final double alignY;

  /// Canvas color for padding, and the flattening color for JPEG alpha.
  final ExportBackground background;

  /// Background actually used: JPEG cannot store transparency.
  ExportBackground get effectiveBackground =>
      background == ExportBackground.transparent && !format.supportsAlpha
      ? ExportBackground.white
      : background;

  ExportSettings copyWith({
    ExportFormat? format,
    int? quality,
    ResolutionChoice? resolution,
    int? customLongEdge,
    SocialPreset? social,
    bool clearSocial = false,
    CompositionFit? fit,
    double? alignX,
    double? alignY,
    ExportBackground? background,
  }) => ExportSettings(
    format: format ?? this.format,
    quality: quality ?? this.quality,
    resolution: resolution ?? this.resolution,
    customLongEdge: customLongEdge ?? this.customLongEdge,
    social: clearSocial ? null : social ?? this.social,
    fit: fit ?? this.fit,
    alignX: alignX ?? this.alignX,
    alignY: alignY ?? this.alignY,
    background: background ?? this.background,
  );
}

/// Pixel dimensions of an export, computed before any decoding.
class ExportPlan {
  const ExportPlan({
    required this.cropWidth,
    required this.cropHeight,
    required this.contentWidth,
    required this.contentHeight,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.offsetX,
    required this.offsetY,
    required this.decodeWidth,
    required this.decodeHeight,
    required this.decodeScale,
    required this.upscaled,
  });

  /// The edit crop at source resolution, in output orientation.
  final int cropWidth;
  final int cropHeight;

  /// The crop scaled to its size in the output.
  final int contentWidth;
  final int contentHeight;

  /// The encoded image size.
  final int canvasWidth;
  final int canvasHeight;

  /// Where the content's top-left corner sits on the canvas. Negative for
  /// filled social sizes, where the content extends past the canvas.
  final int offsetX;
  final int offsetY;

  /// Oriented source size requested from the decoder.
  final int decodeWidth;
  final int decodeHeight;
  final double decodeScale;

  /// True when output pixels are interpolated beyond the source resolution.
  final bool upscaled;

  /// Conservative peak of simultaneously held pixel buffers, in bytes:
  /// decoding (image plus byte copy), geometry, scaling, composition, and the
  /// platform encoder's bitmap. Decoder and encoder internals are not included.
  int get estimatedPeakBytes {
    final decoded = decodeWidth * decodeHeight * 4;
    final cropAtDecode =
        (cropWidth * decodeScale).ceil() *
        (cropHeight * decodeScale).ceil() *
        4;
    final content = contentWidth * contentHeight * 4;
    final intermediate = contentWidth * (cropHeight * decodeScale).ceil() * 4;
    final canvas = canvasWidth * canvasHeight * 4;
    return [
      2 * decoded,
      decoded + cropAtDecode,
      cropAtDecode + intermediate + content,
      content + canvas,
      2 * canvas,
    ].reduce(math.max);
  }
}

(int, int, int, int) _framePixels(ImageGeometry g, int width, int height) {
  final fw = g.quarterTurns.isOdd ? height : width;
  final fh = g.quarterTurns.isOdd ? width : height;
  final left = (g.crop.left * fw).round().clamp(0, fw - 1);
  final top = (g.crop.top * fh).round().clamp(0, fh - 1);
  final right = math.max(left + 1, (g.crop.right * fw).round().clamp(0, fw));
  final bottom = math.max(top + 1, (g.crop.bottom * fh).round().clamp(0, fh));
  return (left, top, right, bottom);
}

ExportPlan planExport(Size source, ImageGeometry g, ExportSettings settings) {
  final w = source.width.round(), h = source.height.round();
  final (l, t, r, b) = _framePixels(g, w, h);
  final cropW = r - l, cropH = b - t;
  final longest = math.max(cropW, cropH);
  final social = settings.social;
  double scale;
  int canvasW, canvasH;
  if (social != null) {
    final sx = social.width / cropW, sy = social.height / cropH;
    scale = settings.fit == CompositionFit.fill
        ? math.max(sx, sy)
        : math.min(sx, sy);
    canvasW = social.width;
    canvasH = social.height;
  } else {
    final target = switch (settings.resolution) {
      ResolutionChoice.original => longest,
      ResolutionChoice.custom => math.max(
        1,
        math.min(settings.customLongEdge ?? longest, longest),
      ),
      final choice => math.min(choice.longEdge!, longest),
    };
    scale = target / longest;
    canvasW = math.max(1, (cropW * scale).round());
    canvasH = math.max(1, (cropH * scale).round());
  }
  final contentW = social == null
      ? canvasW
      : math.max(1, (cropW * scale).round());
  final contentH = social == null
      ? canvasH
      : math.max(1, (cropH * scale).round());
  final decodeScale = math.min(1.0, scale * 1.5);
  int place(int canvas, int content, double align) =>
      ((canvas - content) * (align.clamp(-1.0, 1.0) + 1) / 2).round();
  return ExportPlan(
    cropWidth: cropW,
    cropHeight: cropH,
    contentWidth: contentW,
    contentHeight: contentH,
    canvasWidth: canvasW,
    canvasHeight: canvasH,
    offsetX: place(canvasW, contentW, settings.alignX),
    offsetY: place(canvasH, contentH, settings.alignY),
    decodeWidth: math.max(1, (w * decodeScale).round()),
    decodeHeight: math.max(1, (h * decodeScale).round()),
    decodeScale: decodeScale,
    upscaled: scale > 1 + 1e-9,
  );
}

/// The largest custom long edge whose estimated peak fits [budgetBytes], or
/// null when not even a 256 px export fits.
int? largestSafeLongEdge(
  Size source,
  ImageGeometry g,
  ExportSettings settings, {
  required int budgetBytes,
}) {
  ExportPlan plan(int edge) => planExport(
    source,
    g,
    settings.copyWith(
      resolution: ResolutionChoice.custom,
      customLongEdge: edge,
      clearSocial: true,
    ),
  );
  final full = plan(1 << 20);
  var high = math.max(full.canvasWidth, full.canvasHeight);
  var low = 256;
  if (plan(low).estimatedPeakBytes > budgetBytes) return null;
  if (plan(high).estimatedPeakBytes <= budgetBytes) return high;
  while (high - low > 1) {
    final mid = (low + high) ~/ 2;
    if (plan(mid).estimatedPeakBytes <= budgetBytes) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return low;
}

/// Applies [g]'s rotation, mirror, and crop to [src] as an exact permutation.
RgbaBuffer extractTransformed(RgbaBuffer src, ImageGeometry g) {
  final w = src.width, h = src.height;
  final fw = g.quarterTurns.isOdd ? h : w;
  final (l, t, r, b) = _framePixels(g, w, h);
  final ow = r - l, oh = b - t;
  final out = Uint8List(ow * oh * 4);
  final input = src.pixels;
  final q = g.quarterTurns;
  final flip = g.flipHorizontal;
  var o = 0;
  for (var y = 0; y < oh; y++) {
    final fy = t + y;
    for (var x = 0; x < ow; x++) {
      final fx0 = l + x;
      final fx = flip ? fw - 1 - fx0 : fx0;
      // Inverse of the clockwise rotation by q quarter turns.
      final int sx, sy;
      switch (q) {
        case 0:
          sx = fx;
          sy = fy;
        case 1:
          sx = fy;
          sy = h - 1 - fx;
        case 2:
          sx = w - 1 - fx;
          sy = h - 1 - fy;
        default:
          sx = w - 1 - fy;
          sy = fx;
      }
      final i = (sy * w + sx) * 4;
      out[o] = input[i];
      out[o + 1] = input[i + 1];
      out[o + 2] = input[i + 2];
      out[o + 3] = input[i + 3];
      o += 4;
    }
  }
  return RgbaBuffer(ow, oh, out);
}

/// Resizes with alpha-weighted area averaging when shrinking and bilinear
/// interpolation when enlarging. Separable: one horizontal and one vertical
/// pass.
RgbaBuffer resizeArea(RgbaBuffer src, int width, int height) {
  if (src.width == width && src.height == height) return src;
  final horizontal = _resizeAxis(
    src.pixels,
    src.width,
    src.height,
    width,
    true,
  );
  final vertical = _resizeAxis(horizontal, width, src.height, height, false);
  return RgbaBuffer(width, height, vertical);
}

/// Resamples along one axis. Colors are weighted by alpha so transparent
/// pixels do not darken edges.
Uint8List _resizeAxis(
  Uint8List input,
  int w,
  int h,
  int target,
  bool horizontal,
) {
  final srcLen = horizontal ? w : h;
  final lines = horizontal ? h : w;
  final outW = horizontal ? target : w;
  final out = Uint8List((horizontal ? target * h : w * target) * 4);
  // Precompute contributions per output sample.
  final starts = Int32List(target);
  final counts = Int32List(target);
  final weights = <Float64List>[];
  final ratio = srcLen / target;
  for (var i = 0; i < target; i++) {
    if (ratio >= 1) {
      final a = i * ratio, b = (i + 1) * ratio;
      final first = a.floor(), last = math.min(srcLen, b.ceil());
      final ws = Float64List(last - first);
      for (var s = first; s < last; s++) {
        ws[s - first] = math.min(b, s + 1.0) - math.max(a, s.toDouble());
      }
      starts[i] = first;
      counts[i] = last - first;
      weights.add(ws);
    } else {
      final center = (i + 0.5) * ratio - 0.5;
      final first = center.floor().clamp(0, srcLen - 1);
      final second = math.min(srcLen - 1, first + 1);
      final f = (center - first).clamp(0.0, 1.0);
      starts[i] = first;
      counts[i] = second == first ? 1 : 2;
      weights.add(
        second == first
            ? Float64List.fromList([1])
            : Float64List.fromList([1 - f, f]),
      );
    }
  }
  for (var line = 0; line < lines; line++) {
    for (var i = 0; i < target; i++) {
      var r = 0.0, g = 0.0, b = 0.0, a = 0.0, total = 0.0;
      final ws = weights[i];
      for (var k = 0; k < counts[i]; k++) {
        final s = starts[i] + k;
        final idx = (horizontal ? line * w + s : s * w + line) * 4;
        final weight = ws[k];
        final alpha = input[idx + 3] * weight;
        r += input[idx] * alpha;
        g += input[idx + 1] * alpha;
        b += input[idx + 2] * alpha;
        a += alpha;
        total += weight;
      }
      final o = (horizontal ? line * outW + i : i * outW + line) * 4;
      if (a > 0) {
        out[o] = (r / a + 0.5).toInt().clamp(0, 255);
        out[o + 1] = (g / a + 0.5).toInt().clamp(0, 255);
        out[o + 2] = (b / a + 0.5).toInt().clamp(0, 255);
      }
      out[o + 3] = (a / total + 0.5).toInt().clamp(0, 255);
    }
  }
  return out;
}

/// Renders the final export canvas from a decoded, oriented source.
///
/// [decoded] may be smaller than the source when [ExportPlan.decodeScale] is
/// below 1. [onProgress] receives measured fractions from 0 to 1.
RgbaBuffer renderExport(
  RgbaBuffer decoded,
  ExportPlan plan,
  ImageGeometry g,
  RenderRecipe recipe,
  ExportSettings settings, {
  void Function(double fraction)? onProgress,
}) {
  onProgress?.call(0);
  var content = extractTransformed(decoded, g);
  onProgress?.call(0.1);
  content = resizeArea(content, plan.contentWidth, plan.contentHeight);
  onProgress?.call(0.2);
  PixelRenderer(recipe).renderInPlace(
    content,
    frame: EffectFrame.fullFrame(
      plan.cropWidth.toDouble(),
      plan.cropHeight.toDouble(),
    ),
    onRows: (rows) => onProgress?.call(0.2 + 0.7 * rows / content.height),
  );
  final background = settings.effectiveBackground;
  RgbaBuffer canvas;
  if (plan.canvasWidth == content.width &&
      plan.canvasHeight == content.height &&
      plan.offsetX == 0 &&
      plan.offsetY == 0) {
    canvas = content;
  } else {
    final pixels = Uint8List(plan.canvasWidth * plan.canvasHeight * 4);
    final level = background.level;
    if (level != null) {
      pixels.fillRange(0, pixels.length, level);
    }
    canvas = RgbaBuffer(plan.canvasWidth, plan.canvasHeight, pixels);
    for (var y = 0; y < content.height; y++) {
      final cy = y + plan.offsetY;
      if (cy < 0 || cy >= canvas.height) continue;
      final x0 = math.max(0, -plan.offsetX);
      final x1 = math.min(content.width, canvas.width - plan.offsetX);
      if (x1 <= x0) continue;
      for (var x = x0; x < x1; x++) {
        final s = (y * content.width + x) * 4;
        final d = (cy * canvas.width + x + plan.offsetX) * 4;
        final alpha = content.pixels[s + 3];
        if (alpha == 255 || level == null) {
          pixels.setRange(d, d + 4, content.pixels, s);
        } else {
          for (var c = 0; c < 3; c++) {
            pixels[d + c] =
                ((content.pixels[s + c] * alpha + level * (255 - alpha)) / 255)
                    .round();
          }
          pixels[d + 3] = 255;
        }
      }
    }
  }
  if (!settings.format.supportsAlpha) {
    _flatten(canvas.pixels, background.level ?? 255);
  }
  onProgress?.call(1);
  return canvas;
}

void _flatten(Uint8List pixels, int level) {
  for (var i = 0; i < pixels.length; i += 4) {
    final a = pixels[i + 3];
    if (a == 255) continue;
    for (var c = 0; c < 3; c++) {
      pixels[i + c] = ((pixels[i + c] * a + level * (255 - a)) / 255).round();
    }
    pixels[i + 3] = 255;
  }
}

final _unsafeName = RegExp(r'[^\p{L}\p{N} _\-()]', unicode: true);
final _extension = RegExp(r'\.(jpe?g|png|webp|mp4)$', caseSensitive: false);

/// A safe output name with [format]'s extension, or empty when nothing usable
/// remains. Path separators, dots, and control characters are removed.
String cleanExportName(String input, ExportFormat format) {
  final base = stripUnsafeCharacters(input)
      .trim()
      .replaceAll(_extension, '')
      .replaceAll(_unsafeName, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (base.isEmpty) return '';
  final capped = base.length > 60 ? base.substring(0, 60).trim() : base;
  return '$capped.${format.extension}';
}
