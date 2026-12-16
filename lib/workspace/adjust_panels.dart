import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../processing/adjustments.dart';
import '../processing/image_analysis.dart';
import 'adjustment_controls.dart';
import 'curve_editor.dart';
import 'edit_state.dart';
import 'editor_session.dart';
import 'preview_controller.dart';

/// Slider bound to one manual adjustment of [session].
class _ManualSlider extends StatelessWidget {
  const _ManualSlider({
    required this.session,
    required this.adjustment,
    required this.enabled,
  });

  final EditorSession session;
  final Adjustment adjustment;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AdjustmentSlider(
    label: adjustmentName(adjustment, AppLocalizations.of(context)!),
    value: session.state.manual[adjustment],
    spec: SliderSpec.of(adjustment),
    enabled: enabled,
    onChanged: (v) => session.setAdjustment(adjustment, v, commit: false),
    onChangeEnd: (v) => session.setAdjustment(adjustment, v),
  );
}

class _GroupReset extends StatelessWidget {
  const _GroupReset({required this.session, required this.group});

  final EditorSession session;
  final AdjustmentGroup group;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final enabled = !session.state.manual.isGroupNeutral(group);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          minimumSize: const Size(0, LumoraSpacing.touchTarget),
        ),
        onPressed: enabled ? () => session.resetGroup(group) : null,
        icon: const Icon(Icons.restart_alt, size: 20),
        label: Text(copy.resetNamed(groupName(group, copy))),
      ),
    );
  }
}

/// Two-option section switch used by the Light and Color panels.
class _Sections extends StatelessWidget {
  const _Sections({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = LumoraThemeTokens.of(context);
    return SegmentedButton<int>(
      showSelectedIcon: false,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(
          Size(0, LumoraSpacing.touchTarget),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? tokens.action : null,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.onAction
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
      segments: [
        for (var i = 0; i < labels.length; i++)
          ButtonSegment(value: i, label: Text(labels[i])),
      ],
      selected: {selected},
      onSelectionChanged: (value) => onSelected(value.first),
    );
  }
}

class LightPanel extends StatefulWidget {
  const LightPanel({super.key, required this.session, required this.preview});

  final EditorSession session;
  final PreviewController preview;

  @override
  State<LightPanel> createState() => _LightPanelState();
}

class _LightPanelState extends State<LightPanel> {
  int _section = 0;
  bool _analyzing = false;

  Future<void> _autoEnhance() async {
    final copy = AppLocalizations.of(context)!;
    setState(() => _analyzing = true);
    final analysis = await widget.preview.analyze(widget.session.geometry);
    if (!mounted) return;
    setState(() => _analyzing = false);
    if (analysis == null) return;
    widget.session.applyAutoEnhance(AutoEnhance.suggest(analysis));
    LumoraSnackbar.show(context, message: copy.autoEnhanceApplied);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final session = widget.session;
    final enabled = widget.preview.ready;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: widget.preview,
          builder: (context, _) =>
              HistogramView(histogram: widget.preview.histogram),
        ),
        const SizedBox(height: LumoraSpacing.sm),
        _Sections(
          labels: [copy.basicSection, copy.groupCurve],
          selected: _section,
          onSelected: (i) => setState(() => _section = i),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        if (_section == 0) ...[
          Semantics(
            hint: copy.autoEnhanceHint,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size(0, LumoraSpacing.touchTarget),
              ),
              onPressed: enabled && !_analyzing ? _autoEnhance : null,
              icon: const Icon(Icons.auto_fix_high_outlined, size: 20),
              label: Text(copy.autoEnhance),
            ),
          ),
          for (final adjustment in Adjustment.inGroup(AdjustmentGroup.light))
            _ManualSlider(
              session: session,
              adjustment: adjustment,
              enabled: enabled,
            ),
          _GroupReset(session: session, group: AdjustmentGroup.light),
        ] else
          CurveEditor(session: session, enabled: enabled),
      ],
    );
  }
}

const _bandSwatches = {
  ColorBand.red: Color(0xFFE5484D),
  ColorBand.orange: Color(0xFFF76B15),
  ColorBand.yellow: Color(0xFFFFC53D),
  ColorBand.green: Color(0xFF30A46C),
  ColorBand.aqua: Color(0xFF12A594),
  ColorBand.blue: Color(0xFF3E63DD),
  ColorBand.purple: Color(0xFF8E4EC6),
  ColorBand.magenta: Color(0xFFD6409F),
};

class ColorPanel extends StatefulWidget {
  const ColorPanel({super.key, required this.session, required this.preview});

  final EditorSession session;
  final PreviewController preview;

  @override
  State<ColorPanel> createState() => _ColorPanelState();
}

class _ColorPanelState extends State<ColorPanel> {
  int _section = 0;
  ColorBand _band = ColorBand.red;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final session = widget.session;
    final enabled = widget.preview.ready;
    final tokens = LumoraThemeTokens.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Sections(
          labels: [copy.basicSection, copy.groupColorMix],
          selected: _section,
          onSelected: (i) => setState(() => _section = i),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        if (_section == 0) ...[
          for (final adjustment in Adjustment.inGroup(AdjustmentGroup.color))
            _ManualSlider(
              session: session,
              adjustment: adjustment,
              enabled: enabled,
            ),
          _GroupReset(session: session, group: AdjustmentGroup.color),
        ] else ...[
          Semantics(
            container: true,
            label: copy.colorRange,
            child: Wrap(
              spacing: LumoraSpacing.xs,
              children: [
                for (final band in ColorBand.values)
                  ChoiceChip(
                    selected: band == _band,
                    showCheckmark: true,
                    checkmarkColor: tokens.onAction,
                    selectedColor: tokens.action,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    avatar: band == _band
                        ? null
                        : CircleAvatar(backgroundColor: _bandSwatches[band]),
                    label: Text(bandName(band, copy)),
                    labelStyle: TextStyle(
                      color: band == _band
                          ? tokens.onAction
                          : theme.colorScheme.onSurface,
                    ),
                    onSelected: (_) => setState(() => _band = band),
                  ),
              ],
            ),
          ),
          for (final channel in HslChannel.values)
            AdjustmentSlider(
              label:
                  '${bandName(_band, copy)} ${switch (channel) {
                    HslChannel.hue => copy.hslHue,
                    HslChannel.saturation => copy.adjSaturation,
                    HslChannel.luminance => copy.hslLuminance,
                  }.toLowerCase()}',
              value: session.state.manual.mix.value(_band, channel),
              spec: const SliderSpec(min: -100, max: 100),
              enabled: enabled,
              onChanged: (v) => session.setManual(
                session.state.manual.withMix(_band, channel, v),
                AdjustOperation.colorMix,
                commit: false,
              ),
              onChangeEnd: (v) => session.setManual(
                session.state.manual.withMix(_band, channel, v),
                AdjustOperation.colorMix,
              ),
            ),
          _GroupReset(session: session, group: AdjustmentGroup.colorMix),
        ],
      ],
    );
  }
}

class EffectsPanel extends StatelessWidget {
  const EffectsPanel({super.key, required this.session, required this.preview});

  final EditorSession session;
  final PreviewController preview;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final adjustment in Adjustment.inGroup(AdjustmentGroup.effects))
        _ManualSlider(
          session: session,
          adjustment: adjustment,
          enabled: preview.ready,
        ),
      _GroupReset(session: session, group: AdjustmentGroup.effects),
    ],
  );
}

/// Luma area with red, green, and blue lines from a measured histogram.
class HistogramView extends StatelessWidget {
  const HistogramView({super.key, required this.histogram});

  final Histogram? histogram;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final h = histogram;
    String percent(double fraction) =>
        formatSigned(fraction * 100, locale, decimals: 1, signed: false);
    final summary = h == null || h.samples == 0
        ? copy.histogramPending
        : copy.histogramSummary(
            percent(h.fractionBetween(0, 0)),
            percent(h.fractionBetween(255, 255)),
          );
    return Semantics(
      container: true,
      label: '${copy.histogramLabel}. $summary',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            decoration: BoxDecoration(
              color: LumoraEditorColors.canvas(theme.brightness),
              borderRadius: BorderRadius.circular(LumoraRadius.small),
            ),
            child: h == null
                ? null
                : CustomPaint(
                    painter: _HistogramPainter(
                      h,
                      theme.brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
          ),
          const SizedBox(height: LumoraSpacing.xxs),
          Text(
            '${copy.histogramLabel}. $summary',
            style: theme.textTheme.labelSmall?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistogramPainter extends CustomPainter {
  _HistogramPainter(this.histogram, this.ink);

  final Histogram histogram;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    // Normalize by interior bins so clipped spikes don't flatten the shape.
    var peak = 1;
    for (final channel in [
      histogram.luma,
      histogram.red,
      histogram.green,
      histogram.blue,
    ]) {
      for (var i = 1; i < 255; i++) {
        peak = math.max(peak, channel[i]);
      }
    }
    Path path(List<int> bins, {required bool closed}) {
      final p = Path();
      for (var i = 0; i < 256; i++) {
        final x = i / 255 * size.width;
        final y = size.height - math.min(1, bins[i] / peak) * size.height;
        if (i == 0) {
          closed
              ? (p
                  ..moveTo(0, size.height)
                  ..lineTo(x, y))
              : p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      if (closed) p.lineTo(size.width, size.height);
      return p;
    }

    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(LumoraRadius.small),
        ),
      )
      ..drawPath(
        path(histogram.luma, closed: true),
        Paint()..color = ink.withValues(alpha: 0.22),
      );
    for (final (bins, color) in [
      (histogram.red, const Color(0xFFE5484D)),
      (histogram.green, const Color(0xFF30A46C)),
      (histogram.blue, const Color(0xFF3E8EF7)),
    ]) {
      canvas.drawPath(
        path(bins, closed: false),
        Paint()
          ..color = color.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HistogramPainter old) =>
      old.histogram != histogram || old.ink != ink;
}
