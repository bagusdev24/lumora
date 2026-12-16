import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/tone_curve.dart';

void main() {
  test('identity curve maps every input to itself', () {
    for (var i = 0; i <= 100; i++) {
      final x = i / 100;
      expect(ToneCurve.identity.evaluate(x), closeTo(x, 1e-12));
    }
  });

  test('curve passes through its control points and stays bounded', () {
    final curve = ToneCurve([
      const CurvePoint(0, 0.05),
      const CurvePoint(0.25, 0.18),
      const CurvePoint(0.75, 0.86),
      const CurvePoint(1, 0.95),
    ]);
    expect(curve.evaluate(0), closeTo(0.05, 1e-12));
    expect(curve.evaluate(0.25), closeTo(0.18, 1e-12));
    expect(curve.evaluate(0.75), closeTo(0.86, 1e-12));
    expect(curve.evaluate(1), closeTo(0.95, 1e-12));
    for (var i = 0; i <= 200; i++) {
      final y = curve.evaluate(i / 200);
      expect(y, inInclusiveRange(0, 1));
    }
  });

  test('monotone control points produce a monotone curve', () {
    final curve = ToneCurve([
      const CurvePoint(0, 0),
      const CurvePoint(0.1, 0.4),
      const CurvePoint(0.2, 0.42),
      const CurvePoint(1, 1),
    ]);
    var previous = -1.0;
    for (var i = 0; i <= 500; i++) {
      final y = curve.evaluate(i / 500);
      expect(y, greaterThanOrEqualTo(previous - 1e-12));
      previous = y;
    }
  });

  test('editing keeps points ordered and inside bounds', () {
    var curve = ToneCurve.identity.insert(const CurvePoint(0.5, 0.6));
    expect(curve.points, hasLength(3));
    expect(curve.points[1], const CurvePoint(0.5, 0.6));

    // Interior points cannot pass their neighbours.
    curve = curve.move(1, const CurvePoint(1.4, -2));
    expect(curve.points[1].x, lessThan(1));
    expect(curve.points[1].x, greaterThan(0.5));
    expect(curve.points[1].y, 0);

    // End points keep their x position.
    curve = curve.move(0, const CurvePoint(0.3, 0.1));
    expect(curve.points.first, const CurvePoint(0, 0.1));

    // Points too close to a neighbour are not added.
    expect(curve.insert(const CurvePoint(0.005, 0.2)), curve);

    // End points cannot be removed; interior points can.
    expect(curve.remove(0), curve);
    expect(curve.remove(1).points, hasLength(2));
  });

  test('point count is bounded', () {
    var curve = ToneCurve.identity;
    for (var i = 1; i < 20; i++) {
      curve = curve.insert(CurvePoint(i / 20, i / 20));
    }
    expect(curve.points.length, ToneCurve.maxPoints);
  });

  test('rejects invalid definitions', () {
    expect(
      () => ToneCurve.fromJson([
        [0, 0],
        [0.6, 0.5],
        [0.5, 0.5],
        [1, 1],
      ]),
      throwsFormatException,
    );
    expect(
      () => ToneCurve.fromJson([
        [0, 0],
        [0.5, double.nan],
        [1, 1],
      ]),
      throwsFormatException,
    );
    expect(
      () => ToneCurve.fromJson([
        [0.1, 0],
        [1, 1],
      ]),
      throwsFormatException,
    );
    expect(() => ToneCurve.fromJson('curve'), throwsFormatException);
  });

  test('json round trip preserves the curve', () {
    final curve = ToneCurve([
      const CurvePoint(0, 0.04),
      const CurvePoint(0.5, 0.55),
      const CurvePoint(1, 1),
    ]);
    expect(ToneCurve.fromJson(curve.toJson()), curve);
  });

  test('curve sets apply master before the channel curve', () {
    final set = CurveSet({
      CurveChannel.master: ToneCurve([
        const CurvePoint(0, 0),
        const CurvePoint(0.5, 0.6),
        const CurvePoint(1, 1),
      ]),
    });
    expect(set.isIdentity, isFalse);
    expect(CurveSet.identity.isIdentity, isTrue);
    expect(set.channel(CurveChannel.red).isIdentity, isTrue);
    expect(CurveSet.fromJson(set.toJson()), set);
  });
}
