/// Pixel renderer for straight-alpha RGBA8888 buffers.
///
/// Per-pixel color work comes from [ColorPipeline] through a baked [Lut3D].
/// Position-dependent effects (vignette and grain) are evaluated per pixel in
/// output-frame coordinates. The renderer has no Flutter dependencies, so it
/// runs in background isolates and can render tiles at full resolution.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'adjustments.dart';
import 'color_pipeline.dart';

/// Straight (not premultiplied) RGBA8888 pixels in row-major order.
class RgbaBuffer {
  RgbaBuffer(this.width, this.height, this.pixels)
    : assert(pixels.length == width * height * 4);

  final int width;
  final int height;
  final Uint8List pixels;
}

/// Where a rendered buffer sits in the output frame.
///
/// The region is the crop in normalized coordinates of the oriented source
/// (`ImageGeometry.sourceRegion` divided by the source size). The buffer being
/// rendered covers the whole oriented source. Effects measured against this
/// region are symmetric, so rotation and flips do not change them.
class EffectFrame {
  const EffectFrame(
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.sourceWidth,
    this.sourceHeight,
  );

  const EffectFrame.fullFrame(this.sourceWidth, this.sourceHeight)
    : left = 0,
      top = 0,
      right = 1,
      bottom = 1;

  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Full-resolution oriented source size in pixels.
  final double sourceWidth;
  final double sourceHeight;

  @override
  bool operator ==(Object other) =>
      other is EffectFrame &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom &&
      other.sourceWidth == sourceWidth &&
      other.sourceHeight == sourceHeight;

  @override
  int get hashCode =>
      Object.hash(left, top, right, bottom, sourceWidth, sourceHeight);

  /// Grain cell edge in source pixels, relative to the output's short edge so
  /// grain looks the same at any export size.
  double get grainCell => math.max(
    1,
    math.min((right - left) * sourceWidth, (bottom - top) * sourceHeight) /
        1600,
  );
}

/// 3D lookup table sampled from the reference pipeline.
///
/// Values are 8-bit code values (0–255). Grid inputs are spaced by a power
/// shaper ([shaperExponent]) so dark tones, where crushed blacks create
/// kinks, get denser sampling. Lookups use tetrahedral interpolation.
class Lut3D {
  Lut3D._(this.size, this._data)
    : _base = Int32List(256),
      _fraction = Float64List(256) {
    for (var v = 0; v < 256; v++) {
      final position = math.pow(v / 255, 1 / shaperExponent) * (size - 1);
      _base[v] = math.min(size - 2, position.floor());
      _fraction[v] = (position - _base[v]).toDouble();
    }
  }

  factory Lut3D.bake(ColorPipeline pipeline, {int size = 33}) {
    final data = Float32List(size * size * size * 3);
    final rgb = Float64List(3);
    final grid = Float64List(size);
    for (var k = 0; k < size; k++) {
      grid[k] = math.pow(k / (size - 1), shaperExponent).toDouble();
    }
    var i = 0;
    for (var b = 0; b < size; b++) {
      for (var g = 0; g < size; g++) {
        for (var r = 0; r < size; r++) {
          rgb
            ..[0] = grid[r]
            ..[1] = grid[g]
            ..[2] = grid[b];
          pipeline.apply(rgb);
          data[i++] = rgb[0] * 255;
          data[i++] = rgb[1] * 255;
          data[i++] = rgb[2] * 255;
        }
      }
    }
    return Lut3D._(size, data);
  }

  /// Grid position of input v is `v^(1 / shaperExponent)`.
  static const shaperExponent = 1.6;

  final int size;
  final Float32List _data;

  // Per code value: lower grid index and fraction toward the next one.
  final Int32List _base;
  final Float64List _fraction;

  /// Writes the interpolated code values (0–255) for an 8-bit color to [out].
  void lookup(int r, int g, int b, Float64List out) {
    final fr = _fraction[r], fg = _fraction[g], fb = _fraction[b];
    final n = size;
    final i000 = ((_base[b] * n + _base[g]) * n + _base[r]) * 3;
    const dr = 3;
    final dg = n * 3;
    final db = n * n * 3;
    // Tetrahedral interpolation: pick the tetrahedron containing the point.
    int i1, i2;
    double w0, w1, w2, w3;
    if (fr > fg) {
      if (fg > fb) {
        i1 = i000 + dr;
        i2 = i1 + dg;
        w0 = 1 - fr;
        w1 = fr - fg;
        w2 = fg - fb;
        w3 = fb;
      } else if (fr > fb) {
        i1 = i000 + dr;
        i2 = i1 + db;
        w0 = 1 - fr;
        w1 = fr - fb;
        w2 = fb - fg;
        w3 = fg;
      } else {
        i1 = i000 + db;
        i2 = i1 + dr;
        w0 = 1 - fb;
        w1 = fb - fr;
        w2 = fr - fg;
        w3 = fg;
      }
    } else {
      if (fb > fg) {
        i1 = i000 + db;
        i2 = i1 + dg;
        w0 = 1 - fb;
        w1 = fb - fg;
        w2 = fg - fr;
        w3 = fr;
      } else if (fb > fr) {
        i1 = i000 + dg;
        i2 = i1 + db;
        w0 = 1 - fg;
        w1 = fg - fb;
        w2 = fb - fr;
        w3 = fr;
      } else {
        i1 = i000 + dg;
        i2 = i1 + dr;
        w0 = 1 - fg;
        w1 = fg - fr;
        w2 = fr - fb;
        w3 = fb;
      }
    }
    final i3 = i000 + dr + dg + db;
    final d = _data;
    for (var c = 0; c < 3; c++) {
      out[c] =
          d[i000 + c] * w0 + d[i1 + c] * w1 + d[i2 + c] * w2 + d[i3 + c] * w3;
    }
  }
}

/// Stateless hash noise in -1–1 for an integer cell and seed.
double grainNoise(int x, int y, int seed) {
  double hash(int salt) {
    var h = (x * 0x27d4eb2d) ^ (y * 0x165667b1) ^ (seed * 0x9e3779b1) ^ salt;
    h &= 0xffffffff;
    h ^= h >> 15;
    h = (h * 0x2c1b3c6d) & 0xffffffff;
    h ^= h >> 12;
    h = (h * 0x297a2d39) & 0xffffffff;
    h ^= h >> 15;
    return h / 0xffffffff;
  }

  // Triangular distribution: softer than uniform noise.
  return hash(0x68e31da4) + hash(0x1b56c4e9) - 1;
}

double _smoothstep(double edge0, double edge1, double x) {
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

class PixelRenderer {
  PixelRenderer(this.recipe, {this.grainSeed = RenderRecipe.grainSeed})
    : pipeline = ColorPipeline(recipe);

  final RenderRecipe recipe;
  final int grainSeed;
  final ColorPipeline pipeline;

  late final Lut3D? _lut = pipeline.isIdentity ? null : Lut3D.bake(pipeline);

  bool get isIdentity => pipeline.isIdentity && !pipeline.hasSpatialEffects;

  /// Renders [source] into a new buffer. The source is never modified.
  RgbaBuffer render(RgbaBuffer source, {required EffectFrame frame}) {
    final out = RgbaBuffer(
      source.width,
      source.height,
      Uint8List.fromList(source.pixels),
    );
    renderInPlace(out, frame: frame);
    return out;
  }

  /// Renders [buffer] in place, in strips of [rowsPerStep] rows. [onRows]
  /// receives the number of finished rows after each strip, so callers can
  /// report measured progress. Full-resolution export uses this to avoid a
  /// second full-size buffer.
  void renderInPlace(
    RgbaBuffer buffer, {
    required EffectFrame frame,
    int rowsPerStep = 64,
    void Function(int rowsDone)? onRows,
  }) {
    if (isIdentity) {
      onRows?.call(buffer.height);
      return;
    }
    final source = buffer;
    final out = buffer.pixels;
    final lut = _lut;
    final color = Float64List(3);
    final w = source.width;
    final h = source.height;
    final vignette = pipeline.vignette;
    final grain = pipeline.grain;

    // Vignette distances in output-frame units, separable per axis.
    final cx = (frame.left + frame.right) / 2;
    final cy = (frame.top + frame.bottom) / 2;
    final hx = (frame.right - frame.left) / 2;
    final hy = (frame.bottom - frame.top) / 2;
    final ux = Float64List(w);
    final vy = Float64List(h);
    if (vignette != 0) {
      for (var x = 0; x < w; x++) {
        final u = ((x + 0.5) / w - cx) / hx;
        ux[x] = u * u;
      }
      for (var y = 0; y < h; y++) {
        final v = ((y + 0.5) / h - cy) / hy;
        vy[y] = v * v;
      }
    }
    final cell = frame.grainCell;
    final sx = frame.sourceWidth / w / cell;
    final sy = frame.sourceHeight / h / cell;

    var p = 0;
    for (var y = 0; y < h; y++) {
      if (onRows != null && y > 0 && y % rowsPerStep == 0) onRows(y);
      final gy = ((y + 0.5) * sy).floor();
      for (var x = 0; x < w; x++, p += 4) {
        double r, g, b;
        if (lut != null) {
          lut.lookup(out[p], out[p + 1], out[p + 2], color);
          r = color[0];
          g = color[1];
          b = color[2];
        } else {
          r = out[p].toDouble();
          g = out[p + 1].toDouble();
          b = out[p + 2].toDouble();
        }
        if (vignette != 0) {
          final distance = math.sqrt((ux[x] + vy[y]) / 2);
          final mask = _smoothstep(0.35, 1.05, distance) * vignette;
          if (mask < 0) {
            final f = 1 + 0.8 * mask;
            r *= f;
            g *= f;
            b *= f;
          } else if (mask > 0) {
            final f = 0.6 * mask;
            r += (255 - r) * f;
            g += (255 - g) * f;
            b += (255 - b) * f;
          }
        }
        if (grain != 0) {
          final luma = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
          final mid = 1 - 0.6 * (2 * luma - 1) * (2 * luma - 1);
          final n = grainNoise(((x + 0.5) * sx).floor(), gy, grainSeed);
          final offset = n * grain * 36 * mid;
          r += offset;
          g += offset;
          b += offset;
        }
        out[p] = _toByte(r);
        out[p + 1] = _toByte(g);
        out[p + 2] = _toByte(b);
      }
    }
    onRows?.call(h);
  }
}

/// Rounds a code value to a byte without boxing through `num.clamp`.
int _toByte(double v) => v <= 0
    ? 0
    : v >= 255
    ? 255
    : (v + 0.5).toInt();

/// Converts straight RGBA8888 to premultiplied alpha in place, as required by
/// `decodeImageFromPixels`.
void premultiplyInPlace(Uint8List pixels) {
  for (var i = 0; i < pixels.length; i += 4) {
    final a = pixels[i + 3];
    if (a == 255) continue;
    pixels[i] = (pixels[i] * a + 127) ~/ 255;
    pixels[i + 1] = (pixels[i + 1] * a + 127) ~/ 255;
    pixels[i + 2] = (pixels[i + 2] * a + 127) ~/ 255;
  }
}
