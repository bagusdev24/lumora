import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/tone_curve.dart';

void main() {
  test('every adjustment is neutral at zero and inside its range', () {
    for (final adjustment in Adjustment.values) {
      expect(adjustment.min, lessThanOrEqualTo(0));
      expect(adjustment.max, greaterThan(0));
      expect(Adjustments.neutral[adjustment], 0);
    }
    expect(Adjustments.neutral.isNeutral, isTrue);
  });

  test('values are clamped and non-finite values are rejected', () {
    final a = Adjustments.neutral
        .withValue(Adjustment.exposure, 9)
        .withValue(Adjustment.contrast, -400)
        .withValue(Adjustment.fade, -5);
    expect(a[Adjustment.exposure], Adjustment.exposure.max);
    expect(a[Adjustment.contrast], -100);
    expect(a[Adjustment.fade], 0);
    expect(
      Adjustments.neutral.withValue(Adjustment.tint, double.nan),
      Adjustments.neutral,
    );
    expect(
      () => Adjustments.fromJson({'exposure': double.infinity}),
      throwsFormatException,
    );
    expect(() => Adjustments.fromJson({'exposure': 12}), throwsFormatException);
    expect(
      () => Adjustments.fromJson({'sharpness': 10}),
      throwsFormatException,
    );
  });

  test('json round trip includes color mix and curves', () {
    final a = Adjustments.neutral
        .withValue(Adjustment.exposure, 0.35)
        .withValue(Adjustment.vibrance, 22)
        .withMix(ColorBand.blue, HslChannel.hue, -12)
        .withCurves(
          CurveSet({
            CurveChannel.master: ToneCurve([
              const CurvePoint(0, 0.05),
              const CurvePoint(1, 1),
            ]),
          }),
        );
    expect(Adjustments.fromJson(a.toJson()), a);
    expect(a.toJson().containsKey('contrast'), isFalse);
  });

  test('groups can be reset, selected, and checked independently', () {
    final a = Adjustments.neutral
        .withValue(Adjustment.exposure, 1)
        .withValue(Adjustment.saturation, 20)
        .withValue(Adjustment.vignette, -30)
        .withMix(ColorBand.red, HslChannel.saturation, 10);
    expect(a.isGroupNeutral(AdjustmentGroup.light), isFalse);
    expect(a.isGroupNeutral(AdjustmentGroup.curve), isTrue);
    final noLight = a.resetGroup(AdjustmentGroup.light);
    expect(noLight[Adjustment.exposure], 0);
    expect(noLight[Adjustment.saturation], 20);
    final colorOnly = a.only({AdjustmentGroup.color, AdjustmentGroup.colorMix});
    expect(colorOnly[Adjustment.vignette], 0);
    expect(colorOnly[Adjustment.saturation], 20);
    expect(colorOnly.mix.value(ColorBand.red, HslChannel.saturation), 10);
  });

  test('recipe combines a scaled look with manual edits', () {
    final look = Adjustments.neutral
        .withValue(Adjustment.exposure, 1)
        .withValue(Adjustment.contrast, 40);
    final manual = Adjustments.neutral.withValue(Adjustment.contrast, 80);
    final recipe = RenderRecipe(look: look, intensity: 0.5, manual: manual);
    final effective = recipe.scalars;
    expect(effective[Adjustment.exposure.index], closeTo(0.5, 1e-12));
    // 20 from the look plus 80 manual, clamped to the range.
    expect(effective[Adjustment.contrast.index], 100);
    expect(RenderRecipe(look: look, intensity: 0).isNeutral, isTrue);
    expect(const RenderRecipe().isNeutral, isTrue);
  });

  test('merged adjustments sum values and compose curves', () {
    final curve = CurveSet({
      CurveChannel.master: ToneCurve([
        const CurvePoint(0, 0.1),
        const CurvePoint(1, 1),
      ]),
    });
    final look = Adjustments.neutral
        .withValue(Adjustment.temperature, 30)
        .withCurves(curve);
    final manual = Adjustments.neutral.withValue(Adjustment.temperature, 10);
    final merged = RenderRecipe(
      look: look,
      intensity: 0.5,
      manual: manual,
    ).flatten();
    expect(merged[Adjustment.temperature], closeTo(25, 1e-9));
    expect(merged.curves.apply(CurveChannel.red, 0), closeTo(0.05, 1e-9));
  });
}
