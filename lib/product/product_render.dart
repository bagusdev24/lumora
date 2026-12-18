/// The single Product Studio rendering contract, shared by the editor preview,
/// template previews, thumbnails, and full-resolution export.
///
/// Order: foreground light and color adjustments on the original pixels, the
/// coverage mask rasterized at the foreground's resolution, then composition
/// onto the canvas. All geometry is normalized, so only resolution differs
/// between preview and export.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../export/export_format.dart';
import '../processing/pixel_renderer.dart';
import 'product_composition.dart';
import 'product_edit.dart';
import 'product_mask.dart';

RgbaBuffer renderProduct({
  required RgbaBuffer foreground,
  required MaskDocument mask,
  required ProductEdit edit,
  required int canvasWidth,
  required int canvasHeight,
  RgbaBuffer? backgroundImage,
  bool includeBackground = true,
}) {
  return composeMaskedProduct(
    foreground: foreground,
    coverage: mask.render(foreground.width, foreground.height),
    edit: edit,
    canvasWidth: canvasWidth,
    canvasHeight: canvasHeight,
    backgroundImage: backgroundImage,
    includeBackground: includeBackground,
  );
}

/// Shared composition stage for freshly rasterized and cached coverage.
RgbaBuffer composeMaskedProduct({
  required RgbaBuffer foreground,
  required Uint8List coverage,
  required ProductEdit edit,
  required int canvasWidth,
  required int canvasHeight,
  RgbaBuffer? backgroundImage,
  bool includeBackground = true,
}) {
  var subject = foreground;
  final renderer = PixelRenderer(edit.foregroundRecipe);
  if (!renderer.isIdentity) {
    subject = renderer.render(
      foreground,
      frame: EffectFrame.fullFrame(
        foreground.width.toDouble(),
        foreground.height.toDouble(),
      ),
    );
  }
  return composeProduct(
    foreground: subject,
    mask: coverage,
    canvasWidth: canvasWidth,
    canvasHeight: canvasHeight,
    background: includeBackground
        ? edit.background.toComposition(backgroundImage)
        : const ProductBackground.transparent(),
    transform: edit.transform,
    shadow: edit.shadow,
  );
}

/// The canvas size for an output whose long edge is [longEdge], keeping the
/// edit's aspect ratio.
(int, int) productCanvasSize(ProductEdit edit, {int? longEdge}) {
  final long = math.max(edit.canvasWidth, edit.canvasHeight);
  final scale = (longEdge ?? long) / long;
  return (
    math.max(1, (edit.canvasWidth * scale).round()),
    math.max(1, (edit.canvasHeight * scale).round()),
  );
}

class ProductExportPlan {
  const ProductExportPlan({
    required this.canvasWidth,
    required this.canvasHeight,
    required this.decodeWidth,
    required this.decodeHeight,
    required this.upscaled,
  });

  final int canvasWidth;
  final int canvasHeight;

  /// Foreground size requested from the decoder: the product's drawn size,
  /// never more than the source.
  final int decodeWidth;
  final int decodeHeight;

  /// True when the product is drawn larger than its source pixels.
  final bool upscaled;

  /// Conservative peak of simultaneously held buffers in bytes: decoded
  /// foreground (plus adjusted copy and coverage), canvas, shadow mask, and
  /// the premultiplied copy sent to the encoder. Background image excluded.
  int get estimatedPeakBytes {
    final foreground = decodeWidth * decodeHeight;
    final canvas = canvasWidth * canvasHeight;
    return foreground * 4 * 2 + foreground * 9 + canvas * (4 * 2 + 1);
  }
}

ProductExportPlan planProductExport(
  ProductEdit edit, {
  required int sourceWidth,
  required int sourceHeight,
  int? longEdge,
}) {
  final (canvasW, canvasH) = productCanvasSize(edit, longEdge: longEdge);
  final fit = math.min(canvasW / sourceWidth, canvasH / sourceHeight);
  final drawn = fit * edit.transform.scale;
  final decode = math.min(1.0, drawn);
  return ProductExportPlan(
    canvasWidth: canvasW,
    canvasHeight: canvasH,
    decodeWidth: math.max(1, (sourceWidth * decode).round()),
    decodeHeight: math.max(1, (sourceHeight * decode).round()),
    upscaled: drawn > 1 + 1e-9,
  );
}

/// Straight-alpha copy with every pixel's alpha set from the coverage mask,
/// for the mask editor's cutout view.
RgbaBuffer applyCoverage(RgbaBuffer foreground, Uint8List coverage) {
  final out = Uint8List.fromList(foreground.pixels);
  for (var i = 0; i < coverage.length; i++) {
    out[i * 4 + 3] = (out[i * 4 + 3] * coverage[i] / 255).round();
  }
  return RgbaBuffer(foreground.width, foreground.height, out);
}

/// The export canvas: [renderProduct] followed by flattening onto
/// [flattenArgb] when [format] cannot store transparency.
RgbaBuffer renderProductExport({
  required RgbaBuffer foreground,
  required MaskDocument mask,
  required ProductEdit edit,
  required int canvasWidth,
  required int canvasHeight,
  required ExportFormat format,
  RgbaBuffer? backgroundImage,
  int flattenArgb = 0xFFFFFFFF,
}) {
  final canvas = renderProduct(
    foreground: foreground,
    mask: mask,
    edit: edit,
    canvasWidth: canvasWidth,
    canvasHeight: canvasHeight,
    backgroundImage: backgroundImage,
  );
  if (!format.supportsAlpha) {
    final pixels = canvas.pixels;
    final color = [
      (flattenArgb >> 16) & 0xff,
      (flattenArgb >> 8) & 0xff,
      flattenArgb & 0xff,
    ];
    for (var i = 0; i < pixels.length; i += 4) {
      final a = pixels[i + 3];
      if (a == 255) continue;
      for (var c = 0; c < 3; c++) {
        pixels[i + c] = ((pixels[i + c] * a + color[c] * (255 - a)) / 255)
            .round();
      }
      pixels[i + 3] = 255;
    }
  }
  return canvas;
}

/// Everything export needs besides the source file.
class ProductRenderSpec {
  const ProductRenderSpec({
    required this.edit,
    required this.mask,
    this.backgroundFile,
    this.longEdge,
    this.flattenArgb = 0xFFFFFFFF,
  });

  final ProductEdit edit;
  final MaskDocument mask;

  /// The decoded file of an image background, inside the project directory.
  final File? backgroundFile;

  /// Output long edge; null keeps the edit's canvas size.
  final int? longEdge;

  /// Color under transparent areas when the format has no alpha.
  final int flattenArgb;
}
