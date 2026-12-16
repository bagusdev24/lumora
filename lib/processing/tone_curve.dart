/// Editable tone curves with bounded, monotonicity-preserving interpolation.
///
/// Inputs and outputs are normalized sRGB-encoded values in 0–1. Curves are
/// interpolated with the Fritsch–Carlson monotone cubic method, so monotone
/// control points never produce overshoot, ringing, or banding reversals.
library;

import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'equality.dart';

@immutable
class CurvePoint {
  const CurvePoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is CurvePoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'CurvePoint($x, $y)';
}

@immutable
class ToneCurve {
  /// Creates a curve from already valid points. Use [fromJson] for untrusted
  /// data.
  ToneCurve(List<CurvePoint> points) : points = List.unmodifiable(points) {
    _validate(points);
  }

  const ToneCurve._(this.points);

  static const identity = ToneCurve._([CurvePoint(0, 0), CurvePoint(1, 1)]);

  /// Maximum number of control points, including both end points.
  static const maxPoints = 8;

  /// Minimum horizontal distance between neighbouring points.
  static const minGap = 0.03;

  final List<CurvePoint> points;

  bool get isIdentity =>
      points.length == 2 &&
      points.first.y == 0 &&
      points.last.y == 1 &&
      points.first.x == 0 &&
      points.last.x == 1;

  static void _validate(List<CurvePoint> points) {
    if (points.length < 2 || points.length > maxPoints) {
      throw const FormatException('Curve point count is out of range');
    }
    if (points.first.x != 0 || points.last.x != 1) {
      throw const FormatException('Curve must span 0 to 1');
    }
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      if (!p.x.isFinite || !p.y.isFinite || p.y < 0 || p.y > 1) {
        throw const FormatException('Curve point is out of range');
      }
      if (i > 0 && p.x - points[i - 1].x < minGap - 1e-9) {
        throw const FormatException('Curve points are not ordered');
      }
    }
  }

  /// Evaluates the curve at [x], clamped to 0–1.
  double evaluate(double x) {
    if (isIdentity) return x.clamp(0.0, 1.0);
    final t = x.clamp(0.0, 1.0);
    final n = points.length;
    var k = 0;
    while (k < n - 2 && t > points[k + 1].x) {
      k++;
    }
    final p0 = points[k];
    final p1 = points[k + 1];
    final h = p1.x - p0.x;
    final s = (t - p0.x) / h;
    final m0 = _tangent(k) * h;
    final m1 = _tangent(k + 1) * h;
    final s2 = s * s;
    final s3 = s2 * s;
    final y =
        (2 * s3 - 3 * s2 + 1) * p0.y +
        (s3 - 2 * s2 + s) * m0 +
        (-2 * s3 + 3 * s2) * p1.y +
        (s3 - s2) * m1;
    return y.clamp(0.0, 1.0);
  }

  double _secant(int i) =>
      (points[i + 1].y - points[i].y) / (points[i + 1].x - points[i].x);

  /// Fritsch–Carlson tangent at point [i].
  double _tangent(int i) {
    final n = points.length;
    if (i == 0) return _endTangent(_secant(0), n > 2 ? _secant(1) : null);
    if (i == n - 1) {
      return _endTangent(_secant(n - 2), n > 2 ? _secant(n - 3) : null);
    }
    final a = _secant(i - 1);
    final b = _secant(i);
    if (a * b <= 0) return 0;
    // Weighted harmonic mean keeps the interpolant monotone.
    final h0 = points[i].x - points[i - 1].x;
    final h1 = points[i + 1].x - points[i].x;
    final w0 = 2 * h1 + h0;
    final w1 = h1 + 2 * h0;
    return (w0 + w1) / (w0 / a + w1 / b);
  }

  static double _endTangent(double secant, double? next) {
    if (next == null || secant * next <= 0) return next == null ? secant : 0;
    // Shape-preserving one-sided estimate, limited to three times the secant.
    final m = (3 * secant - next) / 2;
    if (m * secant <= 0) return 0;
    return m.abs() > 3 * secant.abs() ? 3 * secant : m;
  }

  /// Adds [point] when it leaves room around its neighbours.
  ToneCurve insert(CurvePoint point) {
    if (points.length >= maxPoints) return this;
    final x = point.x;
    if (x <= minGap || x >= 1 - minGap || !x.isFinite || !point.y.isFinite) {
      return this;
    }
    final index = points.indexWhere((p) => p.x > x);
    if (x - points[index - 1].x < minGap || points[index].x - x < minGap) {
      return this;
    }
    return ToneCurve([
      ...points.take(index),
      CurvePoint(x, point.y.clamp(0.0, 1.0)),
      ...points.skip(index),
    ]);
  }

  /// Moves point [index] toward [target] within its allowed region.
  ToneCurve move(int index, CurvePoint target) {
    if (index < 0 || index >= points.length) return this;
    final y = target.y.isFinite ? target.y.clamp(0.0, 1.0) : points[index].y;
    final double x;
    if (index == 0) {
      x = 0;
    } else if (index == points.length - 1) {
      x = 1;
    } else {
      final low = points[index - 1].x + minGap;
      final high = points[index + 1].x - minGap;
      x = target.x.isFinite ? target.x.clamp(low, high) : points[index].x;
    }
    final next = CurvePoint(x, y);
    if (next == points[index]) return this;
    return ToneCurve([
      for (var i = 0; i < points.length; i++) i == index ? next : points[i],
    ]);
  }

  /// Removes an interior point. End points cannot be removed.
  ToneCurve remove(int index) {
    if (index <= 0 || index >= points.length - 1) return this;
    return ToneCurve([...points]..removeAt(index));
  }

  /// Blends toward identity: 0 is identity and 1 is this curve.
  double evaluateBlended(double x, double amount) {
    final base = x.clamp(0.0, 1.0);
    if (amount == 0 || isIdentity) return base;
    return base + (evaluate(base) - base) * amount;
  }

  List<List<double>> toJson() => [
    for (final p in points) [p.x, p.y],
  ];

  static ToneCurve fromJson(Object? data) {
    if (data is! List || data.length < 2 || data.length > maxPoints) {
      throw const FormatException('Invalid curve');
    }
    final points = <CurvePoint>[];
    for (final entry in data) {
      if (entry is! List || entry.length != 2) {
        throw const FormatException('Invalid curve point');
      }
      final x = entry[0];
      final y = entry[1];
      if (x is! num || y is! num) {
        throw const FormatException('Invalid curve point');
      }
      points.add(CurvePoint(x.toDouble(), y.toDouble()));
    }
    return ToneCurve(points);
  }

  @override
  bool operator ==(Object other) =>
      other is ToneCurve && valuesEqual(other.points, points);

  @override
  int get hashCode => Object.hashAll(points);
}

enum CurveChannel { master, red, green, blue }

/// One curve per channel. The master curve applies to all channels before the
/// channel's own curve.
@immutable
class CurveSet {
  CurveSet(Map<CurveChannel, ToneCurve> curves)
    : _curves = Map.unmodifiable({
        for (final entry in curves.entries)
          if (!entry.value.isIdentity) entry.key: entry.value,
      });

  const CurveSet._(this._curves);

  static const identity = CurveSet._({});

  final Map<CurveChannel, ToneCurve> _curves;

  bool get isIdentity => _curves.isEmpty;

  ToneCurve channel(CurveChannel channel) =>
      _curves[channel] ?? ToneCurve.identity;

  CurveSet withChannel(CurveChannel channel, ToneCurve curve) =>
      CurveSet({..._curves, channel: curve});

  Map<String, Object> toJson() => {
    for (final entry in _curves.entries) entry.key.name: entry.value.toJson(),
  };

  static CurveSet fromJson(Object? data) {
    if (data is! Map) throw const FormatException('Invalid curves');
    final curves = <CurveChannel, ToneCurve>{};
    for (final entry in data.entries) {
      final channel = CurveChannel.values.asNameMap()[entry.key];
      if (channel == null) throw const FormatException('Unknown curve channel');
      curves[channel] = ToneCurve.fromJson(entry.value);
    }
    return CurveSet(curves);
  }

  /// Output of [channel] (red, green, or blue) for input [x].
  double apply(CurveChannel channel, double x) => this
      .channel(channel)
      .evaluate(this.channel(CurveChannel.master).evaluate(x));

  /// Approximates this set applied after [inner] by sampling each color
  /// channel's full composition.
  CurveSet after(CurveSet inner) {
    if (inner.isIdentity) return this;
    if (isIdentity) return inner;
    const samples = ToneCurve.maxPoints - 1;
    return CurveSet({
      for (final channel in const [
        CurveChannel.red,
        CurveChannel.green,
        CurveChannel.blue,
      ])
        channel: ToneCurve([
          for (var i = 0; i <= samples; i++)
            CurvePoint(
              i / samples,
              apply(channel, inner.apply(channel, i / samples)),
            ),
        ]),
    });
  }

  @override
  bool operator ==(Object other) =>
      other is CurveSet && entriesEqual(other._curves, _curves);

  @override
  int get hashCode => Object.hashAllUnordered(
    _curves.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

/// Clamps [value] to a finite number in [low]–[high].
double finiteClamp(double value, double low, double high) =>
    value.isFinite ? math.min(high, math.max(low, value)) : low;
