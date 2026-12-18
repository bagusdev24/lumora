import 'dart:convert';
import 'dart:io';

import '../projects/project_model.dart' show isProjectId;
import '../projects/project_store.dart' show ProjectStore;
import '../text_cleaning.dart';
import 'design_asset.dart';
import 'design_document.dart';

class BrandKit {
  BrandKit({
    String? id,
    required String name,
    required List<int> palette,
    this.bold = true,
    this.primary,
    this.secondary,
    List<String> assets = const [],
  }) : id = id ?? ProjectStore.newId(),
       name = stripUnsafeCharacters(name).trim(),
       palette = List.unmodifiable(palette),
       assets = List.unmodifiable(assets) {
    if (!isProjectId(this.id) ||
        this.name.isEmpty ||
        this.name.length > 60 ||
        palette.length < 2 ||
        palette.length > 8 ||
        !palette.every(validColor) ||
        assets.length > 4) {
      throw const FormatException('Invalid brand');
    }
    for (final asset in images) {
      DesignAsset.bytes(asset);
    }
  }
  final String id, name;
  final String? primary, secondary;
  final List<String> assets;
  final List<int> palette;
  final bool bold;
  List<String> get images => [?primary, ?secondary, ...assets];
  DesignDocument apply(DesignDocument page) => page.copyWith(
    background: palette.first,
    layers: [
      for (final layer in page.layers)
        switch (layer.kind) {
          LayerKind.text => layer.copyWith(color: palette[1], bold: bold),
          LayerKind.shape => layer.copyWith(color: palette.last),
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
        return BrandKit(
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
      if (await file.length() > 4300000) {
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
