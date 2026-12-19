/// File-backed layer images for one design (schema 5).
///
/// ```text
/// <home>/assets/<32-hex>.<png|jpg|webp>   original bytes, never re-encoded
/// <home>/previews/<32-hex>.png            1024 px copy, derived, regenerable
/// ```
///
/// `home` is the project directory, or a pending directory under the projects
/// root until the first save creates the project. Layers name assets by file
/// name only; anything else is treated as a legacy embedded PNG.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../media/media_model.dart' show MediaImportLimits;
import '../projects/project_store.dart' show ProjectStore;
import 'design_asset.dart';
import 'design_document.dart';

const assetsFolder = 'assets';
const previewsFolder = 'previews';

/// Long edge of editor previews.
const previewImageEdge = 1024;

/// Asset files of [page] (legacy embedded images excluded).
Set<String> assetRefs(DesignDocument page) =>
    page.assets.where(isAssetRef).toSet();

/// The same limits as importing a photo, so anything that can be imported is
/// kept at its original resolution.
const assetLimits = MediaImportLimits();

class AssetRejected implements Exception {
  const AssetRejected(this.reason);
  final String reason;
  @override
  String toString() => 'AssetRejected($reason)';
}

class AssetVault {
  AssetVault(this.home);

  /// Changes once, from a pending directory to the new project directory.
  Directory home;

  /// Embedded images already copied to files during this session.
  final _adopted = <String, String>{};

  /// File work of this vault runs one task at a time, so nothing reads or
  /// writes while [relocate] moves the folders.
  Future<void> _gate = Future.value();

  Future<T> _serial<T>(Future<T> Function() task) {
    final result = _gate.then((_) => task());
    _gate = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Runs [move], which moves this vault's folders, then points [home] at
  /// the new location. Image reads and writes wait until it is done.
  Future<T> relocate<T>(
    Future<T> Function() move,
    Directory Function(T result) next,
  ) => _serial(() async {
    final result = await move();
    home = next(result);
    return result;
  });

  Directory get assets => Directory('${home.path}/$assetsFolder');
  Directory get previews => Directory('${home.path}/$previewsFolder');

  File file(String ref) {
    if (!isAssetRef(ref)) throw const FormatException('Invalid asset name');
    return File('${assets.path}/$ref');
  }

  File previewFile(String ref) =>
      File('${previews.path}/${ref.substring(0, 32)}.png');

  /// Stored size, from the name or the embedded header.
  static ui.Size sizeOf(String key) {
    final (w, h) = assetSize(key);
    return ui.Size(w.toDouble(), h.toDouble());
  }

  static String? _extension(Uint8List b) {
    bool at(int offset, List<int> bytes) {
      if (b.length < offset + bytes.length) return false;
      for (var i = 0; i < bytes.length; i++) {
        if (b[offset + i] != bytes[i]) return false;
      }
      return true;
    }

    if (at(0, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'png';
    if (at(0, [0xff, 0xd8, 0xff])) return 'jpg';
    if (at(0, [0x52, 0x49, 0x46, 0x46]) && at(8, [0x57, 0x45, 0x42, 0x50])) {
      return 'webp';
    }
    return null;
  }

  static void _check(int width, int height, String extension) {
    final pixels = extension == 'png'
        ? assetLimits.maxPngPixels
        : assetLimits.maxPixels;
    if (width < 1 ||
        height < 1 ||
        width > assetLimits.maxEdge ||
        height > assetLimits.maxEdge ||
        width * height > pixels) {
      throw const AssetRejected('dimensions');
    }
  }

  static Future<T> _describe<T>(
    ui.ImmutableBuffer buffer,
    String extension,
    Future<T> Function(ui.ImageDescriptor d) use,
  ) async {
    ui.ImageDescriptor? descriptor;
    try {
      try {
        descriptor = await ui.ImageDescriptor.encoded(buffer);
      } on Object {
        throw const AssetRejected('undecodable');
      }
      _check(descriptor.width, descriptor.height, extension);
      return await use(descriptor);
    } finally {
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  Future<void> _guard(Directory dir) async {
    await dir.create(recursive: true);
    if (await FileSystemEntity.type(dir.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Asset folder is not a directory');
    }
  }

  static Future<void> _writeAtomic(File target, List<int> bytes) async {
    final temp = File('${target.path}.${ProjectStore.newId()}.tmp');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      if (await temp.length() != bytes.length) {
        throw const FileSystemException('Short asset write');
      }
      await temp.rename(target.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  /// Validates [bytes] and stores them unchanged. Returns the asset name.
  Future<String> adoptBytes(Uint8List bytes, {ui.Image? preview}) =>
      _serial(() => _adoptBytes(bytes, preview: preview));

  Future<String> _adoptBytes(Uint8List bytes, {ui.Image? preview}) async {
    final extension = _extension(bytes);
    if (extension == null) throw const AssetRejected('format');
    if (bytes.length > assetLimits.maxBytes) {
      throw const AssetRejected('size');
    }
    final (w, h) = await _describe(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      extension,
      (d) async => (d.width, d.height),
    );
    await _guard(assets);
    final ref = '${ProjectStore.newId()}-${w}x$h.$extension';
    await _writeAtomic(file(ref), bytes);
    if (preview != null && math.max(w, h) > previewImageEdge) {
      try {
        await _writePreview(ref, preview);
      } on Object {
        // Rebuilt from the original when the design opens.
      }
    }
    return ref;
  }

  /// Copies an app-owned or exported file. The original is left untouched.
  Future<String> adoptFile(File source, {ui.Image? preview}) async {
    if (await FileSystemEntity.type(source.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const AssetRejected('not a file');
    }
    if (await source.length() > assetLimits.maxBytes) {
      throw const AssetRejected('size');
    }
    return adoptBytes(await source.readAsBytes(), preview: preview);
  }

  /// Copies asset [ref] of [other] into this vault under the same name,
  /// byte for byte and without decoding. Both vaults then own a copy, so
  /// deleting one never breaks the other.
  Future<void> copyFrom(AssetVault other, String ref) => _serial(() async {
    final from = other.file(ref), to = file(ref);
    if (await FileSystemEntity.type(from.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const AssetRejected('missing');
    }
    if (await from.length() > assetLimits.maxBytes) {
      throw const AssetRejected('size');
    }
    if (!await to.exists()) {
      await _guard(assets);
      await _copy(from, to);
    }
    // The preview is derived data; copying it spares a full decode later.
    final preview = other.previewFile(ref), mine = previewFile(ref);
    try {
      if (await FileSystemEntity.type(preview.path, followLinks: false) ==
              FileSystemEntityType.file &&
          !await mine.exists()) {
        await _guard(previews);
        await _copy(preview, mine);
      }
    } on Object {
      // Rebuilt from the original when needed.
    }
  });

  static Future<void> _copy(File from, File to) async {
    final temp = File('${to.path}.${ProjectStore.newId()}.tmp');
    try {
      await from.copy(temp.path);
      await temp.rename(to.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  /// Pixel size of an encoded image file, read from its header.
  static Future<(int, int)> measure(File source) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(source.path);
    ui.ImageDescriptor? d;
    try {
      d = await ui.ImageDescriptor.encoded(buffer);
      return (d.width, d.height);
    } on Object {
      throw const AssetRejected('undecodable');
    } finally {
      d?.dispose();
      buffer.dispose();
    }
  }

  /// The largest size within the limits for a PNG copy of a [width] x
  /// [height] image, keeping its aspect ratio.
  static (int, int) reducedSize(int width, int height) {
    final factor = math.min(
      1.0,
      math.min(
        math.sqrt(assetLimits.maxPngPixels / (width * height)),
        assetLimits.maxEdge / math.max(width, height),
      ),
    );
    return (
      math.max(1, (width * factor).floor()),
      math.max(1, (height * factor).floor()),
    );
  }

  /// Stores a PNG copy of [source] at [width] x [height], smaller again in
  /// 10% steps if the PNG would pass the byte limit. Only after a person
  /// agreed to keep a smaller copy. The name records the size kept.
  Future<String> adoptReduced(File source, int width, int height) async {
    var (w, h) = (width, height);
    while (true) {
      final codec = await ui.instantiateImageCodec(
        await source.readAsBytes(),
        targetWidth: w,
        targetHeight: h,
      );
      final ui.Image image;
      try {
        image = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data != null && data.lengthInBytes <= assetLimits.maxBytes) {
          return await adoptBytes(Uint8List.sublistView(data), preview: image);
        }
      } finally {
        image.dispose();
      }
      if (math.max(w, h) <= 256) throw const AssetRejected('size');
      (w, h) = ((w * .9).floor(), (h * .9).floor());
    }
  }

  /// A file-backed name for [key]; embedded images are copied to a file once
  /// per session. A name that is already a file must exist here.
  Future<String> adopt(String key) async {
    if (isAssetRef(key)) {
      if (!await file(key).exists()) throw const AssetRejected('missing');
      return key;
    }
    return _adopted[key] ??= await adoptBytes(DesignAsset.bytes(key));
  }

  /// [page] with every embedded image replaced by a file.
  Future<DesignDocument> adoptAll(DesignDocument page) async {
    final image = page.image;
    return page.copyWith(
      image: image == null ? null : await adopt(image),
      layers: [
        for (final l in page.layers)
          l.asset == null ? l : l.copyWith(asset: await adopt(l.asset!)),
      ],
    );
  }

  /// Decodes at most [maxEdge] on the long side, never larger than stored.
  Future<ui.Image> decode(String key, {int? maxEdge}) =>
      _serial(() => _decode(key, maxEdge: maxEdge));

  Future<ui.Image> _decode(String key, {int? maxEdge}) async {
    if (!isAssetRef(key)) return DesignAsset.decode(key, maxEdge: maxEdge);
    final f = file(key);
    if (await FileSystemEntity.type(f.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const AssetRejected('missing');
    }
    if (await f.length() > assetLimits.maxBytes) {
      throw const AssetRejected('size');
    }
    return _describe(
      await ui.ImmutableBuffer.fromFilePath(f.path),
      key.split('.').last,
      (d) async {
        // The name records what was validated when the file was adopted.
        final (w, h) = assetSize(key);
        if (d.width != w || d.height != h) {
          throw const AssetRejected('changed');
        }
        final long = math.max(d.width, d.height);
        final shrink = maxEdge != null && long > maxEdge;
        final codec = await d.instantiateCodec(
          targetWidth: shrink && d.width >= d.height
              ? maxEdge
              : shrink
              ? math.max(1, (d.width * maxEdge / d.height).round())
              : null,
          targetHeight: shrink && d.height > d.width
              ? maxEdge
              : shrink
              ? math.max(1, (d.height * maxEdge / d.width).round())
              : null,
        );
        try {
          return (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
      },
    );
  }

  /// Editor image: the cached preview, regenerated when missing or damaged.
  Future<ui.Image> preview(String key) => _serial(() => _preview(key));

  Future<ui.Image> _preview(String key) async {
    if (!isAssetRef(key)) {
      return DesignAsset.decode(key, maxEdge: previewImageEdge);
    }
    final cached = previewFile(key);
    final (w, h) = assetSize(key);
    // A preview alone is not enough: export needs the original.
    if (await FileSystemEntity.type(file(key).path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const AssetRejected('missing');
    }
    if (math.max(w, h) > previewImageEdge &&
        await FileSystemEntity.type(cached.path, followLinks: false) ==
            FileSystemEntityType.file) {
      try {
        final image = await _decodePreview(cached);
        if (math.max(image.width, image.height) <= previewImageEdge) {
          return image;
        }
        image.dispose();
      } on Object {
        // Derived data: fall through and rebuild it.
      }
    }
    final image = await _decode(key, maxEdge: previewImageEdge);
    if (math.max(w, h) > previewImageEdge) {
      try {
        await _writePreview(key, image);
      } on Object {
        // A missing preview only costs a slower next open.
      }
    }
    return image;
  }

  static Future<ui.Image> _decodePreview(File file) async {
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  Future<void> _writePreview(String ref, ui.Image source) async {
    final long = math.max(source.width, source.height);
    final factor = math.min(1.0, previewImageEdge / long);
    final w = math.max(1, (source.width * factor).round()),
        h = math.max(1, (source.height * factor).round());
    ui.Image image = source;
    if (factor < 1) {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImageRect(
        source,
        ui.Rect.fromLTWH(
          0,
          0,
          source.width.toDouble(),
          source.height.toDouble(),
        ),
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      try {
        image = await picture.toImage(w, h);
      } finally {
        picture.dispose();
      }
    }
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      await _guard(previews);
      await _writeAtomic(previewFile(ref), Uint8List.sublistView(data));
    } finally {
      if (!identical(image, source)) image.dispose();
    }
  }

  /// Deletes asset and preview files that [keep] does not name. Links and
  /// unknown names are left alone.
  Future<void> keepOnly(Set<String> keep) => _serial(() => _keepOnly(keep));

  Future<void> _keepOnly(Set<String> keep) async {
    final ids = {for (final k in keep) k.substring(0, 32)};
    for (final dir in [assets, previews]) {
      if (await FileSystemEntity.type(dir.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        continue;
      }
      await for (final entity in dir.list(followLinks: false)) {
        final name = entity.uri.pathSegments.last;
        final orphan = dir.path == assets.path
            ? (isAssetRef(name) && !keep.contains(name)) ||
                  name.endsWith('.tmp')
            : RegExp(r'^[0-9a-f]{32}\.png(\..*\.tmp)?$').hasMatch(name) &&
                  (!ids.contains(name.substring(0, 32)) ||
                      name.endsWith('.tmp'));
        if (orphan && entity is File) await entity.delete();
      }
    }
  }
}
