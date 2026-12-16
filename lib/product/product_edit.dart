/// The committed, serializable state of a Product Studio composition.
///
/// Every value is compact and immutable, so history entries never hold
/// bitmaps. Positions, sizes, and shadow distances are normalized to the
/// canvas, so one edit renders the same at preview and export resolutions.
/// Parsing treats manifests as untrusted input.
library;

import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../processing/adjustments.dart';
import '../processing/pixel_renderer.dart';
import 'product_composition.dart';
import 'product_templates.dart';

const productEditVersion = 1;
const minProductCanvasEdge = 64;
const maxProductCanvasEdge = 4096;

final _backgroundFile = RegExp(r'^background-[0-9a-f]{32}\.media$');

bool isBackgroundFileName(String name) => _backgroundFile.hasMatch(name);

/// A background as stored in a project. Imported images are referenced by a
/// project-owned file name and decoded only when rendering.
@immutable
class ProductBackgroundSpec {
  const ProductBackgroundSpec.transparent()
    : kind = ProductBackgroundKind.transparent,
      argb = 0,
      endArgb = 0,
      axis = GradientAxis.vertical,
      imageFile = null,
      imageTransform = const ProductTransform();

  const ProductBackgroundSpec.solid(this.argb)
    : kind = ProductBackgroundKind.solid,
      endArgb = argb,
      axis = GradientAxis.vertical,
      imageFile = null,
      imageTransform = const ProductTransform();

  const ProductBackgroundSpec.gradient(
    this.argb,
    this.endArgb, {
    this.axis = GradientAxis.vertical,
  }) : kind = ProductBackgroundKind.linearGradient,
       imageFile = null,
       imageTransform = const ProductTransform();

  const ProductBackgroundSpec.image(
    String this.imageFile, {
    this.imageTransform = const ProductTransform(),
  }) : kind = ProductBackgroundKind.image,
       argb = 0,
       endArgb = 0,
       axis = GradientAxis.vertical;

  /// Template backgrounds never reference images.
  factory ProductBackgroundSpec.of(ProductBackground background) =>
      switch (background.kind) {
        ProductBackgroundKind.solid => ProductBackgroundSpec.solid(
          background.argb,
        ),
        ProductBackgroundKind.linearGradient => ProductBackgroundSpec.gradient(
          background.argb,
          background.endArgb,
          axis: background.axis,
        ),
        _ => const ProductBackgroundSpec.transparent(),
      };

  final ProductBackgroundKind kind;
  final int argb;
  final int endArgb;
  final GradientAxis axis;
  final String? imageFile;
  final ProductTransform imageTransform;

  bool get isOpaque => switch (kind) {
    ProductBackgroundKind.transparent => false,
    ProductBackgroundKind.image => false,
    _ => (argb >>> 24) == 255 && (endArgb >>> 24) == 255,
  };

  ProductBackgroundSpec withImageTransform(ProductTransform transform) =>
      ProductBackgroundSpec.image(imageFile!, imageTransform: transform);

  /// The composition input. [image] is the decoded [imageFile], if any.
  ProductBackground toComposition(RgbaBuffer? image) => switch (kind) {
    ProductBackgroundKind.transparent => const ProductBackground.transparent(),
    ProductBackgroundKind.solid => ProductBackground.solid(argb),
    ProductBackgroundKind.linearGradient => ProductBackground.linearGradient(
      argb,
      endArgb,
      axis: axis,
    ),
    ProductBackgroundKind.image =>
      image == null
          ? const ProductBackground.transparent()
          : ProductBackground.image(image, imageTransform: imageTransform),
  };

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (kind == ProductBackgroundKind.solid ||
        kind == ProductBackgroundKind.linearGradient)
      'argb': argb,
    if (kind == ProductBackgroundKind.linearGradient) ...{
      'endArgb': endArgb,
      'axis': axis.name,
    },
    if (kind == ProductBackgroundKind.image) ...{
      'imageFile': imageFile,
      'imageTransform': transformToJson(imageTransform),
    },
  };

  static ProductBackgroundSpec fromJson(Object? data) {
    final map = _map(data);
    final kind = _enum(ProductBackgroundKind.values, map['kind']);
    return switch (kind) {
      ProductBackgroundKind.transparent =>
        const ProductBackgroundSpec.transparent(),
      ProductBackgroundKind.solid => ProductBackgroundSpec.solid(
        _color(map['argb']),
      ),
      ProductBackgroundKind.linearGradient => ProductBackgroundSpec.gradient(
        _color(map['argb']),
        _color(map['endArgb']),
        axis: _enum(GradientAxis.values, map['axis']),
      ),
      ProductBackgroundKind.image => () {
        final file = map['imageFile'];
        if (file is! String || !isBackgroundFileName(file)) {
          throw const FormatException('Invalid background file');
        }
        return ProductBackgroundSpec.image(
          file,
          imageTransform: transformFromJson(map['imageTransform']),
        );
      }(),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is ProductBackgroundSpec &&
      other.kind == kind &&
      other.argb == argb &&
      other.endArgb == endArgb &&
      other.axis == axis &&
      other.imageFile == imageFile &&
      other.imageTransform == imageTransform;

  @override
  int get hashCode =>
      Object.hash(kind, argb, endArgb, axis, imageFile, imageTransform);
}

/// The values a template had when it was applied. Later changes to the
/// template catalog never change a saved project.
@immutable
class ProductTemplateSnapshot {
  const ProductTemplateSnapshot({
    required this.id,
    required this.schemaVersion,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.background,
    required this.transform,
    required this.shadow,
  });

  factory ProductTemplateSnapshot.of(ProductTemplate template) =>
      ProductTemplateSnapshot(
        id: template.id,
        schemaVersion: template.schemaVersion,
        canvasWidth: template.canvasWidth,
        canvasHeight: template.canvasHeight,
        background: ProductBackgroundSpec.of(template.background),
        transform: template.transform,
        shadow: template.shadow,
      );

  final String id;
  final int schemaVersion;
  final int canvasWidth;
  final int canvasHeight;
  final ProductBackgroundSpec background;
  final ProductTransform transform;
  final ProductShadow shadow;

  Map<String, Object?> toJson() => {
    'id': id,
    'schemaVersion': schemaVersion,
    'canvasWidth': canvasWidth,
    'canvasHeight': canvasHeight,
    'background': background.toJson(),
    'transform': transformToJson(transform),
    'shadow': shadowToJson(shadow),
  };

  static ProductTemplateSnapshot fromJson(Object? data) {
    final map = _map(data);
    final id = map['id'];
    if (id is! String || !RegExp(r'^product\.[a-z0-9_]{1,40}$').hasMatch(id)) {
      throw const FormatException('Invalid template ID');
    }
    final background = ProductBackgroundSpec.fromJson(map['background']);
    if (background.kind == ProductBackgroundKind.image) {
      throw const FormatException('Template backgrounds are not images');
    }
    return ProductTemplateSnapshot(
      id: id,
      schemaVersion: _int(
        map['schemaVersion'],
        1,
        productTemplateSchemaVersion,
      ),
      canvasWidth: _edge(map['canvasWidth']),
      canvasHeight: _edge(map['canvasHeight']),
      background: background,
      transform: transformFromJson(map['transform']),
      shadow: shadowFromJson(map['shadow']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProductTemplateSnapshot &&
      other.id == id &&
      other.schemaVersion == schemaVersion &&
      other.canvasWidth == canvasWidth &&
      other.canvasHeight == canvasHeight &&
      other.background == background &&
      other.transform == transform &&
      other.shadow == shadow;

  @override
  int get hashCode => Object.hash(
    id,
    schemaVersion,
    canvasWidth,
    canvasHeight,
    background,
    transform,
    shadow,
  );
}

@immutable
class ProductEdit {
  const ProductEdit({
    required this.canvasWidth,
    required this.canvasHeight,
    this.background = const ProductBackgroundSpec.transparent(),
    this.transform = const ProductTransform(scale: defaultScale),
    this.shadow = const ProductShadow(),
    this._adjustments,
    this.template,
  });

  static const defaultScale = 0.8;

  static const initial = ProductEdit(canvasWidth: 1080, canvasHeight: 1080);

  final int canvasWidth;
  final int canvasHeight;
  final ProductBackgroundSpec background;
  final ProductTransform transform;
  final ProductShadow shadow;
  final Adjustments? _adjustments;

  /// The template this composition started from, if any.
  final ProductTemplateSnapshot? template;

  /// Foreground light and color adjustments (Phase 05 engine).
  Adjustments get adjustments => _adjustments ?? Adjustments.neutral;

  /// The recipe applied to the product only. Vignette, grain, and other
  /// frame effects are excluded because they belong to a whole image.
  RenderRecipe get foregroundRecipe => RenderRecipe(
    manual: adjustments.only({AdjustmentGroup.light, AdjustmentGroup.color}),
  );

  ProductEdit copyWith({
    int? canvasWidth,
    int? canvasHeight,
    ProductBackgroundSpec? background,
    ProductTransform? transform,
    ProductShadow? shadow,
    Adjustments? adjustments,
    ProductTemplateSnapshot? template,
    bool clearTemplate = false,
  }) => ProductEdit(
    canvasWidth: canvasWidth ?? this.canvasWidth,
    canvasHeight: canvasHeight ?? this.canvasHeight,
    background: background ?? this.background,
    transform: transform ?? this.transform,
    shadow: shadow ?? this.shadow,
    adjustments: adjustments ?? _adjustments,
    template: clearTemplate ? null : template ?? this.template,
  );

  /// Applies every executable value of [template]. Foreground adjustments are
  /// kept because templates do not define them.
  ProductEdit applyTemplate(ProductTemplate template) {
    final snapshot = ProductTemplateSnapshot.of(template);
    return copyWith(
      canvasWidth: snapshot.canvasWidth,
      canvasHeight: snapshot.canvasHeight,
      background: snapshot.background,
      transform: snapshot.transform,
      shadow: snapshot.shadow,
      template: snapshot,
    );
  }

  /// True when values differ from the applied template snapshot.
  bool get isTemplateModified {
    final t = template;
    if (t == null) return false;
    return t.canvasWidth != canvasWidth ||
        t.canvasHeight != canvasHeight ||
        t.background != background ||
        t.transform != transform ||
        t.shadow != shadow;
  }

  Map<String, Object?> toJson() => {
    'version': productEditVersion,
    'canvasWidth': canvasWidth,
    'canvasHeight': canvasHeight,
    'background': background.toJson(),
    'transform': transformToJson(transform),
    'shadow': shadowToJson(shadow),
    'adjustments': adjustments.toJson(),
    'template': template?.toJson(),
  };

  static ProductEdit fromJson(Object? data) {
    final map = _map(data);
    if (map['version'] != productEditVersion) {
      throw const FormatException('Unsupported product edit version');
    }
    final template = map['template'];
    final adjustments = Adjustments.fromJson(map['adjustments'] ?? const {});
    return ProductEdit(
      canvasWidth: _edge(map['canvasWidth']),
      canvasHeight: _edge(map['canvasHeight']),
      background: ProductBackgroundSpec.fromJson(map['background']),
      transform: transformFromJson(map['transform']),
      shadow: shadowFromJson(map['shadow']),
      adjustments: adjustments.isNeutral ? null : adjustments,
      template: template == null
          ? null
          : ProductTemplateSnapshot.fromJson(template),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProductEdit &&
      other.canvasWidth == canvasWidth &&
      other.canvasHeight == canvasHeight &&
      other.background == background &&
      other.transform == transform &&
      other.shadow == shadow &&
      other.adjustments == adjustments &&
      other.template == template;

  @override
  int get hashCode => Object.hash(
    canvasWidth,
    canvasHeight,
    background,
    transform,
    shadow,
    adjustments,
    template,
  );
}

Map<String, Object?> transformToJson(ProductTransform t) => {
  'centerX': t.centerX,
  'centerY': t.centerY,
  'scale': t.scale,
  'rotation': t.rotationRadians,
};

ProductTransform transformFromJson(Object? data) {
  final map = _map(data);
  return ProductTransform(
    centerX: _double(map['centerX'], 0, 1),
    centerY: _double(map['centerY'], 0, 1),
    scale: _double(map['scale'], 0.05, 8),
    rotationRadians: _double(map['rotation'], -math.pi, math.pi),
  );
}

Map<String, Object?> shadowToJson(ProductShadow s) => {
  'opacity': s.opacity,
  'offsetX': s.offsetX,
  'offsetY': s.offsetY,
  'softness': s.softness,
  'argb': s.argb,
};

ProductShadow shadowFromJson(Object? data) {
  final map = _map(data);
  return ProductShadow(
    opacity: _double(map['opacity'], 0, 1),
    offsetX: _double(map['offsetX'], -1, 1),
    offsetY: _double(map['offsetY'], -1, 1),
    softness: _double(map['softness'], 0, 0.05),
    argb: _color(map['argb']),
  );
}

Map<String, Object?> _map(Object? value) {
  if (value is! Map) throw const FormatException('Expected an object');
  return value.cast<String, Object?>();
}

int _int(Object? value, int min, int max) {
  if (value is! int || value < min || value > max) {
    throw const FormatException('Invalid integer');
  }
  return value;
}

int _edge(Object? value) =>
    _int(value, minProductCanvasEdge, maxProductCanvasEdge);

int _color(Object? value) => _int(value, 0, 0xFFFFFFFF);

double _double(Object? value, double min, double max) {
  if (value is! num) throw const FormatException('Invalid number');
  final v = value.toDouble();
  if (!v.isFinite || v < min || v > max) {
    throw const FormatException('Number out of range');
  }
  return v;
}

T _enum<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw const FormatException('Unknown value');
}
