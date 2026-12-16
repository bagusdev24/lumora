/// Product Studio tool panels. Each control previews drafts while dragged and
/// commits one history entry when released; every slider value can also be
/// typed for precise input.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../export/export_pipeline.dart' show SocialPreset;
import '../l10n/generated/app_localizations.dart';
import '../processing/adjustments.dart';
import '../workspace/adjustment_controls.dart';
import 'product_composition.dart';
import 'product_edit.dart';
import 'product_mask.dart';
import 'product_segmentation.dart' show MaskInitialization;
import 'product_session.dart';
import 'product_templates.dart';

String productToolName(ProductTool tool, AppLocalizations copy) =>
    switch (tool) {
      ProductTool.mask => copy.productToolRemove,
      ProductTool.background => copy.productToolBackground,
      ProductTool.transform => copy.productToolTransform,
      ProductTool.shadow => copy.productToolShadow,
      ProductTool.adjust => copy.productToolAdjust,
      ProductTool.templates => copy.productToolTemplates,
    };

IconData productToolIcon(ProductTool tool) => switch (tool) {
  ProductTool.mask => Icons.auto_fix_normal_outlined,
  ProductTool.background => Icons.wallpaper_outlined,
  ProductTool.transform => Icons.open_with,
  ProductTool.shadow => Icons.gradient_outlined,
  ProductTool.adjust => Icons.tune,
  ProductTool.templates => Icons.dashboard_customize_outlined,
};

String productOperationName(
  ProductOperation operation,
  AppLocalizations copy,
) => switch (operation) {
  ProductOperation.mask => copy.productOpMask,
  ProductOperation.maskReset => copy.productOpMaskReset,
  ProductOperation.background => copy.productToolBackground,
  ProductOperation.canvas => copy.productCanvasSize,
  ProductOperation.transform => copy.productToolTransform,
  ProductOperation.shadow => copy.productToolShadow,
  ProductOperation.adjust => copy.productToolAdjust,
  ProductOperation.template => copy.productOpTemplate,
  ProductOperation.reset => copy.productOpReset,
};

String productTemplateName(String id, AppLocalizations copy) => switch (id) {
  'product.clean_commerce' => copy.templateCleanCommerce,
  'product.luxury_noir' => copy.templateLuxuryNoir,
  'product.glacier_product' => copy.templateGlacierProduct,
  'product.soft_pastel' => copy.templateSoftPastel,
  'product.natural_essence' => copy.templateNaturalEssence,
  'product.minimal_studio' => copy.templateMinimalStudio,
  'product.premium_beauty' => copy.templatePremiumBeauty,
  'product.food_catalog' => copy.templateFoodCatalog,
  'product.modern_technology' => copy.templateModernTechnology,
  'product.fashion_catalog' => copy.templateFashionCatalog,
  'product.warm_lifestyle' => copy.templateWarmLifestyle,
  'product.bold_campaign' => copy.templateBoldCampaign,
  _ => id,
};

/// A slider bound to one value of the session's edit.
class _EditSlider extends StatelessWidget {
  const _EditSlider({
    required this.session,
    required this.label,
    required this.spec,
    required this.read,
    required this.write,
    required this.operation,
  });

  final ProductSession session;
  final String label;
  final SliderSpec spec;
  final double Function(ProductEdit edit) read;
  final ProductEdit Function(ProductEdit edit, double value) write;
  final ProductOperation operation;

  @override
  Widget build(BuildContext context) => AdjustmentSlider(
    label: label,
    value: read(session.edit),
    spec: spec,
    onChanged: (v) => session.draft(write(session.committed.edit, v)),
    onChangeEnd: (v) =>
        session.commit(write(session.committed.edit, v), operation),
  );
}

class _PanelBody extends StatelessWidget {
  const _PanelBody({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      LumoraSpacing.md,
      LumoraSpacing.sm,
      LumoraSpacing.md,
      LumoraSpacing.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: LumoraSpacing.sm,
      bottom: LumoraSpacing.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = LumoraThemeTokens.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: tokens.secondaryText);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: tokens.secondaryText),
            const SizedBox(width: LumoraSpacing.xs),
          ],
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: LumoraSpacing.xs),
    child: Wrap(
      spacing: LumoraSpacing.xs,
      runSpacing: LumoraSpacing.xs,
      children: children,
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.icon, this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(
        LumoraSpacing.touchTarget,
        LumoraSpacing.touchTarget,
      ),
    ),
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    label: Text(label),
  );
}

// Mask ----------------------------------------------------------------------

class ProductMaskPanel extends StatelessWidget {
  const ProductMaskPanel({
    super.key,
    required this.session,
    required this.initialization,
  });

  final ProductSession session;
  final MaskInitialization initialization;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return _PanelBody(
      children: [
        SegmentedButton<MaskBrushMode>(
          segments: [
            ButtonSegment(
              value: MaskBrushMode.erase,
              icon: const Icon(Icons.remove_circle_outline),
              label: Text(copy.productBrushErase),
            ),
            ButtonSegment(
              value: MaskBrushMode.restore,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(copy.productBrushRestore),
            ),
          ],
          selected: {session.brushMode},
          onSelectionChanged: (s) => session.setBrush(mode: s.first),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        AdjustmentSlider(
          label: copy.productBrushSize,
          value: (session.brushSize * 100).roundToDouble(),
          spec: const SliderSpec(
            min: 1,
            max: 25,
            neutral: 6,
            unit: '%',
            signed: false,
          ),
          onChanged: (v) => session.setBrush(size: v / 100),
          onChangeEnd: (v) => session.setBrush(size: v / 100),
        ),
        AdjustmentSlider(
          label: copy.productBrushSoftness,
          value: ((1 - session.brushHardness) * 100).roundToDouble(),
          spec: const SliderSpec(
            min: 0,
            max: 100,
            neutral: 40,
            unit: '%',
            signed: false,
          ),
          onChanged: (v) => session.setBrush(hardness: 1 - v / 100),
          onChangeEnd: (v) => session.setBrush(hardness: 1 - v / 100),
        ),
        _Note(copy.productBrushHint, icon: Icons.touch_app_outlined),
        if (session.historyFull)
          Text(
            copy.productMaskHistoryFull,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        _Actions(
          children: [
            _Action(
              label: copy.productResetMask,
              icon: Icons.restart_alt,
              onPressed: session.mask.isEdited ? session.resetMask : null,
            ),
          ],
        ),
        if (initialization == MaskInitialization.sourceAlpha)
          _Note(copy.productStartedFromAlpha, icon: Icons.layers_outlined),
        const SizedBox(height: LumoraSpacing.sm),
        const ProductAutoRemovalNotice(),
      ],
    );
  }
}

/// Explains, without implying otherwise, that automatic removal is not
/// available in this build.
class ProductAutoRemovalNotice extends StatelessWidget {
  const ProductAutoRemovalNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: tokens.secondaryText, width: 2),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: LumoraSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.productAutoRemovalTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: LumoraSpacing.xxs),
              Text(
                copy.productAutoRemovalUnavailable,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Background ------------------------------------------------------------------

/// Curated solid colors: neutrals first, then the Glacier palette.
const productSwatches = <int>[
  0xFFFFFFFF,
  0xFFF3F3F1,
  0xFFEAE6E0,
  0xFFF4E8D9,
  0xFFFFF1EB,
  0xFFDDE7D6,
  0xFFEAF6FF,
  0xFFB9DEFF,
  0xFF5BAFF9,
  0xFF1579E6,
  0xFF0D3E7C,
  0xFF0A1F44,
  0xFF242426,
  0xFF000000,
];

String hexOf(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

int? parseHexColor(String text) {
  final match = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(text.trim());
  if (match == null) return null;
  return 0xFF000000 | int.parse(match.group(1)!, radix: 16);
}

class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onSelected});
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Wrap(
      spacing: LumoraSpacing.xxs,
      runSpacing: LumoraSpacing.xxs,
      children: [
        for (final color in productSwatches)
          Semantics(
            button: true,
            selected: selected == color,
            label: copy.productColorSwatch(hexOf(color)),
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => onSelected(color),
              child: SizedBox.square(
                dimension: LumoraSpacing.touchTarget,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(color),
                      border: Border.all(
                        color: selected == color
                            ? LumoraThemeTokens.of(context).action
                            : theme.colorScheme.outline,
                        width: selected == color ? 3 : 1,
                      ),
                    ),
                    child: const SizedBox.square(dimension: 32),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HexField extends StatefulWidget {
  const _HexField({required this.value, required this.onSubmitted});
  final int value;
  final ValueChanged<int> onSubmitted;

  @override
  State<_HexField> createState() => _HexFieldState();
}

class _HexFieldState extends State<_HexField> {
  late final _controller = TextEditingController(text: hexOf(widget.value));
  String? _error;

  @override
  void didUpdateWidget(_HexField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _controller.text = hexOf(widget.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String text) {
    final color = parseHexColor(text);
    setState(
      () => _error = color == null
          ? AppLocalizations.of(context)!.productHexError
          : null,
    );
    if (color != null) widget.onSubmitted(color);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: LumoraSpacing.xs),
    child: TextField(
      controller: _controller,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context)!.productCustomColor,
        errorText: _error,
        isDense: true,
      ),
      textInputAction: TextInputAction.done,
      onSubmitted: _submit,
    ),
  );
}

class ProductBackgroundPanel extends StatelessWidget {
  const ProductBackgroundPanel({
    super.key,
    required this.session,
    required this.onChooseImage,
    required this.choosingImage,
    required this.missingImage,
  });

  final ProductSession session;
  final VoidCallback? onChooseImage;
  final bool choosingImage;
  final bool missingImage;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final edit = session.edit;
    final background = edit.background;
    void set(ProductBackgroundSpec spec) => session.commit(
      session.committed.edit.copyWith(background: spec),
      ProductOperation.background,
    );
    final kinds = {
      ProductBackgroundKind.transparent: copy.backgroundTransparent,
      ProductBackgroundKind.solid: copy.productBackgroundColor,
      ProductBackgroundKind.linearGradient: copy.productBackgroundGradient,
      ProductBackgroundKind.image: copy.productBackgroundImage,
    };
    final children = <Widget>[
      Wrap(
        spacing: LumoraSpacing.xs,
        runSpacing: LumoraSpacing.xs,
        children: [
          for (final entry in kinds.entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: background.kind == entry.key,
              onSelected: (_) => switch (entry.key) {
                ProductBackgroundKind.transparent => set(
                  const ProductBackgroundSpec.transparent(),
                ),
                ProductBackgroundKind.solid => set(
                  ProductBackgroundSpec.solid(
                    background.kind == ProductBackgroundKind.linearGradient
                        ? background.argb
                        : 0xFFFFFFFF,
                  ),
                ),
                ProductBackgroundKind.linearGradient => set(
                  ProductBackgroundSpec.gradient(
                    background.kind == ProductBackgroundKind.solid
                        ? background.argb
                        : 0xFFEAF6FF,
                    0xFFB9DEFF,
                  ),
                ),
                ProductBackgroundKind.image => onChooseImage?.call(),
              },
            ),
        ],
      ),
    ];
    switch (background.kind) {
      case ProductBackgroundKind.transparent:
        children.add(_Note(copy.productTransparentNote, icon: Icons.grid_4x4));
      case ProductBackgroundKind.solid:
        children.addAll([
          _Heading(copy.productBackgroundColor),
          _Swatches(
            selected: background.argb,
            onSelected: (c) => set(ProductBackgroundSpec.solid(c)),
          ),
          _HexField(
            value: background.argb,
            onSubmitted: (c) => set(ProductBackgroundSpec.solid(c)),
          ),
        ]);
      case ProductBackgroundKind.linearGradient:
        ProductBackgroundSpec gradient({
          int? start,
          int? end,
          GradientAxis? axis,
        }) => ProductBackgroundSpec.gradient(
          start ?? background.argb,
          end ?? background.endArgb,
          axis: axis ?? background.axis,
        );
        children.addAll([
          _Heading(copy.productGradientStart),
          _Swatches(
            selected: background.argb,
            onSelected: (c) => set(gradient(start: c)),
          ),
          _Heading(copy.productGradientEnd),
          _Swatches(
            selected: background.endArgb,
            onSelected: (c) => set(gradient(end: c)),
          ),
          _Heading(copy.productGradientDirection),
          SegmentedButton<GradientAxis>(
            segments: [
              ButtonSegment(
                value: GradientAxis.vertical,
                icon: const Icon(Icons.south),
                label: Text(copy.productGradientVertical),
              ),
              ButtonSegment(
                value: GradientAxis.horizontal,
                icon: const Icon(Icons.east),
                label: Text(copy.productGradientHorizontal),
              ),
            ],
            selected: {background.axis},
            onSelectionChanged: (s) => set(gradient(axis: s.first)),
          ),
        ]);
      case ProductBackgroundKind.image:
        ProductEdit withImage(ProductEdit e, ProductTransform t) =>
            e.copyWith(background: e.background.withImageTransform(t));
        if (missingImage) {
          children.add(
            _Note(
              copy.productBackgroundMissing,
              icon: Icons.broken_image_outlined,
            ),
          );
        }
        children.addAll([
          _Actions(
            children: [
              _Action(
                label: copy.productReplaceImage,
                icon: Icons.add_photo_alternate_outlined,
                onPressed: choosingImage ? null : onChooseImage,
              ),
              _Action(
                label: copy.productResetPosition,
                icon: Icons.restart_alt,
                onPressed: background.imageTransform == const ProductTransform()
                    ? null
                    : () => session.commit(
                        withImage(
                          session.committed.edit,
                          const ProductTransform(),
                        ),
                        ProductOperation.background,
                      ),
              ),
            ],
          ),
          _EditSlider(
            session: session,
            label: copy.productHorizontalPosition,
            spec: _positionSpec,
            read: (e) => e.background.imageTransform.centerX * 100,
            write: (e, v) => withImage(
              e,
              e.background.imageTransform.copyWith(centerX: v / 100),
            ),
            operation: ProductOperation.background,
          ),
          _EditSlider(
            session: session,
            label: copy.productVerticalPosition,
            spec: _positionSpec,
            read: (e) => e.background.imageTransform.centerY * 100,
            write: (e, v) => withImage(
              e,
              e.background.imageTransform.copyWith(centerY: v / 100),
            ),
            operation: ProductOperation.background,
          ),
          _EditSlider(
            session: session,
            label: copy.productScale,
            spec: const SliderSpec(
              min: 100,
              max: 400,
              neutral: 100,
              unit: '%',
              signed: false,
            ),
            read: (e) => e.background.imageTransform.scale * 100,
            write: (e, v) => withImage(
              e,
              e.background.imageTransform.copyWith(scale: v / 100),
            ),
            operation: ProductOperation.background,
          ),
          _Note(copy.productImageBackgroundNote, icon: Icons.lock_outline),
        ]);
    }
    if (choosingImage) {
      children.add(
        const Padding(
          padding: EdgeInsets.only(top: LumoraSpacing.xs),
          child: LinearProgressIndicator(minHeight: 2),
        ),
      );
    }
    return _PanelBody(children: children);
  }
}

const _positionSpec = SliderSpec(
  min: 0,
  max: 100,
  neutral: 50,
  unit: '%',
  signed: false,
);

// Transform -------------------------------------------------------------------

class ProductTransformPanel extends StatelessWidget {
  const ProductTransformPanel({super.key, required this.session});
  final ProductSession session;

  static const sizes = [
    SocialPreset.square,
    SocialPreset.portrait,
    SocialPreset.story,
    SocialPreset.landscape,
    SocialPreset.marketplace,
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final edit = session.edit;
    final t = edit.transform;
    ProductEdit withTransform(ProductEdit e, ProductTransform t) =>
        e.copyWith(transform: t);
    final current = (edit.canvasWidth, edit.canvasHeight);
    final known = sizes.any((s) => (s.width, s.height) == current);
    String sizeName(SocialPreset preset) => switch (preset) {
      SocialPreset.square => copy.socialSquare,
      SocialPreset.portrait => copy.socialPortrait,
      SocialPreset.story => copy.socialStory,
      SocialPreset.landscape => copy.socialLandscape,
      SocialPreset.marketplace => copy.socialMarketplace,
      SocialPreset.portraitPhoto => copy.socialPortraitPhoto,
    };
    return _PanelBody(
      children: [
        _Heading(copy.productCanvasSize),
        Wrap(
          spacing: LumoraSpacing.xs,
          runSpacing: LumoraSpacing.xs,
          children: [
            for (final preset in sizes)
              ChoiceChip(
                label: Text(
                  '${sizeName(preset)} · ${preset.width}×${preset.height}',
                ),
                selected: current == (preset.width, preset.height),
                onSelected: (_) => session.commit(
                  session.committed.edit.copyWith(
                    canvasWidth: preset.width,
                    canvasHeight: preset.height,
                  ),
                  ProductOperation.canvas,
                ),
              ),
            if (!known)
              ChoiceChip(
                label: Text(
                  copy.productTemplateSize(edit.canvasWidth, edit.canvasHeight),
                ),
                selected: true,
                onSelected: (_) {},
              ),
          ],
        ),
        _Heading(copy.productToolTransform),
        _EditSlider(
          session: session,
          label: copy.productHorizontalPosition,
          spec: _positionSpec,
          read: (e) => e.transform.centerX * 100,
          write: (e, v) =>
              withTransform(e, e.transform.copyWith(centerX: v / 100)),
          operation: ProductOperation.transform,
        ),
        _EditSlider(
          session: session,
          label: copy.productVerticalPosition,
          spec: _positionSpec,
          read: (e) => e.transform.centerY * 100,
          write: (e, v) =>
              withTransform(e, e.transform.copyWith(centerY: v / 100)),
          operation: ProductOperation.transform,
        ),
        _EditSlider(
          session: session,
          label: copy.productScale,
          spec: const SliderSpec(
            min: 5,
            max: 300,
            neutral: ProductEdit.defaultScale * 100,
            unit: '%',
            signed: false,
          ),
          read: (e) => e.transform.scale * 100,
          write: (e, v) =>
              withTransform(e, e.transform.copyWith(scale: v / 100)),
          operation: ProductOperation.transform,
        ),
        _EditSlider(
          session: session,
          label: copy.productRotation,
          spec: const SliderSpec(min: -180, max: 180, unit: '°'),
          read: (e) => e.transform.rotationRadians * 180 / math.pi,
          write: (e, v) => withTransform(
            e,
            e.transform.copyWith(rotationRadians: v * math.pi / 180),
          ),
          operation: ProductOperation.transform,
        ),
        _Actions(
          children: [
            _Action(
              label: copy.productCenter,
              icon: Icons.filter_center_focus,
              onPressed: t.centerX == 0.5 && t.centerY == 0.5
                  ? null
                  : () => session.commit(
                      withTransform(
                        session.committed.edit,
                        t.copyWith(centerX: 0.5, centerY: 0.5),
                      ),
                      ProductOperation.transform,
                    ),
            ),
            _Action(
              label: copy.productFit,
              icon: Icons.fit_screen_outlined,
              onPressed: () => session.commit(
                withTransform(
                  session.committed.edit,
                  const ProductTransform(scale: 0.9),
                ),
                ProductOperation.transform,
              ),
            ),
            _Action(
              label: copy.productReset,
              icon: Icons.restart_alt,
              onPressed:
                  t == const ProductTransform(scale: ProductEdit.defaultScale)
                  ? null
                  : () => session.commit(
                      withTransform(
                        session.committed.edit,
                        const ProductTransform(scale: ProductEdit.defaultScale),
                      ),
                      ProductOperation.transform,
                    ),
            ),
          ],
        ),
        _Note(copy.productTransformNote, icon: Icons.pan_tool_alt_outlined),
      ],
    );
  }
}

// Shadow ------------------------------------------------------------------------

class ProductShadowPanel extends StatelessWidget {
  const ProductShadowPanel({super.key, required this.session});
  final ProductSession session;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    ProductEdit withShadow(ProductEdit e, ProductShadow s) =>
        e.copyWith(shadow: s);
    const offset = SliderSpec(
      min: -20,
      max: 20,
      step: 0.5,
      decimals: 1,
      unit: '%',
    );
    return _PanelBody(
      children: [
        _EditSlider(
          session: session,
          label: copy.productShadowOpacity,
          spec: const SliderSpec(min: 0, max: 100, unit: '%', signed: false),
          read: (e) => e.shadow.opacity * 100,
          write: (e, v) => withShadow(e, e.shadow.copyWith(opacity: v / 100)),
          operation: ProductOperation.shadow,
        ),
        _EditSlider(
          session: session,
          label: copy.productShadowSoftness,
          spec: const SliderSpec(min: 0, max: 100, unit: '%', signed: false),
          read: (e) => e.shadow.softness / 0.05 * 100,
          write: (e, v) =>
              withShadow(e, e.shadow.copyWith(softness: v / 100 * 0.05)),
          operation: ProductOperation.shadow,
        ),
        _EditSlider(
          session: session,
          label: copy.productShadowOffsetX,
          spec: offset,
          read: (e) => e.shadow.offsetX * 100,
          write: (e, v) => withShadow(e, e.shadow.copyWith(offsetX: v / 100)),
          operation: ProductOperation.shadow,
        ),
        _EditSlider(
          session: session,
          label: copy.productShadowOffsetY,
          spec: offset,
          read: (e) => e.shadow.offsetY * 100,
          write: (e, v) => withShadow(e, e.shadow.copyWith(offsetY: v / 100)),
          operation: ProductOperation.shadow,
        ),
        _Actions(
          children: [
            _Action(
              label: copy.productReset,
              icon: Icons.restart_alt,
              onPressed: session.edit.shadow == const ProductShadow()
                  ? null
                  : () => session.commit(
                      withShadow(session.committed.edit, const ProductShadow()),
                      ProductOperation.shadow,
                    ),
            ),
          ],
        ),
        _Note(copy.productShadowNote, icon: Icons.info_outline),
      ],
    );
  }
}

// Adjust ------------------------------------------------------------------------

const productAdjustments = [
  Adjustment.exposure,
  Adjustment.contrast,
  Adjustment.highlights,
  Adjustment.shadows,
  Adjustment.temperature,
  Adjustment.saturation,
  Adjustment.vibrance,
];

class ProductAdjustPanel extends StatelessWidget {
  const ProductAdjustPanel({super.key, required this.session});
  final ProductSession session;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final neutral = session.edit.adjustments.isNeutral;
    return _PanelBody(
      children: [
        _Note(copy.productAdjustNote, icon: Icons.info_outline),
        for (final adjustment in productAdjustments)
          _EditSlider(
            session: session,
            label: adjustmentName(adjustment, copy),
            spec: SliderSpec.of(adjustment),
            read: (e) => e.adjustments[adjustment],
            write: (e, v) =>
                e.copyWith(adjustments: e.adjustments.withValue(adjustment, v)),
            operation: ProductOperation.adjust,
          ),
        _Actions(
          children: [
            _Action(
              label: copy.productReset,
              icon: Icons.restart_alt,
              onPressed: neutral
                  ? null
                  : () => session.commit(
                      session.committed.edit.copyWith(
                        adjustments: Adjustments.neutral,
                      ),
                      ProductOperation.adjust,
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

// Templates ------------------------------------------------------------------------

class ProductTemplatesPanel extends StatelessWidget {
  const ProductTemplatesPanel({
    super.key,
    required this.session,
    required this.previews,
  });

  final ProductSession session;

  /// Rendered previews of each template with this product, by template ID.
  final Map<String, ui.Image> previews;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final applied = session.edit.template;
    return _PanelBody(
      children: [
        _Note(copy.productTemplatesNote, icon: Icons.photo_library_outlined),
        if (applied != null) ...[
          const SizedBox(height: LumoraSpacing.xxs),
          Text(
            session.edit.isTemplateModified
                ? copy.productTemplateAppliedModified(
                    productTemplateName(applied.id, copy),
                  )
                : copy.productTemplateApplied(
                    productTemplateName(applied.id, copy),
                  ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          _Actions(
            children: [
              _Action(
                label: copy.productResetToTemplate,
                icon: Icons.restart_alt,
                onPressed: session.edit.isTemplateModified
                    ? session.resetToTemplate
                    : null,
              ),
            ],
          ),
        ],
        const SizedBox(height: LumoraSpacing.xs),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = math.max(2, (constraints.maxWidth / 150).floor());
            final width =
                (constraints.maxWidth - (columns - 1) * LumoraSpacing.xs) /
                columns;
            return Wrap(
              spacing: LumoraSpacing.xs,
              runSpacing: LumoraSpacing.sm,
              children: [
                for (final template in productTemplates)
                  SizedBox(
                    width: width,
                    child: _TemplateTile(
                      template: template,
                      image: previews[template.id],
                      selected: applied?.id == template.id,
                      onTap: () => session.applyTemplate(template),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({
    required this.template,
    required this.image,
    required this.selected,
    required this.onTap,
  });

  final ProductTemplate template;
  final ui.Image? image;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final name = productTemplateName(template.id, copy);
    final size = '${template.canvasWidth}×${template.canvasHeight}';
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $size',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: LumoraEditorColors.canvas(theme.brightness),
                  borderRadius: BorderRadius.circular(LumoraRadius.small),
                  border: Border.all(
                    color: selected ? tokens.action : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(LumoraSpacing.xs),
                  child: image == null
                      ? const Center(
                          child: SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : RawImage(image: image, fit: BoxFit.contain),
                ),
              ),
            ),
            const SizedBox(height: LumoraSpacing.xxs),
            Text(name, style: theme.textTheme.labelLarge, maxLines: 2),
            Text(
              size,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tokens.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The panel for [tool].
Widget productToolPanel({
  required ProductTool tool,
  required ProductSession session,
  required MaskInitialization initialization,
  required Map<String, ui.Image> templatePreviews,
  required VoidCallback? onChooseBackground,
  required bool choosingBackground,
  required bool missingBackground,
}) => switch (tool) {
  ProductTool.mask => ProductMaskPanel(
    session: session,
    initialization: initialization,
  ),
  ProductTool.background => ProductBackgroundPanel(
    session: session,
    onChooseImage: onChooseBackground,
    choosingImage: choosingBackground,
    missingImage: missingBackground,
  ),
  ProductTool.transform => ProductTransformPanel(session: session),
  ProductTool.shadow => ProductShadowPanel(session: session),
  ProductTool.adjust => ProductAdjustPanel(session: session),
  ProductTool.templates => ProductTemplatesPanel(
    session: session,
    previews: templatePreviews,
  ),
};
