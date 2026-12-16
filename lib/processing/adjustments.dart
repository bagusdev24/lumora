/// Typed photo adjustment state.
///
/// [Adjustment] is the single authoritative definition of every scalar
/// control: its group, range, unit, and neutral value. Every control is
/// neutral at zero, so scaling by a look intensity keeps neutral values
/// neutral. Pixel semantics live in `color_pipeline.dart`.
library;

import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'equality.dart';
import 'tone_curve.dart';

/// Groups used by the editor panels, resets, and custom preset selection.
enum AdjustmentGroup { light, curve, color, colorMix, effects }

enum AdjustmentUnit {
  /// Photographic stops of linear light.
  stops,

  /// Percent of the control's full effect, signed when the range is.
  percent,
}

enum Adjustment {
  exposure(AdjustmentGroup.light, -4, 4, AdjustmentUnit.stops),
  contrast(AdjustmentGroup.light),
  highlights(AdjustmentGroup.light),
  shadows(AdjustmentGroup.light),
  whites(AdjustmentGroup.light),
  blacks(AdjustmentGroup.light),
  temperature(AdjustmentGroup.color),
  tint(AdjustmentGroup.color),
  vibrance(AdjustmentGroup.color),
  saturation(AdjustmentGroup.color),
  vignette(AdjustmentGroup.effects),
  fade(AdjustmentGroup.effects, 0),
  grain(AdjustmentGroup.effects, 0);

  const Adjustment(
    this.group, [
    this.min = -100,
    this.max = 100,
    this.unit = AdjustmentUnit.percent,
  ]);

  final AdjustmentGroup group;
  final double min;
  final double max;
  final AdjustmentUnit unit;

  double get neutral => 0;

  /// Smallest meaningful change, used by sliders and accessibility actions.
  double get step => unit == AdjustmentUnit.stops ? 0.05 : 1;

  double clamp(double value) => finiteClamp(value, min, max);

  /// Value normalized to -1–1 (or 0–1 for one-sided controls).
  double normalized(double value) =>
      unit == AdjustmentUnit.stops ? value : value / 100;

  static List<Adjustment> inGroup(AdjustmentGroup group) =>
      values.where((a) => a.group == group).toList(growable: false);
}

/// Hue ranges for the color mixer, centered on the named sRGB hues.
enum ColorBand { red, orange, yellow, green, aqua, blue, purple, magenta }

enum HslChannel { hue, saturation, luminance }

/// Per-band hue, saturation, and luminance shifts, each -100–100.
@immutable
class ColorMix {
  const ColorMix._(this._values);

  static final neutral = ColorMix._(
    Float64List(ColorBand.values.length * HslChannel.values.length),
  );

  final Float64List _values;

  static int _index(ColorBand band, HslChannel channel) =>
      band.index * HslChannel.values.length + channel.index;

  double value(ColorBand band, HslChannel channel) =>
      _values[_index(band, channel)];

  bool get isNeutral => _values.every((v) => v == 0);

  ColorMix withValue(ColorBand band, HslChannel channel, double value) {
    if (!value.isFinite) return this;
    final next = Float64List.fromList(_values);
    next[_index(band, channel)] = finiteClamp(value, -100, 100);
    return ColorMix._(next);
  }

  ColorMix _combine(ColorMix other, double scale) {
    final next = Float64List(_values.length);
    for (var i = 0; i < next.length; i++) {
      next[i] = finiteClamp(_values[i] * scale + other._values[i], -100, 100);
    }
    return ColorMix._(next);
  }

  Map<String, Map<String, double>> toJson() => {
    for (final band in ColorBand.values)
      if (HslChannel.values.any((c) => value(band, c) != 0))
        band.name: {
          for (final channel in HslChannel.values)
            if (value(band, channel) != 0) channel.name: value(band, channel),
        },
  };

  static ColorMix fromJson(Object? data) {
    if (data is! Map) throw const FormatException('Invalid color mix');
    var mix = neutral;
    for (final entry in data.entries) {
      final band = ColorBand.values.asNameMap()[entry.key];
      final channels = entry.value;
      if (band == null || channels is! Map) {
        throw const FormatException('Unknown color band');
      }
      for (final channelEntry in channels.entries) {
        final channel = HslChannel.values.asNameMap()[channelEntry.key];
        final value = _number(channelEntry.value, -100, 100);
        if (channel == null) throw const FormatException('Unknown channel');
        mix = mix.withValue(band, channel, value);
      }
    }
    return mix;
  }

  @override
  bool operator ==(Object other) =>
      other is ColorMix && valuesEqual(other._values, _values);

  @override
  int get hashCode => Object.hashAll(_values);
}

double _number(Object? value, double min, double max) {
  if (value is! num) throw const FormatException('Expected a number');
  final v = value.toDouble();
  if (!v.isFinite || v < min || v > max) {
    throw const FormatException('Number is out of range');
  }
  return v;
}

@immutable
class Adjustments {
  const Adjustments._(this._scalars, this.mix, this.curves);

  static final neutral = Adjustments._(
    Float64List(Adjustment.values.length),
    ColorMix.neutral,
    CurveSet.identity,
  );

  final Float64List _scalars;
  final ColorMix mix;
  final CurveSet curves;

  double operator [](Adjustment adjustment) => _scalars[adjustment.index];

  bool get isNeutral =>
      _scalars.every((v) => v == 0) && mix.isNeutral && curves.isIdentity;

  bool isGroupNeutral(AdjustmentGroup group) => switch (group) {
    AdjustmentGroup.curve => curves.isIdentity,
    AdjustmentGroup.colorMix => mix.isNeutral,
    _ => Adjustment.inGroup(group).every((a) => this[a] == 0),
  };

  /// Returns a copy with [adjustment] clamped to its range. Non-finite values
  /// leave the state unchanged.
  Adjustments withValue(Adjustment adjustment, double value) {
    if (!value.isFinite) return this;
    final next = Float64List.fromList(_scalars);
    next[adjustment.index] = adjustment.clamp(value);
    return Adjustments._(next, mix, curves);
  }

  Adjustments withMix(ColorBand band, HslChannel channel, double value) =>
      Adjustments._(_scalars, mix.withValue(band, channel, value), curves);

  Adjustments withColorMix(ColorMix value) =>
      Adjustments._(_scalars, value, curves);

  Adjustments withCurves(CurveSet value) => Adjustments._(_scalars, mix, value);

  Adjustments resetGroup(AdjustmentGroup group) => switch (group) {
    AdjustmentGroup.curve => withCurves(CurveSet.identity),
    AdjustmentGroup.colorMix => withColorMix(ColorMix.neutral),
    _ => Adjustment.inGroup(group).fold(this, (a, s) => a.withValue(s, 0)),
  };

  /// Keeps only [groups]; other groups become neutral.
  Adjustments only(Set<AdjustmentGroup> groups) => AdjustmentGroup.values
      .where((g) => !groups.contains(g))
      .fold(this, (a, g) => a.resetGroup(g));

  Set<AdjustmentGroup> get activeGroups => {
    for (final group in AdjustmentGroup.values)
      if (!isGroupNeutral(group)) group,
  };

  Map<String, Object> toJson() => {
    for (final adjustment in Adjustment.values)
      if (this[adjustment] != 0) adjustment.name: this[adjustment],
    if (!mix.isNeutral) 'colorMix': mix.toJson(),
    if (!curves.isIdentity) 'curves': curves.toJson(),
  };

  /// Parses untrusted data. Unknown keys and out-of-range or non-finite
  /// values throw a [FormatException] instead of being executed or clamped.
  static Adjustments fromJson(Object? data) {
    if (data is! Map) throw const FormatException('Invalid adjustments');
    final names = Adjustment.values.asNameMap();
    var result = neutral;
    for (final entry in data.entries) {
      final key = entry.key;
      if (key == 'colorMix') {
        result = result.withColorMix(ColorMix.fromJson(entry.value));
      } else if (key == 'curves') {
        result = result.withCurves(CurveSet.fromJson(entry.value));
      } else {
        final adjustment = names[key];
        if (adjustment == null) {
          throw FormatException('Unsupported adjustment', key);
        }
        result = result.withValue(
          adjustment,
          _number(entry.value, adjustment.min, adjustment.max),
        );
      }
    }
    return result;
  }

  @override
  bool operator ==(Object other) =>
      other is Adjustments &&
      valuesEqual(other._scalars, _scalars) &&
      other.mix == mix &&
      other.curves == curves;

  @override
  int get hashCode => Object.hash(Object.hashAll(_scalars), mix, curves);
}

/// Everything the pixel pipeline needs besides geometry and source pixels.
///
/// A look (preset) contributes its adjustments scaled by [intensity]. Manual
/// edits are a separate layer added on top, so applying, switching, or
/// removing a look never discards manual edits.
@immutable
class RenderRecipe {
  const RenderRecipe({this._look, this.intensity = 1, this._manual});

  /// Seed for deterministic film grain. Stored with the recipe so preview and
  /// export produce the same pattern.
  static const grainSeed = 0x4c756d6f;

  final Adjustments? _look;
  final Adjustments? _manual;
  final double intensity;

  Adjustments get look => _look ?? Adjustments.neutral;
  Adjustments get manual => _manual ?? Adjustments.neutral;

  double get _t => finiteClamp(intensity, 0, 1);

  /// Effective scalar values: look × intensity + manual, clamped per control.
  Float64List get scalars {
    final values = Float64List(Adjustment.values.length);
    for (final a in Adjustment.values) {
      values[a.index] = a.clamp(look[a] * _t + manual[a]);
    }
    return values;
  }

  ColorMix get mix => manual.mix._combine(look.mix, _t);

  /// Output of color channel [channel] (0 red, 1 green, 2 blue) for [x]:
  /// the look's curves blended toward identity by intensity, then the manual
  /// curves.
  double curve(int channel, double x) {
    final ch = CurveChannel.values[channel + 1];
    final lookCurves = look.curves;
    var y = x;
    if (!lookCurves.isIdentity && _t > 0) {
      y = x + (lookCurves.apply(ch, x) - x) * _t;
    }
    return manual.curves.isIdentity ? y : manual.curves.apply(ch, y);
  }

  bool get hasCurves =>
      (!look.curves.isIdentity && _t > 0) || !manual.curves.isIdentity;

  bool get isNeutral =>
      scalars.every((v) => v == 0) && mix.isNeutral && !hasCurves;

  /// A single adjustment set with the same effect, used for saving custom
  /// presets. Scalars and color mix are exact. Combined curves are sampled at
  /// [ToneCurve.maxPoints] positions.
  Adjustments flatten() {
    var result = Adjustments._(scalars, mix, CurveSet.identity);
    if (!hasCurves) return result;
    if (_t == 0 || look.curves.isIdentity) {
      return result.withCurves(manual.curves);
    }
    if (_t == 1 && manual.curves.isIdentity) {
      return result.withCurves(look.curves);
    }
    const samples = ToneCurve.maxPoints - 1;
    result = result.withCurves(
      CurveSet({
        for (var c = 0; c < 3; c++)
          CurveChannel.values[c + 1]: ToneCurve([
            for (var i = 0; i <= samples; i++)
              CurvePoint(i / samples, curve(c, i / samples)),
          ]),
      }),
    );
    return result;
  }

  @override
  bool operator ==(Object other) =>
      other is RenderRecipe &&
      other.look == look &&
      other.manual == manual &&
      other._t == _t;

  @override
  int get hashCode => Object.hash(look, manual, _t);
}
