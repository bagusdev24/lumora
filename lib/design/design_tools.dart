import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'design_document.dart';

class DesignToolRow extends StatelessWidget {
  const DesignToolRow({super.key, required this.items});
  final List<(String, IconData, VoidCallback)> items;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (name, icon, action) in items)
          Tooltip(
            message: name,
            excludeFromSemantics: true,
            child: TextButton(
              onPressed: action,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 21),
                  Text(name, style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

Future<DesignFormat?> chooseFormat(
  BuildContext context,
  DesignFormat current,
) => showModalBottomSheet<DesignFormat>(
  context: context,
  showDragHandle: true,
  builder: (ctx) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        for (final format in DesignFormat.values)
          ListTile(
            selected: format == current,
            leading: Icon(
              format == DesignFormat.story
                  ? Icons.stay_current_portrait
                  : Icons.aspect_ratio,
            ),
            title: Text(switch (format) {
              DesignFormat.post => 'Instagram Post',
              DesignFormat.story => 'Instagram Story',
              DesignFormat.portrait => 'Instagram Portrait',
              DesignFormat.thumbnail => 'YouTube Thumbnail',
            }),
            subtitle: Text(
              '${format.size.width.toInt()} × ${format.size.height.toInt()}',
            ),
            onTap: () => Navigator.pop(ctx, format),
          ),
      ],
    ),
  ),
);

Future<int?> chooseLayer(
  BuildContext context,
  DesignDocument page,
  int selected,
) {
  final c = AppLocalizations.of(context)!;
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          if (page.layers.isEmpty) ListTile(title: Text(c.designEmpty)),
          for (var i = page.layers.length - 1; i >= 0; i--)
            ListTile(
              selected: i == selected,
              leading: Text('${i + 1}'),
              title: Text(switch (page.layers[i].kind) {
                LayerKind.photo => c.designPhoto,
                LayerKind.shape => c.designRectangle,
                LayerKind.asset => c.designAsset,
                LayerKind.text => page.layers[i].text,
              }),
              onTap: () => Navigator.pop(ctx, i),
            ),
        ],
      ),
    ),
  );
}

String hex(int value) => value.toRadixString(16).substring(2).toUpperCase();
int? parseColor(String raw) {
  final s = raw.trim().replaceFirst(RegExp(r'^#'), '');
  return RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(s)
      ? int.parse('ff$s', radix: 16)
      : null;
}

Future<int?> chooseColor(BuildContext context, int initial) {
  final c = AppLocalizations.of(context)!;
  var input = hex(initial);
  return showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => AlertDialog(
        scrollable: true,
        title: Text(c.productBackgroundColor),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              children: [
                for (final color in [
                  Colors.white,
                  Colors.black,
                  LumoraColors.deepGlacier,
                  LumoraColors.glacierPrimary,
                  LumoraColors.skyBlue,
                  LumoraColors.iceBlue,
                ])
                  IconButton(
                    tooltip: c.productColorSwatch(hex(color.toARGB32())),
                    onPressed: () => Navigator.pop(ctx, color.toARGB32()),
                    icon: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(ctx).colorScheme.outline,
                        ),
                      ),
                      child: const SizedBox.square(dimension: 28),
                    ),
                  ),
              ],
            ),
            TextFormField(
              initialValue: input,
              decoration: InputDecoration(labelText: c.productCustomColor),
              onChanged: (s) => refresh(() => input = s),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: parseColor(input) == null
                ? null
                : () => Navigator.pop(ctx, parseColor(input)),
            child: Text(c.presetSaveAction),
          ),
        ],
      ),
    ),
  );
}

Future<DesignLayer?> transformLayer(BuildContext context, DesignLayer layer) {
  final c = AppLocalizations.of(context)!;
  var l = layer;
  return showModalBottomSheet<DesignLayer>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) {
        Widget slider(
          String label,
          double v,
          double min,
          double max,
          DesignLayer Function(double) update, {
          bool angle = false,
        }) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$label  ${angle ? '${(v * 180 / math.pi).round()}°' : '${(v * 100).round()}%'}',
            ),
            Slider(
              value: v.clamp(min, max),
              min: min,
              max: max,
              divisions: angle ? 360 : ((max - min) * 100).round(),
              onChanged: (value) => refresh(() => l = update(value)),
            ),
          ],
        );
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              slider('X', l.x, 0, 1, (v) => l.copyWith(x: v)),
              slider('Y', l.y, 0, 1, (v) => l.copyWith(y: v)),
              slider(
                c.designWidth,
                l.width,
                .02,
                3,
                (v) => l.copyWith(width: v),
              ),
              slider(
                c.designHeight,
                l.height,
                .02,
                3,
                (v) => l.copyWith(height: v),
              ),
              slider(
                c.productRotation,
                l.angle,
                -math.pi,
                math.pi,
                (v) => l.copyWith(angle: v),
                angle: true,
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, l),
                child: Text(c.presetSaveAction),
              ),
            ],
          ),
        );
      },
    ),
  );
}
