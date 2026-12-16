import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../processing/adjustments.dart';

String adjustmentName(Adjustment adjustment, AppLocalizations copy) =>
    switch (adjustment) {
      Adjustment.exposure => copy.adjExposure,
      Adjustment.contrast => copy.adjContrast,
      Adjustment.highlights => copy.adjHighlights,
      Adjustment.shadows => copy.adjShadows,
      Adjustment.whites => copy.adjWhites,
      Adjustment.blacks => copy.adjBlacks,
      Adjustment.temperature => copy.adjTemperature,
      Adjustment.tint => copy.adjTint,
      Adjustment.vibrance => copy.adjVibrance,
      Adjustment.saturation => copy.adjSaturation,
      Adjustment.vignette => copy.adjVignette,
      Adjustment.fade => copy.adjFade,
      Adjustment.grain => copy.adjGrain,
    };

String groupName(AdjustmentGroup group, AppLocalizations copy) =>
    switch (group) {
      AdjustmentGroup.light => copy.toolLight,
      AdjustmentGroup.curve => copy.groupCurve,
      AdjustmentGroup.color => copy.toolColor,
      AdjustmentGroup.colorMix => copy.groupColorMix,
      AdjustmentGroup.effects => copy.toolEffects,
    };

String bandName(ColorBand band, AppLocalizations copy) => switch (band) {
  ColorBand.red => copy.bandRed,
  ColorBand.orange => copy.bandOrange,
  ColorBand.yellow => copy.bandYellow,
  ColorBand.green => copy.bandGreen,
  ColorBand.aqua => copy.bandAqua,
  ColorBand.blue => copy.bandBlue,
  ColorBand.purple => copy.bandPurple,
  ColorBand.magenta => copy.bandMagenta,
};

/// Formats a value with a sign, in the control's unit.
String formatSigned(
  double value,
  String locale, {
  int decimals = 0,
  bool signed = true,
}) {
  final format = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = decimals
    ..maximumFractionDigits = decimals;
  final rounded = double.parse(value.toStringAsFixed(decimals));
  final text = format.format(rounded.abs());
  if (rounded == 0 || !signed) return rounded < 0 ? '−$text' : text;
  return rounded > 0 ? '+$text' : '−$text';
}

/// Description of one slider: range, neutral value, and display format.
class SliderSpec {
  const SliderSpec({
    required this.min,
    required this.max,
    this.neutral = 0,
    this.step = 1,
    this.decimals = 0,
    this.unit = '',
    this.signed = true,
  });

  factory SliderSpec.of(Adjustment adjustment) => SliderSpec(
    min: adjustment.min,
    max: adjustment.max,
    step: adjustment.step,
    decimals: adjustment.unit == AdjustmentUnit.stops ? 2 : 0,
    unit: adjustment.unit == AdjustmentUnit.stops ? ' EV' : '',
    signed: adjustment.min < 0,
  );

  final double min;
  final double max;
  final double neutral;
  final double step;
  final int decimals;
  final String unit;
  final bool signed;

  int get divisions => ((max - min) / step).round();

  double snap(double value) =>
      (((value - min) / step).round() * step + min).clamp(min, max);

  String format(double value, String locale) =>
      '${formatSigned(value, locale, decimals: decimals, signed: signed)}$unit';
}

/// A labeled adjustment slider.
///
/// Dragging reports [onChanged] for a live preview and [onChangeEnd] once
/// when the interaction ends. The value opens a dialog for typed input, and
/// Reset returns to the neutral value. The active track runs from the neutral
/// value, which is marked on the track.
class AdjustmentSlider extends StatelessWidget {
  const AdjustmentSlider({
    super.key,
    required this.label,
    required this.value,
    required this.spec,
    required this.onChanged,
    required this.onChangeEnd,
    this.enabled = true,
  });

  final String label;
  final double value;
  final SliderSpec spec;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final bool enabled;

  Future<void> _editValue(BuildContext context) async {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final result = await LumoraDialog.show<double>(
      context,
      title: copy.setValueTitle(label),
      content: _ValueField(spec: spec, initial: value, locale: locale),
      actions: const [],
    );
    if (result != null) onChangeEnd(spec.snap(result));
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formatted = spec.format(value, locale);
    final changed = value != spec.neutral;
    final neutralFraction = (spec.neutral - spec.min) / (spec.max - spec.min);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium,
                semanticsLabel: '',
              ),
            ),
            Semantics(
              button: true,
              label: '${copy.setValueTitle(label)}, $formatted',
              excludeSemantics: true,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(56, LumoraSpacing.touchTarget),
                  foregroundColor: changed
                      ? theme.colorScheme.onSurface
                      : tokens.secondaryText,
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                onPressed: enabled ? () => _editValue(context) : null,
                child: Text(formatted),
              ),
            ),
            Visibility.maintain(
              visible: changed,
              child: IconButton(
                tooltip: copy.resetNamed(label),
                constraints: const BoxConstraints.tightFor(
                  width: LumoraSpacing.touchTarget,
                  height: LumoraSpacing.touchTarget,
                ),
                iconSize: 20,
                onPressed: changed && enabled
                    ? () => onChangeEnd(spec.neutral)
                    : null,
                icon: const Icon(Icons.restart_alt),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            activeTrackColor: tokens.action,
            inactiveTrackColor: theme.colorScheme.onSurface.withValues(
              alpha: 0.16,
            ),
            thumbColor: tokens.action,
            overlayColor: tokens.action.withValues(alpha: 0.12),
            trackShape: _NeutralTrackShape(
              neutralFraction,
              tokens.secondaryText,
            ),
            tickMarkShape: SliderTickMarkShape.noTickMark,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Semantics(
            label: label,
            child: Slider(
              value: value.clamp(spec.min, spec.max),
              min: spec.min,
              max: spec.max,
              divisions: spec.divisions,
              semanticFormatterCallback: (v) => spec.format(v, locale),
              onChanged: enabled ? (v) => onChanged(spec.snap(v)) : null,
              onChangeEnd: enabled ? (v) => onChangeEnd(spec.snap(v)) : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _ValueField extends StatefulWidget {
  const _ValueField({
    required this.spec,
    required this.initial,
    required this.locale,
  });

  final SliderSpec spec;
  final double initial;
  final String locale;

  @override
  State<_ValueField> createState() => _ValueFieldState();
}

class _ValueFieldState extends State<_ValueField> {
  late final _controller = TextEditingController(
    text: widget.initial.toStringAsFixed(widget.spec.decimals),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final copy = AppLocalizations.of(context)!;
    final text = _controller.text
        .trim()
        .replaceAll(',', '.')
        .replaceAll('−', '-')
        .replaceAll('+', '');
    final value = double.tryParse(text);
    final spec = widget.spec;
    if (value == null ||
        !value.isFinite ||
        value < spec.min ||
        value > spec.max) {
      setState(
        () => _error = copy.valueRange(
          spec.format(spec.min, widget.locale),
          spec.format(spec.max, widget.locale),
        ),
      );
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final spec = widget.spec;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(
            signed: spec.min < 0,
            decimal: spec.decimals > 0,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[-−+0-9.,]')),
          ],
          decoration: InputDecoration(
            labelText: copy.valueEditHint,
            helperText: copy.valueRange(
              spec.format(spec.min, widget.locale),
              spec.format(spec.max, widget.locale),
            ),
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: LumoraSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: LumoraSpacing.xs,
          children: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size(
                  LumoraSpacing.touchTarget,
                  LumoraSpacing.touchTarget,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(copy.cancelAction),
            ),
            FilledButton(onPressed: _submit, child: Text(copy.applyValue)),
          ],
        ),
      ],
    );
  }
}

/// Track whose active segment runs from the neutral value to the thumb, with
/// a mark at the neutral value.
class _NeutralTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const _NeutralTrackShape(this.neutral, this.markColor);

  final double neutral;
  final Color markColor;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final canvas = context.canvas;
    final radius = Radius.circular(rect.height / 2);
    final disabled = !isEnabled;
    final inactive = Paint()
      ..color = sliderTheme.inactiveTrackColor ?? Colors.grey;
    final active = Paint()
      ..color = disabled
          ? (sliderTheme.disabledActiveTrackColor ?? Colors.grey)
          : (sliderTheme.activeTrackColor ?? Colors.blue);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), inactive);
    final fraction = textDirection == TextDirection.rtl ? 1 - neutral : neutral;
    final neutralX = rect.left + rect.width * fraction;
    final start = math.min(neutralX, thumbCenter.dx);
    final end = math.max(neutralX, thumbCenter.dx);
    if (end - start > 0.5) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(start, rect.top, end, rect.bottom),
          radius,
        ),
        active,
      );
    }
    if (neutral > 0 && neutral < 1) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(neutralX, rect.center.dy),
          width: 2,
          height: 10,
        ),
        Paint()..color = markColor,
      );
    }
  }
}
