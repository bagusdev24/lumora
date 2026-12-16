import 'package:material_ui/material_ui.dart';

import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import 'lumora_theme.dart';

class LumoraMediaPreview extends StatelessWidget {
  const LumoraMediaPreview({
    super.key,
    required this.aspectRatio,
    required this.child,
    this.label,
  }) : assert(aspectRatio > 0);

  final double aspectRatio;
  final Widget child;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(LumoraRadius.large),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(color: LumoraColors.mediaCanvas, child: child),
      ),
    ),
  );
}

class LumoraSlider extends StatelessWidget {
  const LumoraSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.formatValue,
  });

  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double)? formatValue;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Text(label)),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LumoraSpacing.touchTarget),
        child: Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: value,
          label: formatValue?.call(value),
          semanticFormatterCallback: (value) {
            final formatted =
                formatValue?.call(value) ?? value.toStringAsFixed(2);
            return AppLocalizations.of(context)!.sliderValue(label, formatted);
          },
          onChanged: onChanged,
        ),
      ),
    ],
  );
}

/// Both input previews should use identical framing and dimensions.
class LumoraBeforeAfter extends StatelessWidget {
  const LumoraBeforeAfter({
    super.key,
    required this.before,
    required this.after,
    required this.aspectRatio,
    required this.reveal,
    required this.onRevealChanged,
  }) : assert(reveal >= 0 && reveal <= 1);

  final Widget before;
  final Widget after;
  final double aspectRatio;
  final double reveal;
  final ValueChanged<double>? onRevealChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LumoraMediaPreview(
        aspectRatio: aspectRatio,
        label: AppLocalizations.of(context)!.comparisonLabel,
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              after,
              ClipRect(clipper: _RevealClip(reveal), child: before),
            ],
          ),
        ),
      ),
      const SizedBox(height: LumoraSpacing.sm),
      LumoraSlider(
        label: AppLocalizations.of(context)!.revealOriginal,
        value: reveal,
        onChanged: onRevealChanged,
        formatValue: (value) => NumberFormat.percentPattern(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(value),
      ),
    ],
  );
}

class _RevealClip extends CustomClipper<Rect> {
  const _RevealClip(this.reveal);

  final double reveal;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * reveal, size.height);

  @override
  bool shouldReclip(_RevealClip oldClipper) => reveal != oldClipper.reveal;
}

class LumoraCategoryChip extends StatelessWidget {
  const LumoraCategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.avatar,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilterChip(
      label: Text(label),
      avatar: avatar,
      selected: selected,
      onSelected: onSelected,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      labelStyle: TextStyle(
        color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
      ),
    );
  }
}

class LumoraColorPicker extends StatelessWidget {
  const LumoraColorPicker({
    super.key,
    required this.colors,
    required this.selected,
    required this.onChanged,
  });

  final Map<String, Color> colors;
  final String? selected;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: LumoraSpacing.xs,
    children: [
      for (final color in colors.entries)
        LumoraCategoryChip(
          label: color.key,
          selected: selected == color.key,
          avatar: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.value,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: const SizedBox.square(dimension: 20),
          ),
          onSelected: onChanged == null ? null : (_) => onChanged!(color.key),
        ),
    ],
  );
}
