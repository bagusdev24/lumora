import 'dart:ui' show Rect, Size;

import '../export/export_pipeline.dart' show SocialPreset;
import '../text_cleaning.dart';
import 'design_asset.dart';

const minCanvasEdge = 256;
const maxCanvasEdge = 4096;
const maxCanvasPixels = 12 * 1024 * 1024;

enum DesignFormat {
  post,
  portrait,
  story,
  thumbnail,
  landscape,
  marketplace,
  poster,
  custom;

  /// Current defaults, not a promise about any platform's requirements.
  /// [custom] has no fixed size; read [DesignDocument.size] instead.
  Size get size => switch (this) {
    post => _preset(SocialPreset.square),
    portrait => _preset(SocialPreset.portrait),
    story => _preset(SocialPreset.story),
    thumbnail => const Size(1280, 720),
    landscape => const Size(1920, 1080),
    marketplace => const Size(2000, 2000),
    poster => const Size(1414, 2000),
    custom => const Size(1080, 1080),
  };

  static Size _preset(SocialPreset p) =>
      Size(p.width.toDouble(), p.height.toDouble());

  /// Readable by the first Social Studio release.
  bool get legacy => index <= thumbnail.index;
}

enum LayerKind { photo, text, shape, asset }

enum ShapeKind {
  rectangle,
  rounded,
  ellipse,
  triangle,
  line,
  arrow,
  badge,
  divider,
}

enum LayerFit { cover, contain, fill }

enum TextAlignment { left, center, right }

enum TextAnchor { top, middle, bottom }

/// What a Brand Kit may recolor. [custom] marks a color the person picked, so
/// applying a brand leaves it alone.
enum DesignRole {
  background,
  text,
  primary,
  secondary,
  accent,
  neutral,
  custom,
}

bool validColor(int value) => value >= 0xff000000 && value <= 0xffffffff;

bool _within(num v, num min, num max) => v.isFinite && v >= min && v <= max;

T? _named<T extends Enum>(List<T> values, Object? name) {
  if (name == null) return null;
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw const FormatException('Unknown design value');
}

/// Typography in page pixels. A text layer without one keeps the original
/// behavior of scaling a single line to fit its box.
class TextSpec {
  const TextSpec({
    this.size = 72,
    this.italic = false,
    this.underline = false,
    this.align = TextAlignment.center,
    this.anchor = TextAnchor.middle,
    this.spacing = 0,
    this.lineHeight = 1.2,
    this.shadow = false,
    this.outline = 0,
    this.outlineColor = 0xff000000,
  });
  final double size, spacing, lineHeight, outline;
  final bool italic, underline, shadow;
  final TextAlignment align;
  final TextAnchor anchor;
  final int outlineColor;

  bool get valid =>
      _within(size, 8, 600) &&
      _within(spacing, -10, 80) &&
      _within(lineHeight, .8, 3) &&
      _within(outline, 0, 30) &&
      validColor(outlineColor);

  TextSpec copyWith({
    double? size,
    bool? italic,
    bool? underline,
    TextAlignment? align,
    TextAnchor? anchor,
    double? spacing,
    double? lineHeight,
    bool? shadow,
    double? outline,
    int? outlineColor,
  }) => TextSpec(
    size: size ?? this.size,
    italic: italic ?? this.italic,
    underline: underline ?? this.underline,
    align: align ?? this.align,
    anchor: anchor ?? this.anchor,
    spacing: spacing ?? this.spacing,
    lineHeight: lineHeight ?? this.lineHeight,
    shadow: shadow ?? this.shadow,
    outline: outline ?? this.outline,
    outlineColor: outlineColor ?? this.outlineColor,
  );

  Map<String, Object> toJson() => {
    'size': size,
    'italic': italic,
    'underline': underline,
    'align': align.name,
    'anchor': anchor.name,
    'spacing': spacing,
    'lineHeight': lineHeight,
    'shadow': shadow,
    'outline': outline,
    'outlineColor': outlineColor,
  };

  factory TextSpec.fromJson(Object? json) {
    if (json case {
      'size': num size,
      'italic': bool italic,
      'underline': bool underline,
      'align': String align,
      'anchor': String anchor,
      'spacing': num spacing,
      'lineHeight': num lineHeight,
      'shadow': bool shadow,
      'outline': num outline,
      'outlineColor': int outlineColor,
    }) {
      return TextSpec(
        size: size.toDouble(),
        italic: italic,
        underline: underline,
        align: _named(TextAlignment.values, align)!,
        anchor: _named(TextAnchor.values, anchor)!,
        spacing: spacing.toDouble(),
        lineHeight: lineHeight.toDouble(),
        shadow: shadow,
        outline: outline.toDouble(),
        outlineColor: outlineColor,
      );
    }
    throw const FormatException('Invalid text style');
  }

  List<Object> get _key => [
    size,
    italic,
    underline,
    align,
    anchor,
    spacing,
    lineHeight,
    shadow,
    outline,
    outlineColor,
  ];

  @override
  bool operator ==(Object other) =>
      other is TextSpec &&
      Iterable<int>.generate(_key.length)
          .every((i) => other._key[i] == _key[i]);

  @override
  int get hashCode => Object.hashAll(_key);
}

const _keep = Object();

/// Center and extents relative to the page. Rotation is in radians.
class DesignLayer {
  DesignLayer({
    required this.kind,
    this.id = '',
    this.name = '',
    this.x = .5,
    this.y = .5,
    this.width = 1,
    this.height = 1,
    this.angle = 0,
    this.color = 0xff000000,
    this.text = '',
    this.bold = true,
    this.asset,
    this.opacity = 1,
    this.visible = true,
    this.locked = false,
    this.flipX = false,
    this.flipY = false,
    this.group,
    this.role,
    this.shape = ShapeKind.rectangle,
    this.filled = true,
    this.stroke = 0xff000000,
    this.strokeWidth = 0,
    this.corner = 0,
    this.fit,
    this.crop,
    this.style,
  }) {
    final clean = stripUnsafeCharacters;
    if (![x, y].every((n) => n >= 0 && n <= 1) ||
        ![width, height].every((n) => n >= .002 && n <= 3) ||
        !angle.isFinite ||
        angle.abs() > 3.142 ||
        !validColor(color) ||
        !validColor(stroke) ||
        text.length > maxText ||
        stripUnsafeText(text) != text ||
        name.length > 40 ||
        clean(name) != name ||
        id.length > 24 ||
        (group?.length ?? 0) > 24 ||
        !_within(opacity, 0, 1) ||
        !_within(strokeWidth, 0, 100) ||
        !_within(corner, 0, .5) ||
        (style != null && !style!.valid) ||
        (crop != null &&
            !(crop!.left >= 0 &&
                crop!.top >= 0 &&
                crop!.right <= 1 &&
                crop!.bottom <= 1 &&
                crop!.width >= .05 &&
                crop!.height >= .05)) ||
        (kind == LayerKind.text && text.trim().isEmpty) ||
        (kind == LayerKind.asset) != (asset != null)) {
      throw const FormatException('Invalid layer');
    }
  }

  static const maxText = 500;

  final LayerKind kind;
  final String id, name;
  final double x, y, width, height, angle;
  final int color;
  final String text;
  final bool bold;
  final String? asset;
  final double opacity;
  final bool visible, locked, flipX, flipY;
  final String? group;
  final DesignRole? role;
  final ShapeKind shape;
  final bool filled;
  final int stroke;

  /// Page pixels.
  final double strokeWidth;

  /// Fraction of the shorter side.
  final double corner;
  final LayerFit? fit;

  /// Fraction of the source image.
  final Rect? crop;
  final TextSpec? style;

  bool get isImage => kind == LayerKind.photo || kind == LayerKind.asset;

  DesignLayer copyWith({
    LayerKind? kind,
    String? id,
    String? name,
    double? x,
    double? y,
    double? width,
    double? height,
    double? angle,
    int? color,
    String? text,
    bool? bold,
    Object? asset = _keep,
    double? opacity,
    bool? visible,
    bool? locked,
    bool? flipX,
    bool? flipY,
    Object? group = _keep,
    Object? role = _keep,
    ShapeKind? shape,
    bool? filled,
    int? stroke,
    double? strokeWidth,
    double? corner,
    Object? fit = _keep,
    Object? crop = _keep,
    Object? style = _keep,
  }) => DesignLayer(
    kind: kind ?? this.kind,
    id: id ?? this.id,
    name: name ?? this.name,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    angle: angle ?? this.angle,
    color: color ?? this.color,
    text: text ?? this.text,
    bold: bold ?? this.bold,
    asset: identical(asset, _keep) ? this.asset : asset as String?,
    opacity: opacity ?? this.opacity,
    visible: visible ?? this.visible,
    locked: locked ?? this.locked,
    flipX: flipX ?? this.flipX,
    flipY: flipY ?? this.flipY,
    group: identical(group, _keep) ? this.group : group as String?,
    role: identical(role, _keep) ? this.role : role as DesignRole?,
    shape: shape ?? this.shape,
    filled: filled ?? this.filled,
    stroke: stroke ?? this.stroke,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    corner: corner ?? this.corner,
    fit: identical(fit, _keep) ? this.fit : fit as LayerFit?,
    crop: identical(crop, _keep) ? this.crop : crop as Rect?,
    style: identical(style, _keep) ? this.style : style as TextSpec?,
  );

  /// Keys beyond the first schema. Empty means an older reader loses nothing.
  Map<String, Object> get _extras => {
    if (name.isNotEmpty) 'name': name,
    if (opacity != 1) 'opacity': opacity,
    if (!visible) 'visible': false,
    if (locked) 'locked': true,
    if (flipX) 'flipX': true,
    if (flipY) 'flipY': true,
    'group': ?group,
    if (role != null) 'role': role!.name,
    if (shape != ShapeKind.rectangle) 'shape': shape.name,
    if (!filled) 'filled': false,
    if (stroke != 0xff000000) 'stroke': stroke,
    if (strokeWidth != 0) 'strokeWidth': strokeWidth,
    if (corner != 0) 'corner': corner,
    if (fit != null) 'fit': fit!.name,
    if (crop != null)
      'crop': [crop!.left, crop!.top, crop!.right, crop!.bottom],
    if (style != null) 'style': style!.toJson(),
  };

  bool get extended =>
      _extras.isNotEmpty ||
      text.length > 160 ||
      text.contains('\n') ||
      width < .02 ||
      height < .02 ||
      (asset != null &&
          !isAssetRef(asset!) &&
          !DesignAsset.readableByFirstRelease(asset!));

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (id.isNotEmpty) 'id': id,
    'x': x,
    'y': y,
    'w': width,
    'h': height,
    'angle': angle,
    'color': color,
    'text': text,
    'bold': bold,
    'asset': ?asset,
    ..._extras,
  };

  factory DesignLayer.fromJson(Object? json) {
    if (json case {
      'kind': String kind,
      'x': num x,
      'y': num y,
      'w': num w,
      'h': num h,
      'angle': num angle,
      'color': int color,
      'text': String text,
      'bold': bool bold,
    }) {
      T read<T>(String key, T fallback) {
        final value = json[key];
        if (value == null) return fallback;
        if (value is T) return value as T;
        throw const FormatException('Invalid layer value');
      }

      final asset = read<String?>('asset', null);
      if (asset != null && !isAssetRef(asset) && _checkImages) {
        DesignAsset.bytes(asset);
      }
      Rect? crop;
      if (read<List?>('crop', null) case final values?) {
        if (values.length != 4 || values.any((v) => v is! num)) {
          throw const FormatException('Invalid crop');
        }
        final c = [for (final v in values) (v as num).toDouble()];
        crop = Rect.fromLTRB(c[0], c[1], c[2], c[3]);
      }
      return DesignLayer(
        kind: _named(LayerKind.values, kind)!,
        id: read('id', ''),
        name: read('name', ''),
        x: x.toDouble(),
        y: y.toDouble(),
        width: w.toDouble(),
        height: h.toDouble(),
        angle: angle.toDouble(),
        color: color,
        text: text,
        bold: bold,
        asset: asset,
        opacity: read<num>('opacity', 1).toDouble(),
        visible: read('visible', true),
        locked: read('locked', false),
        flipX: read('flipX', false),
        flipY: read('flipY', false),
        group: read<String?>('group', null),
        role: _named(DesignRole.values, json['role']),
        shape: _named(ShapeKind.values, json['shape']) ?? ShapeKind.rectangle,
        filled: read('filled', true),
        stroke: read('stroke', 0xff000000),
        strokeWidth: read<num>('strokeWidth', 0).toDouble(),
        corner: read<num>('corner', 0).toDouble(),
        fit: _named(LayerFit.values, json['fit']),
        crop: crop,
        style: json['style'] == null ? null : TextSpec.fromJson(json['style']),
      );
    }
    throw const FormatException('Invalid design layer');
  }
}

/// Unique, non-empty ids without rewriting the ones a layer already has.
List<DesignLayer> _identified(List<DesignLayer> layers) {
  final used = <String>{for (final l in layers) l.id};
  final seen = <String>{};
  var next = 0;
  return List.unmodifiable([
    for (final layer in layers)
      if (layer.id.isNotEmpty && seen.add(layer.id))
        layer
      else
        layer.copyWith(
          id: () {
            while (used.contains('l${++next}')) {}
            used.add('l$next');
            seen.add('l$next');
            return 'l$next';
          }(),
        ),
  ]);
}

/// Off while the project library reads pages only for their outline: embedded
/// images are then checked when the project opens.
bool _checkImages = true;

/// Parses [json] without decoding embedded images.
DesignDocument readOutline(Object? json) {
  _checkImages = false;
  try {
    return DesignDocument.fromJson(json);
  } finally {
    _checkImages = true;
  }
}

class DesignDocument {
  static const limit = 100;
  static const assetLimit = 12;

  /// Encoded characters of every embedded image together. Files are limited
  /// one by one instead.
  static const assetBudget = 12 * 1024 * 1024;

  DesignDocument({
    required this.format,
    required this.background,
    required List<DesignLayer> layers,
    this.customSize,
    this.transparent = false,
    this.gradient,
    this.gradientAngle = 90,
    this.image,
    this.imageScale = 1,
    this.imageX = 0,
    this.imageY = 0,
    this.template,
  }) : layers = _identified(layers) {
    final s = size;
    int embedded(String? key) =>
        key == null || isAssetRef(key) ? 0 : key.length;
    var assets = 0, encoded = embedded(image);
    for (final l in layers) {
      if (l.asset != null) {
        assets++;
        encoded += embedded(l.asset);
      }
    }
    if (layers.length > limit ||
        assets > assetLimit ||
        encoded > assetBudget ||
        !validColor(background) ||
        (gradient != null && !validColor(gradient!)) ||
        !_within(gradientAngle, -360, 360) ||
        !_within(imageScale, 1, 4) ||
        !_within(imageX, -1, 1) ||
        !_within(imageY, -1, 1) ||
        (template?.length ?? 0) > 60 ||
        (format == DesignFormat.custom) != (customSize != null) ||
        !validCanvas(s.width, s.height)) {
      throw const FormatException('Invalid page');
    }
  }

  static bool validCanvas(num width, num height) =>
      _within(width, minCanvasEdge, maxCanvasEdge) &&
      _within(height, minCanvasEdge, maxCanvasEdge) &&
      width == width.roundToDouble() &&
      height == height.roundToDouble() &&
      width * height <= maxCanvasPixels;

  factory DesignDocument.post() => DesignDocument(
    format: DesignFormat.post,
    background: 0xffffffff,
    layers: [DesignLayer(kind: LayerKind.photo)],
  );

  factory DesignDocument.sized(int width, int height) => DesignDocument(
    format: DesignFormat.custom,
    customSize: Size(width.toDouble(), height.toDouble()),
    background: 0xffffffff,
    layers: const [],
  );

  final DesignFormat format;
  final Size? customSize;
  final int background;
  final bool transparent;
  final int? gradient;

  /// Degrees; 0 runs left to right, 90 top to bottom.
  final double gradientAngle;
  final String? image;
  final double imageScale, imageX, imageY;
  final String? template;
  final List<DesignLayer> layers;

  Size get size => customSize ?? format.size;

  /// Every embedded image the page needs decoded before it can paint.
  Iterable<String> get assets => [?image, for (final l in layers) ?l.asset];

  DesignDocument copyWith({
    DesignFormat? format,
    Size? customSize,
    int? background,
    List<DesignLayer>? layers,
    bool? transparent,
    Object? gradient = _keep,
    double? gradientAngle,
    Object? image = _keep,
    double? imageScale,
    double? imageX,
    double? imageY,
    Object? template = _keep,
  }) {
    final next = format ?? this.format;
    return DesignDocument(
      format: next,
      customSize: next == DesignFormat.custom
          ? customSize ?? this.customSize
          : null,
      background: background ?? this.background,
      layers: layers ?? this.layers,
      transparent: transparent ?? this.transparent,
      gradient: identical(gradient, _keep) ? this.gradient : gradient as int?,
      gradientAngle: gradientAngle ?? this.gradientAngle,
      image: identical(image, _keep) ? this.image : image as String?,
      imageScale: imageScale ?? this.imageScale,
      imageX: imageX ?? this.imageX,
      imageY: imageY ?? this.imageY,
      template: identical(template, _keep)
          ? this.template
          : template as String?,
    );
  }

  DesignDocument add(DesignLayer layer) => copyWith(layers: [...layers, layer]);
  DesignDocument replace(int index, DesignLayer layer) =>
      copyWith(layers: [...layers]..[index] = layer);

  Map<String, Object> get _extras => {
    if (customSize != null) ...{
      'width': customSize!.width.toInt(),
      'height': customSize!.height.toInt(),
    },
    if (transparent) 'transparent': true,
    'gradient': ?gradient,
    if (gradient != null) 'gradientAngle': gradientAngle,
    'image': ?image,
    if (image != null) ...{
      'imageScale': imageScale,
      'imageX': imageX,
      'imageY': imageY,
    },
    'template': ?template,
  };

  /// True when any image is a file (schema 5). Older builds cannot read it.
  bool get usesFiles => assets.any(isAssetRef);

  /// True when an older Social Studio would drop or reject part of this page.
  bool get extended =>
      !format.legacy ||
      _extras.isNotEmpty ||
      layers.length > 32 ||
      layers.where((l) => l.asset != null).length > 6 ||
      layers.any((l) => l.extended);

  Map<String, Object> toJson() => {
    'format': format.name,
    'background': background,
    'layers': layers.map((l) => l.toJson()).toList(),
    ..._extras,
  };

  factory DesignDocument.fromJson(Object? json) {
    if (json case {
      'format': String format,
      'background': int bg,
      'layers': List layers,
    }) {
      if (layers.length <= limit) {
        T read<T>(String key, T fallback) {
          final value = json[key];
          if (value == null) return fallback;
          if (value is T) return value as T;
          throw const FormatException('Invalid page value');
        }

        final image = read<String?>('image', null);
        if (image != null && !isAssetRef(image) && _checkImages) {
          DesignAsset.bytes(image);
        }
        final width = read<num?>('width', null),
            height = read<num?>('height', null);
        return DesignDocument(
          format: _named(DesignFormat.values, format)!,
          customSize: width == null || height == null
              ? null
              : Size(width.toDouble(), height.toDouble()),
          background: bg,
          layers: layers.map(DesignLayer.fromJson).toList(),
          transparent: read('transparent', false),
          gradient: read<int?>('gradient', null),
          gradientAngle: read<num>('gradientAngle', 90).toDouble(),
          image: image,
          imageScale: read<num>('imageScale', 1).toDouble(),
          imageX: read<num>('imageX', 0).toDouble(),
          imageY: read<num>('imageY', 0).toDouble(),
          template: read<String?>('template', null),
        );
      }
    }
    throw const FormatException('Invalid design');
  }
}

class DesignHistory {
  DesignHistory(DesignDocument initial) : _states = [initial];
  final List<DesignDocument> _states;
  int _index = 0;
  DesignDocument get current => _states[_index];
  bool get canUndo => _index > 0;
  bool get canRedo => _index + 1 < _states.length;
  void undo() {
    if (canUndo) _index--;
  }

  void redo() {
    if (canRedo) _index++;
  }

  void commit(DesignDocument next) {
    if (identical(current, next)) return;
    _states.removeRange(_index + 1, _states.length);
    _states.add(next);
    if (_states.length > 61) _states.removeAt(0);
    _index = _states.length - 1;
  }
}
