import 'dart:convert';
import 'dart:io';

import '../projects/project_model.dart' show isProjectId;
import '../projects/project_store.dart' show ProjectStore;
import '../text_cleaning.dart';
import 'design_asset.dart';
import 'design_document.dart';
import 'design_templates.dart' show logoSlot;

class BrandKit {
  BrandKit({
    String? id,
    required String name,
    required List<int> palette,
    this.bold = true,
    this.primary,
    this.secondary,
    List<String> assets = const [],
    String description = '',
    this.mark,
    Map<DesignRole, int> roles = const {},
  }) : description = stripUnsafeCharacters(description).trim(),
       roles = Map.unmodifiable(roles),
       id = id ?? ProjectStore.newId(),
       name = stripUnsafeCharacters(name).trim(),
       palette = List.unmodifiable(palette),
       assets = List.unmodifiable(assets) {
    if (!isProjectId(this.id) ||
        this.name.isEmpty ||
        this.name.length > 60 ||
        palette.length < 2 ||
        palette.length > 8 ||
        !palette.every(validColor) ||
        assets.length > 4 ||
        this.description.length > 200 ||
        !roles.values.every(validColor) ||
        roles.containsKey(DesignRole.custom)) {
      throw const FormatException('Invalid brand');
    }
    for (final asset in images) {
      if (DesignAsset.bytes(asset).length > DesignAsset.brandBytes) {
        throw const FormatException('Invalid brand asset');
      }
    }
  }
  final String id, name;
  final String? primary, secondary;

  /// Icon or brand mark.
  final String? mark;
  final String description;

  /// Explicit colors per role; the palette order supplies the rest.
  final Map<DesignRole, int> roles;
  final List<String> assets;
  final List<int> palette;
  final bool bold;
  List<String> get images => [?primary, ?secondary, ?mark, ...assets];

  /// Background, text and then accents follow the palette order.
  int color(DesignRole role) =>
      roles[role] ??
      switch (role) {
        DesignRole.background => palette[0],
        DesignRole.text || DesignRole.custom => palette[1],
        DesignRole.primary => palette.length > 2 ? palette[2] : palette[1],
        DesignRole.secondary => palette.length > 3 ? palette[3] : palette.last,
        DesignRole.accent => palette.last,
        DesignRole.neutral => palette[1],
      };

  /// Recolors layers by role. Colors the person picked are left alone, and
  /// layers without a role keep the original text and shape rules.
  /// [logo] names the image to place in the logo slot, normally a file the
  /// design owns; it defaults to the brand's own embedded image.
  DesignDocument apply(DesignDocument page, {String? logo}) => page.copyWith(
    background: color(DesignRole.background),
    gradient: null,
    layers: [
      for (final layer in page.layers)
        if (layer.locked || layer.role == DesignRole.custom)
          layer
        else if (layer.name == logoSlot &&
            (layer.kind == LayerKind.shape || layer.kind == LayerKind.asset) &&
            (logo ?? primary ?? mark) != null)
          layer.copyWith(
            kind: LayerKind.asset,
            asset: logo ?? primary ?? mark,
            shape: ShapeKind.rectangle,
          )
        else
          switch (layer.kind) {
            LayerKind.text => layer.copyWith(
              color: color(layer.role ?? DesignRole.text),
              bold: layer.style == null ? bold : layer.bold,
            ),
            LayerKind.shape => layer.copyWith(
              color: color(layer.role ?? DesignRole.accent),
              stroke: color(layer.role ?? DesignRole.accent),
            ),
            _ => layer,
          },
    ],
  );
  Map<String, Object?> toJson() => {
    'version': 1,
    'name': name,
    'palette': palette,
    'bold': bold,
    'primary': primary,
    'secondary': secondary,
    'assets': assets,
    if (description.isNotEmpty) 'description': description,
    'mark': ?mark,
    if (roles.isNotEmpty)
      'roles': {for (final e in roles.entries) e.key.name: e.value},
  };
  factory BrandKit.read(String id, Object? json) {
    if (json case {
      'version': 1,
      'name': String name,
      'palette': List colors,
      'bold': bool bold,
      'assets': List assets,
      'primary': String? primary,
      'secondary': String? secondary,
    }) {
      if (colors.every((c) => c is int) && assets.every((a) => a is String)) {
        final description = json['description'] ?? '';
        final mark = json['mark'];
        final roles = json['roles'] ?? const <String, Object?>{};
        if (description is! String ||
            mark is! String? ||
            roles is! Map ||
            !roles.entries.every(
              (e) =>
                  e.value is int &&
                  DesignRole.values.any((r) => r.name == e.key),
            )) {
          throw const FormatException('Invalid brand data');
        }
        return BrandKit(
          description: description,
          mark: mark,
          roles: {
            for (final e in roles.entries)
              DesignRole.values.byName(e.key as String): e.value as int,
          },
          id: id,
          name: name,
          palette: colors.cast<int>(),
          bold: bold,
          primary: primary,
          secondary: secondary,
          assets: assets.cast<String>(),
        );
      }
    }
    throw const FormatException('Invalid brand data');
  }
}

/// One atomic record per profile. Uploaded originals are never owned here.
class BrandStore {
  BrandStore(this.root);
  final Directory root;
  File _file(String id) {
    if (!isProjectId(id)) throw const FormatException('Invalid brand ID');
    return File('${root.path}/$id.json');
  }

  Future<void> _prepare() async {
    await root.create(recursive: true);
    if (await FileSystemEntity.type(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Invalid brand directory');
    }
  }

  Future<List<BrandKit>> load() async {
    await _prepare();
    final result = <BrandKit>[];
    await for (final file in root.list(followLinks: false)) {
      if (file is! File || !file.path.endsWith('.json')) continue;
      final id = file.uri.pathSegments.last.split('.').first;
      if (!isProjectId(id) || file.path != _file(id).path) continue;
      // Seven full-size images encode to about 4.9 million characters.
      if (await file.length() > 5000000) {
        throw const FormatException('Oversized brand');
      }
      result.add(BrandKit.read(id, jsonDecode(await file.readAsString())));
    }
    return result..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<void> save(BrandKit kit) async {
    await _prepare();
    final file = _file(kit.id);
    final temp = File('${file.path}.${ProjectStore.newId()}.tmp');
    try {
      await temp.create(exclusive: true);
      await temp.writeAsString(jsonEncode(kit.toJson()), flush: true);
      await temp.rename(file.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  Future<BrandKit> duplicate(BrandKit kit) async {
    final copy = BrandKit(
      name: kit.name.length <= 56 ? '${kit.name} (2)' : kit.name,
      palette: kit.palette,
      bold: kit.bold,
      primary: kit.primary,
      secondary: kit.secondary,
      assets: kit.assets,
      description: kit.description,
      mark: kit.mark,
      roles: kit.roles,
    );
    await save(copy);
    return copy;
  }

  Future<void> delete(String id) async {
    final file = _file(id);
    await _prepare();
    await file.delete();
  }
}
