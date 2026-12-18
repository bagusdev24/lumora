/// Toolbars, pickers and property sheets for the design editor.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'design_document.dart';
import 'design_editor.dart';
import 'design_renderer.dart';
import 'design_templates.dart' show logoSlot;

typedef DesignTool = (String, IconData, VoidCallback?);

class DesignToolRow extends StatelessWidget {
  const DesignToolRow({super.key, required this.items});
  final List<DesignTool> items;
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

String formatName(DesignFormat format, AppLocalizations c) => switch (format) {
  DesignFormat.post => 'Instagram Post',
  DesignFormat.story => 'Instagram Story',
  DesignFormat.portrait => 'Instagram Portrait',
  DesignFormat.thumbnail => 'YouTube Thumbnail',
  DesignFormat.landscape => c.designLandscape,
  DesignFormat.marketplace => c.designMarketplace,
  DesignFormat.poster => c.designPoster,
  DesignFormat.custom => c.designCustomSize,
};

String layerName(DesignLayer layer, AppLocalizations c) => layer.name.isNotEmpty
    ? layer.name
    : switch (layer.kind) {
        LayerKind.photo => c.designPhoto,
        LayerKind.shape => shapeName(layer.shape, c),
        LayerKind.asset => c.designAsset,
        LayerKind.text => layer.text.replaceAll('\n', ' '),
      };

String shapeName(ShapeKind shape, AppLocalizations c) => switch (shape) {
  ShapeKind.rectangle => c.designRectangle,
  ShapeKind.rounded => c.designRounded,
  ShapeKind.ellipse => c.designEllipse,
  ShapeKind.triangle => c.designTriangle,
  ShapeKind.line => c.designLine,
  ShapeKind.arrow => c.designArrow,
  ShapeKind.badge => c.designBadge,
  ShapeKind.divider => c.designDivider,
};

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: builder,
    );

/// Edits a copy of [initial] and returns it on Save, so one sheet visit is one
/// undo step.
Future<T?> editSheet<T>(
  BuildContext context,
  T initial,
  List<Widget> Function(BuildContext, T value, ValueChanged<T> set) build,
) {
  var value = initial;
  return _sheet<T>(
    context,
    (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            ...build(ctx, value, (next) => refresh(() => value = next)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, value),
              child: Text(AppLocalizations.of(ctx)!.presetSaveAction),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _slider(
  String label,
  double value,
  double min,
  double max,
  ValueChanged<double> changed, {
  String Function(double)? format,
}) {
  final shown = (format ?? (v) => v.round().toString())(value);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label  $shown'),
      Semantics(
        label: label,
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          semanticFormatterCallback: format,
          onChanged: changed,
        ),
      ),
    ],
  );
}

String _percent(double v) => '${(v * 100).round()}%';

Widget _switch(String label, bool value, ValueChanged<bool> changed) =>
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: value,
      onChanged: changed,
    );

Widget _choices<T>(
  List<(T, String)> options,
  T selected,
  ValueChanged<T> changed,
) => Wrap(
  spacing: 8,
  children: [
    for (final (value, label) in options)
      ChoiceChip(
        label: Text(label),
        selected: value == selected,
        onSelected: (_) => changed(value),
      ),
  ],
);

Widget _colorTile(
  BuildContext context,
  String label,
  int color,
  ValueChanged<int> changed,
) => ListTile(
  contentPadding: EdgeInsets.zero,
  title: Text(label),
  subtitle: Text('#${hex(color)}'),
  trailing: _Swatch(color),
  onTap: () async {
    final next = await chooseColor(context, color);
    if (next != null) changed(next);
  },
);

class _Swatch extends StatelessWidget {
  const _Swatch(this.color);
  final int color;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Color(color),
      shape: BoxShape.circle,
      border: Border.all(color: Theme.of(context).colorScheme.outline),
    ),
    child: const SizedBox.square(dimension: 28),
  );
}

/// A format, or a validated custom size.
Future<(DesignFormat, Size?)?> chooseFormat(
  BuildContext context,
  DesignDocument page,
) {
  final c = AppLocalizations.of(context)!;
  return _sheet(
    context,
    (ctx) => ListView(
      shrinkWrap: true,
      children: [
        for (final format in DesignFormat.values)
          if (format != DesignFormat.custom)
            ListTile(
              selected: format == page.format,
              leading: Icon(
                format.size.aspectRatio < 1
                    ? Icons.stay_current_portrait
                    : Icons.aspect_ratio,
              ),
              title: Text(formatName(format, c)),
              subtitle: Text(
                '${format.size.width.toInt()} × ${format.size.height.toInt()}',
              ),
              onTap: () =>
                  Navigator.pop<(DesignFormat, Size?)>(ctx, (format, null)),
            ),
        ListTile(
          selected: page.format == DesignFormat.custom,
          leading: const Icon(Icons.straighten),
          title: Text(c.designCustomSize),
          onTap: () async {
            final size = await _customSize(ctx, page.size);
            if (size != null && ctx.mounted) {
              Navigator.pop<(DesignFormat, Size?)>(ctx, (
                DesignFormat.custom,
                size,
              ));
            }
          },
        ),
      ],
    ),
  );
}

Future<Size?> _customSize(BuildContext context, Size initial) {
  final c = AppLocalizations.of(context)!;
  var width = '${initial.width.toInt()}', height = '${initial.height.toInt()}';
  return showDialog<Size>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) {
        final w = int.tryParse(width), h = int.tryParse(height);
        final ok = w != null && h != null && DesignDocument.validCanvas(w, h);
        return AlertDialog(
          scrollable: true,
          title: Text(c.designCustomSize),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (label, value, set) in [
                (c.designWidth, width, (String v) => width = v),
                (c.designHeight, height, (String v) => height = v),
              ])
                TextFormField(
                  initialValue: value,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: '$label (px)'),
                  onChanged: (v) => refresh(() => set(v)),
                ),
              Text(c.designSizeRule(minCanvasEdge, maxCanvasEdge)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(c.cancelAction),
            ),
            FilledButton(
              onPressed: ok
                  ? () => Navigator.pop(ctx, Size(w.toDouble(), h.toDouble()))
                  : null,
              child: Text(c.presetSaveAction),
            ),
          ],
        );
      },
    ),
  );
}

Future<ShapeKind?> chooseShape(BuildContext context) {
  final c = AppLocalizations.of(context)!;
  return _sheet(
    context,
    (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final shape in ShapeKind.values)
            SizedBox(
              width: 112,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: () => Navigator.pop(ctx, shape),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      CustomPaint(
                        size: const Size(40, 32),
                        painter: _ShapeIcon(
                          shape,
                          Theme.of(ctx).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(shapeName(shape, c), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _ShapeIcon extends CustomPainter {
  const _ShapeIcon(this.shape, this.color);
  final ShapeKind shape;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = DesignRenderer.shapePath(shape, Offset.zero & size, 0);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = shape == ShapeKind.line
            ? PaintingStyle.stroke
            : PaintingStyle.fill
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_ShapeIcon old) =>
      old.shape != shape || old.color != color;
}

/// Initial box for a new shape, as page fractions.
DesignLayer newShape(ShapeKind shape, Size page) {
  final (w, h) = switch (shape) {
    ShapeKind.line => (.6, .012),
    ShapeKind.divider => (.6, .03),
    ShapeKind.arrow => (.45, .14),
    ShapeKind.ellipse ||
    ShapeKind.badge ||
    ShapeKind.triangle => (.4, .4 * math.min(1.6, page.width / page.height)),
    _ => (.52, .22),
  };
  return DesignLayer(
    kind: LayerKind.shape,
    shape: shape,
    width: w,
    height: math.min(h, .8),
    color: LumoraColors.glacierPrimary.toARGB32(),
  );
}

Future<DesignLayer?> editTypography(BuildContext context, DesignLayer layer) {
  final c = AppLocalizations.of(context)!;
  return editSheet<DesignLayer>(
    context,
    layer.style == null
        ? layer.copyWith(style: const TextSpec(size: 96))
        : layer,
    (context, l, set) {
      final s = l.style!;
      void style(TextSpec next) => set(l.copyWith(style: next));
      return [
        Text(
          'Plus Jakarta Sans',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        _slider(
          c.designFontSize,
          s.size,
          8,
          400,
          (v) => style(s.copyWith(size: v.roundToDouble())),
        ),
        _switch(c.designBold, l.bold, (v) => set(l.copyWith(bold: v))),
        _switch(c.designItalic, s.italic, (v) => style(s.copyWith(italic: v))),
        _switch(
          c.designUnderline,
          s.underline,
          (v) => style(s.copyWith(underline: v)),
        ),
        _choices(
          [
            (TextAlignment.left, c.designAlignLeft),
            (TextAlignment.center, c.designAlignCenter),
            (TextAlignment.right, c.designAlignRight),
          ],
          s.align,
          (v) => style(s.copyWith(align: v)),
        ),
        _choices(
          [
            (TextAnchor.top, c.designAlignTop),
            (TextAnchor.middle, c.designAlignMiddle),
            (TextAnchor.bottom, c.designAlignBottom),
          ],
          s.anchor,
          (v) => style(s.copyWith(anchor: v)),
        ),
        _slider(
          c.designSpacing,
          s.spacing,
          -10,
          40,
          (v) => style(s.copyWith(spacing: v.roundToDouble())),
        ),
        _slider(
          c.designLineHeight,
          s.lineHeight,
          .8,
          3,
          (v) => style(s.copyWith(lineHeight: (v * 20).round() / 20)),
          format: (v) => v.toStringAsFixed(2),
        ),
        _slider(
          c.designBoxWidth,
          l.width,
          .1,
          1,
          (v) => set(l.copyWith(width: v)),
          format: _percent,
        ),
        _switch(c.designShadow, s.shadow, (v) => style(s.copyWith(shadow: v))),
        _slider(
          c.designOutline,
          s.outline,
          0,
          20,
          (v) => style(s.copyWith(outline: v.roundToDouble())),
        ),
        if (s.outline > 0)
          _colorTile(
            context,
            c.designOutlineColor,
            s.outlineColor,
            (v) => style(s.copyWith(outlineColor: v)),
          ),
      ];
    },
  );
}

/// Fill and outline for shapes; fit, corners, clip and crop for images.
Future<DesignLayer?> editAppearance(
  BuildContext context,
  DesignLayer layer, {
  required Future<String?> Function() replaceImage,
}) {
  final c = AppLocalizations.of(context)!;
  return editSheet<DesignLayer>(context, layer, (context, l, set) {
    if (l.kind == LayerKind.text) {
      return [
        _colorTile(
          context,
          c.designFill,
          l.color,
          (v) => set(l.copyWith(color: v, role: DesignRole.custom)),
        ),
      ];
    }
    final stroke = [
      _slider(
        c.designStrokeWidth,
        l.strokeWidth,
        0,
        60,
        (v) => set(l.copyWith(strokeWidth: v.roundToDouble())),
      ),
      // A line is drawn with its fill color only.
      if (l.kind != LayerKind.shape || l.shape != ShapeKind.line)
        _colorTile(
          context,
          c.designStrokeColor,
          l.stroke,
          (v) => set(l.copyWith(stroke: v, role: DesignRole.custom)),
        ),
    ];
    final corner = _slider(
      c.designCorner,
      l.corner,
      0,
      .5,
      (v) => set(l.copyWith(corner: v)),
      format: _percent,
    );
    if (l.kind == LayerKind.shape) {
      return [
        _colorTile(
          context,
          c.designFill,
          l.color,
          (v) => set(l.copyWith(color: v, role: DesignRole.custom)),
        ),
        if (l.shape != ShapeKind.line) ...[
          _switch(c.designFilled, l.filled, (v) => set(l.copyWith(filled: v))),
          if (l.shape == ShapeKind.rectangle || l.shape == ShapeKind.rounded)
            corner,
        ],
        ...stroke,
      ];
    }
    final crop = l.crop ?? const Rect.fromLTWH(0, 0, 1, 1);
    void cropTo(double left, double top, double right, double bottom) =>
        set(l.copyWith(crop: Rect.fromLTRB(left, top, right, bottom)));
    return [
      OutlinedButton.icon(
        onPressed: () async {
          final data = await replaceImage();
          if (data != null) {
            set(
              l.copyWith(
                kind: LayerKind.asset,
                asset: data,
                crop: null,
                // A chosen logo is no longer the brand's to overwrite.
                role: l.name == logoSlot ? DesignRole.custom : l.role,
              ),
            );
          }
        },
        icon: const Icon(Icons.swap_horiz),
        label: Text(c.designReplace),
      ),
      _choices<LayerFit>(
        [
          (LayerFit.cover, c.designFitCover),
          (LayerFit.contain, c.designFitContain),
          (LayerFit.fill, c.designFitStretch),
        ],
        l.fit ??
            (l.kind == LayerKind.photo ? LayerFit.cover : LayerFit.contain),
        (v) => set(l.copyWith(fit: v)),
      ),
      _choices(
        [
          for (final shape in [
            ShapeKind.rectangle,
            ShapeKind.rounded,
            ShapeKind.ellipse,
            ShapeKind.triangle,
          ])
            (shape, shapeName(shape, c)),
        ],
        l.shape,
        (v) => set(l.copyWith(shape: v)),
      ),
      corner,
      Text(c.designCrop, style: Theme.of(context).textTheme.titleSmall),
      _slider(
        c.designAlignLeft,
        crop.left,
        0,
        .45,
        (v) => cropTo(v, crop.top, crop.right, crop.bottom),
        format: _percent,
      ),
      _slider(
        c.designAlignTop,
        crop.top,
        0,
        .45,
        (v) => cropTo(crop.left, v, crop.right, crop.bottom),
        format: _percent,
      ),
      _slider(
        c.designAlignRight,
        1 - crop.right,
        0,
        .45,
        (v) => cropTo(crop.left, crop.top, 1 - v, crop.bottom),
        format: _percent,
      ),
      _slider(
        c.designAlignBottom,
        1 - crop.bottom,
        0,
        .45,
        (v) => cropTo(crop.left, crop.top, crop.right, 1 - v),
        format: _percent,
      ),
      ...stroke,
    ];
  });
}

/// Numeric position, size and rotation: the alternative to gestures.
Future<DesignLayer?> editTransform(
  BuildContext context,
  DesignLayer layer,
  Size page,
) {
  final c = AppLocalizations.of(context)!;
  var l = layer;
  var lock = true, revision = 0;
  // Taken once: half-typed numbers must not redefine the proportions.
  var ratio = layer.height / layer.width;
  return editSheet<int>(context, 0, (context, tick, set) {
    void change(DesignLayer Function() next, {bool rebuild = false}) {
      try {
        l = next();
      } on FormatException {
        return;
      }
      // Bumping the revision reloads fields that another field changed.
      if (rebuild) revision++;
      set(tick + 1);
    }

    Widget field(String label, double value, void Function(double) apply) =>
        TextFormField(
          key: ValueKey('$label-$revision'),
          initialValue: '${value.round()}',
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: InputDecoration(labelText: label),
          onChanged: (text) {
            final v = double.tryParse(text);
            if (v != null && v.isFinite) apply(v);
          },
        );
    double fraction(double v) => v.clamp(0.0, 1.0);
    double extent(double v) => v.clamp(.002, 3.0);
    return [
      field(
        'X (px)',
        l.x * page.width,
        (v) => change(() => l.copyWith(x: fraction(v / page.width))),
      ),
      field(
        'Y (px)',
        l.y * page.height,
        (v) => change(() => l.copyWith(y: fraction(v / page.height))),
      ),
      field('${c.designWidth} (px)', l.width * page.width, (v) {
        final next = extent(v / page.width);
        change(
          () => l.copyWith(
            width: next,
            height: lock ? extent(next * ratio) : l.height,
          ),
          rebuild: lock,
        );
      }),
      field('${c.designHeight} (px)', l.height * page.height, (v) {
        final next = extent(v / page.height);
        change(
          () => l.copyWith(
            height: next,
            width: lock ? extent(next / ratio) : l.width,
          ),
          rebuild: lock,
        );
      }),
      field(
        '${c.productRotation} (°)',
        l.angle * 180 / math.pi,
        (v) => change(
          () => l.copyWith(angle: v.clamp(-180.0, 180.0) * math.pi / 180),
        ),
      ),
      _switch(c.designLockAspect, lock, (v) {
        lock = v;
        if (v) ratio = l.height / l.width;
        change(() => l);
      }),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: () =>
                change(() => l.copyWith(x: .5, y: .5), rebuild: true),
            child: Text(c.designCenter),
          ),
          OutlinedButton(
            onPressed: () => change(
              () => l.copyWith(angle: 0, flipX: false, flipY: false),
              rebuild: true,
            ),
            child: Text(c.designReset),
          ),
        ],
      ),
    ];
  }).then((saved) => saved == null ? null : l);
}

/// Background color, gradient, transparency and picture.
Future<DesignDocument?> editBackground(
  BuildContext context,
  DesignDocument page, {
  required Future<String?> Function() pickImage,
}) {
  final c = AppLocalizations.of(context)!;
  return editSheet<DesignDocument>(context, page, (context, p, set) {
    return [
      _switch(
        c.designTransparent,
        p.transparent,
        (v) => set(p.copyWith(transparent: v)),
      ),
      if (!p.transparent) ...[
        _colorTile(
          context,
          c.productBackgroundColor,
          p.background,
          (v) => set(p.copyWith(background: v)),
        ),
        _switch(
          c.designGradient,
          p.gradient != null,
          (v) => set(
            p.copyWith(gradient: v ? LumoraColors.skyBlue.toARGB32() : null),
          ),
        ),
        if (p.gradient case final end?) ...[
          _colorTile(
            context,
            c.designGradientColor,
            end,
            (v) => set(p.copyWith(gradient: v)),
          ),
          _slider(
            c.designDirection,
            p.gradientAngle,
            0,
            360,
            (v) => set(p.copyWith(gradientAngle: v.roundToDouble())),
            format: (v) => '${v.round()}°',
          ),
        ],
        OutlinedButton.icon(
          onPressed: () async {
            final data = await pickImage();
            if (data == null) return;
            try {
              set(p.copyWith(image: data));
            } on FormatException {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(c.designMax)));
              }
            }
          },
          icon: const Icon(Icons.image_outlined),
          label: Text(c.designBackgroundImage),
        ),
        if (p.image != null) ...[
          _slider(
            c.designScale,
            p.imageScale,
            1,
            4,
            (v) => set(p.copyWith(imageScale: v)),
            format: _percent,
          ),
          _slider(
            'X',
            p.imageX,
            -1,
            1,
            (v) => set(p.copyWith(imageX: v)),
            format: _percent,
          ),
          _slider(
            'Y',
            p.imageY,
            -1,
            1,
            (v) => set(p.copyWith(imageY: v)),
            format: _percent,
          ),
          TextButton(
            onPressed: () => set(
              p.copyWith(image: null, imageScale: 1, imageX: 0, imageY: 0),
            ),
            child: Text(c.designRemoveImage),
          ),
        ],
      ],
    ];
  });
}

/// Ordering, alignment, grouping, flipping and opacity for the selection.
/// [apply] runs an editor operation and refreshes the canvas.
Future<void> showArrange(
  BuildContext context,
  DesignEditor editor,
  void Function(VoidCallback) apply,
) {
  final c = AppLocalizations.of(context)!;
  double? opacity;
  return _sheet<void>(
    context,
    (ctx) => StatefulBuilder(
      builder: (ctx, refresh) {
        void run(VoidCallback action) {
          apply(action);
          refresh(() {});
        }

        final selected = editor.selected;
        Widget button(String label, IconData icon, VoidCallback? action) =>
            OutlinedButton.icon(
              onPressed: action == null ? null : () => run(action),
              icon: Icon(icon, size: 18),
              label: Text(label),
            );
        Widget section(List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(spacing: 8, runSpacing: 8, children: children),
        );
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            section([
              button(
                c.designToFront,
                Icons.vertical_align_top,
                () => editor.arrange(Arrange.front),
              ),
              button(
                c.designUp,
                Icons.flip_to_front,
                () => editor.arrange(Arrange.forward),
              ),
              button(
                c.designDown,
                Icons.flip_to_back,
                () => editor.arrange(Arrange.backward),
              ),
              button(
                c.designToBack,
                Icons.vertical_align_bottom,
                () => editor.arrange(Arrange.back),
              ),
            ]),
            section([
              for (final (label, icon, to) in [
                (c.designAlignLeft, Icons.align_horizontal_left, Align2.left),
                (
                  c.designAlignCenter,
                  Icons.align_horizontal_center,
                  Align2.center,
                ),
                (
                  c.designAlignRight,
                  Icons.align_horizontal_right,
                  Align2.right,
                ),
                (c.designAlignTop, Icons.align_vertical_top, Align2.top),
                (
                  c.designAlignMiddle,
                  Icons.align_vertical_center,
                  Align2.middle,
                ),
                (
                  c.designAlignBottom,
                  Icons.align_vertical_bottom,
                  Align2.bottom,
                ),
              ])
                button(label, icon, () => editor.align(to)),
              button(
                c.designDistributeH,
                Icons.horizontal_distribute,
                selected.length < 3
                    ? null
                    : () => editor.distribute(horizontal: true),
              ),
              button(
                c.designDistributeV,
                Icons.vertical_distribute,
                selected.length < 3
                    ? null
                    : () => editor.distribute(horizontal: false),
              ),
            ]),
            section([
              button(
                c.designGroup,
                Icons.group_work_outlined,
                selected.length < 2 ? null : editor.group,
              ),
              button(
                c.designUngroup,
                Icons.workspaces_outline,
                selected.any((l) => l.group != null) ? editor.ungroup : null,
              ),
              button(
                c.designFlipH,
                Icons.flip,
                () => editor.updateSelected((l) => l.copyWith(flipX: !l.flipX)),
              ),
              button(
                c.designFlipV,
                Icons.flip_camera_android,
                () => editor.updateSelected((l) => l.copyWith(flipY: !l.flipY)),
              ),
            ]),
            if (selected.isNotEmpty)
              _slider(
                c.designOpacity,
                opacity ?? selected.first.opacity,
                0,
                1,
                (v) => refresh(() => opacity = v),
                format: _percent,
              ),
            if (selected.isNotEmpty)
              TextButton(
                onPressed: opacity == null
                    ? null
                    : () => run(() {
                        final value = opacity!;
                        editor.updateSelected(
                          (l) => l.copyWith(opacity: value),
                        );
                        opacity = null;
                      }),
                child: Text(c.designApplyOpacity),
              ),
          ],
        );
      },
    ),
  );
}

/// The accessible layer list. Top of the list is the front of the page.
class LayerList extends StatelessWidget {
  const LayerList({super.key, required this.editor, required this.apply});
  final DesignEditor editor;
  final void Function(VoidCallback) apply;

  Future<void> _rename(BuildContext context, DesignLayer layer) async {
    final c = AppLocalizations.of(context)!;
    var input = layer.name;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(c.designRename),
        content: TextFormField(
          initialValue: input,
          autofocus: true,
          maxLength: 40,
          onChanged: (v) => input = v,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx, input.trim()),
            child: Text(c.presetSaveAction),
          ),
        ],
      ),
    );
    if (name != null && name.length <= 40) {
      apply(() => editor.rename(layer.id, name.replaceAll('\n', ' ')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final layers = editor.page.layers;
    return ListView.builder(
      shrinkWrap: true,
      itemCount: layers.isEmpty ? 1 : layers.length,
      itemBuilder: (context, index) {
        if (layers.isEmpty) return ListTile(title: Text(c.designEmpty));
        final i = layers.length - 1 - index, l = layers[i];
        final selected = editor.selection.contains(l.id);
        return ListTile(
          key: ValueKey(l.id),
          selected: selected,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          leading: Checkbox(
            value: selected,
            semanticLabel: c.designSelectMore,
            onChanged: (_) => apply(() => editor.toggle(l.id)),
          ),
          title: Text(
            layerName(l, c),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => apply(() => editor.select(l.id)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (l.group != null) Text(c.designGrouped),
              Wrap(
                children: [
                  IconButton(
                    tooltip: l.visible ? c.designHide : c.designShow,
                    onPressed: () =>
                        apply(() => editor.setVisible(l.id, !l.visible)),
                    icon: Icon(
                      l.visible ? Icons.visibility : Icons.visibility_off,
                    ),
                  ),
                  IconButton(
                    tooltip: l.locked ? c.designUnlock : c.designLock,
                    onPressed: () =>
                        apply(() => editor.setLocked(l.id, !l.locked)),
                    icon: Icon(l.locked ? Icons.lock : Icons.lock_open),
                  ),
                  IconButton(
                    tooltip: c.designRename,
                    onPressed: l.locked ? null : () => _rename(context, l),
                    icon: const Icon(Icons.drive_file_rename_outline),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> showLayers(
  BuildContext context,
  DesignEditor editor,
  void Function(VoidCallback) apply,
) => _sheet<void>(
  context,
  (ctx) => StatefulBuilder(
    builder: (ctx, refresh) => LayerList(
      editor: editor,
      apply: (action) {
        apply(action);
        refresh(() {});
      },
    ),
  ),
);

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
                    icon: _Swatch(color.toARGB32()),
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
