import 'dart:ui' show Size;

import '../export/export_pipeline.dart' show SocialPreset;
import '../text_cleaning.dart';
import 'design_asset.dart';

enum DesignFormat {
  post,
  portrait,
  story,
  thumbnail;

  Size get size {
    final preset = switch (this) {
      post => SocialPreset.square,
      portrait => SocialPreset.portrait,
      story => SocialPreset.story,
      thumbnail => null,
    };
    return preset == null
        ? const Size(1280, 720)
        : Size(preset.width.toDouble(), preset.height.toDouble());
  }
}

enum LayerKind { photo, text, shape, asset }

bool validColor(int value) => value >= 0xff000000 && value <= 0xffffffff;

/// Center and extents relative to the page. Rotation is in radians.
class DesignLayer {
  DesignLayer({
    required this.kind,
    this.x = .5,
    this.y = .5,
    this.width = 1,
    this.height = 1,
    this.angle = 0,
    this.color = 0xff000000,
    this.text = '',
    this.bold = true,
    this.asset,
  }) {
    if (![x, y].every((n) => n >= 0 && n <= 1) ||
        ![width, height].every((n) => n >= .02 && n <= 3) ||
        !angle.isFinite ||
        angle.abs() > 3.142 ||
        !validColor(color) ||
        text.length > 160 ||
        stripUnsafeCharacters(text) != text ||
        (kind == LayerKind.text && text.trim().isEmpty) ||
        (kind == LayerKind.asset) != (asset != null)) {
      throw const FormatException('Invalid layer');
    }
  }
  final LayerKind kind;
  final double x, y, width, height, angle;
  final int color;
  final String text;
  final bool bold;
  final String? asset;
  DesignLayer copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    double? angle,
    int? color,
    String? text,
    bool? bold,
  }) => DesignLayer(
    kind: kind,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    angle: angle ?? this.angle,
    color: color ?? this.color,
    text: text ?? this.text,
    bold: bold ?? this.bold,
    asset: asset,
  );
  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'x': x,
    'y': y,
    'w': width,
    'h': height,
    'angle': angle,
    'color': color,
    'text': text,
    'bold': bold,
    if (asset != null) 'asset': asset,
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
      for (final type in LayerKind.values) {
        if (type.name == kind &&
            (json['asset'] == null || json['asset'] is String)) {
          if (json['asset'] case String encoded) DesignAsset.bytes(encoded);
          return DesignLayer(
            kind: type,
            x: x.toDouble(),
            y: y.toDouble(),
            width: w.toDouble(),
            height: h.toDouble(),
            angle: angle.toDouble(),
            color: color,
            text: text,
            bold: bold,
            asset: json['asset'] as String?,
          );
        }
      }
    }
    throw const FormatException('Invalid design layer');
  }
}

class DesignDocument {
  static const limit = 32;
  DesignDocument({
    required this.format,
    required this.background,
    required List<DesignLayer> layers,
  }) : layers = List.unmodifiable(layers) {
    if (layers.length > limit ||
        layers.where((l) => l.asset != null).length > 6 ||
        !validColor(background)) {
      throw const FormatException('Invalid page');
    }
  }
  factory DesignDocument.post() => DesignDocument(
    format: DesignFormat.post,
    background: 0xffffffff,
    layers: [DesignLayer(kind: LayerKind.photo)],
  );
  final DesignFormat format;
  final int background;
  final List<DesignLayer> layers;
  DesignDocument copyWith({
    DesignFormat? format,
    int? background,
    List<DesignLayer>? layers,
  }) => DesignDocument(
    format: format ?? this.format,
    background: background ?? this.background,
    layers: layers ?? this.layers,
  );
  DesignDocument add(DesignLayer layer) => copyWith(layers: [...layers, layer]);
  DesignDocument replace(int index, DesignLayer layer) =>
      copyWith(layers: [...layers]..[index] = layer);
  Map<String, Object> toJson() => {
    'format': format.name,
    'background': background,
    'layers': layers.map((l) => l.toJson()).toList(),
  };
  factory DesignDocument.fromJson(Object? json) {
    if (json case {
      'format': String format,
      'background': int bg,
      'layers': List layers,
    }) {
      for (final size in DesignFormat.values) {
        if (size.name == format && layers.length <= limit) {
          return DesignDocument(
            format: size,
            background: bg,
            layers: layers.map(DesignLayer.fromJson).toList(),
          );
        }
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
