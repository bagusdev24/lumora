/// Versioned mask files inside application-owned project directories.
/// Corrupt or linked files are rejected and never rewritten during a read.
library;

import 'dart:io';
import 'dart:typed_data';

import '../projects/project_model.dart';
import '../projects/project_store.dart';
import 'product_mask.dart';
import 'product_mask_codec.dart';

class ProductMaskStore {
  const ProductMaskStore(this.projectsRoot);

  final Directory projectsRoot;
  static const originalName = 'product_mask_original.bin';
  static const refinedName = 'product_mask_refined.bin';
  static const _headerLength = 20;

  Directory _projectDir(String id) {
    if (!isProjectId(id)) {
      throw ArgumentError.value(id, 'id', 'Invalid project ID');
    }
    return Directory('${projectsRoot.path}/$id');
  }

  File originalFile(String id) => File('${_projectDir(id).path}/$originalName');
  File refinedFile(String id) => File('${_projectDir(id).path}/$refinedName');

  Future<void> _assertProjectDirectory(String id) async {
    final directory = _projectDir(id);
    if (await FileSystemEntity.type(directory.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Project directory is missing or linked');
    }
  }

  Future<void> save(
    String id, {
    required ProductMask original,
    required ProductMask refined,
  }) async {
    await _assertProjectDirectory(id);
    if (original.width != refined.width || original.height != refined.height) {
      throw ArgumentError('Original and refined mask sizes differ');
    }
    await _write(originalFile(id), _encode(original));
    await _write(refinedFile(id), _encode(refined));
  }

  Future<ProductMask> readOriginal(String id) => _read(id, originalFile(id));
  Future<ProductMask> readRefined(String id) => _read(id, refinedFile(id));

  Future<ProductMask> _read(String id, File file) async {
    await _assertProjectDirectory(id);
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const FileSystemException('Mask file is missing or linked');
    }
    final length = await file.length();
    if (length < _headerLength || length > _headerLength + 25 * 1000 * 1000) {
      throw const FormatException('Invalid mask file size');
    }
    return _decode(await file.readAsBytes());
  }

  static Future<void> _write(File target, Uint8List bytes) async {
    if (await FileSystemEntity.type(target.path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw const FileSystemException('Refusing linked mask file');
    }
    final temp = File('${target.path}.${ProjectStore.newId()}.tmp');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  static Uint8List _encode(ProductMask mask) {
    final alpha = mask.alphaBytes();
    final bytes = Uint8List(_headerLength + alpha.length);
    bytes.setRange(0, 5, [0x4c, 0x4d, 0x53, 0x4b, 1]); // LMSK, version 1
    final header = ByteData.sublistView(bytes);
    header.setUint32(8, mask.width, Endian.little);
    header.setUint32(12, mask.height, Endian.little);
    header.setUint32(16, _checksum(alpha), Endian.little);
    bytes.setRange(_headerLength, bytes.length, alpha);
    return bytes;
  }

  static ProductMask _decode(Uint8List bytes) {
    if (bytes.length < _headerLength ||
        bytes[0] != 0x4c ||
        bytes[1] != 0x4d ||
        bytes[2] != 0x53 ||
        bytes[3] != 0x4b ||
        bytes[4] != 1 ||
        bytes[5] != 0 ||
        bytes[6] != 0 ||
        bytes[7] != 0) {
      throw const FormatException('Invalid mask header');
    }
    final header = ByteData.sublistView(bytes);
    final width = header.getUint32(8, Endian.little);
    final height = header.getUint32(12, Endian.little);
    if (width <= 0 ||
        height <= 0 ||
        width > 8192 ||
        height > 8192 ||
        width * height > 25 * 1000 * 1000 ||
        bytes.length != _headerLength + width * height) {
      throw const FormatException('Invalid mask dimensions');
    }
    final alpha = Uint8List.sublistView(bytes, _headerLength);
    if (header.getUint32(16, Endian.little) != _checksum(alpha)) {
      throw const FormatException('Mask checksum mismatch');
    }
    return ProductMask(width, height, alpha);
  }

  static final _maskFile = RegExp(r'^mask-[0-9a-f]{32}\.lmsk$');
  static const _maxDocumentBytes = 64 * 1024 * 1024;

  static bool isMaskFileName(String name) => _maskFile.hasMatch(name);

  File _documentFile(String id, String name) {
    if (!isMaskFileName(name)) {
      throw ArgumentError.value(name, 'name', 'Invalid mask file name');
    }
    return File('${_projectDir(id).path}/$name');
  }

  /// Writes [document]'s applied state to a new revision file and returns its
  /// name. The file is flushed and renamed into place before this returns,
  /// so a manifest may reference it afterwards. Redo states are not stored.
  Future<String> writeDocument(String id, MaskDocument document) async {
    await _assertProjectDirectory(id);
    final name = 'mask-${ProjectStore.newId()}.lmsk';
    await _write(_documentFile(id, name), encodeDocument(document));
    return name;
  }

  Future<MaskDocument> readDocument(String id, String name) async {
    final file = _documentFile(id, name);
    await _assertProjectDirectory(id);
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const FileSystemException('Mask file is missing or linked');
    }
    final length = await file.length();
    if (length < maskDocumentHeaderLength || length > _maxDocumentBytes) {
      throw const FormatException('Invalid mask file size');
    }
    return decodeDocument(await file.readAsBytes());
  }

  /// Deletes mask revisions and temporary files that [keep] does not name.
  Future<void> removeUnreferenced(
    String id, {
    required Set<String> keep,
  }) async {
    await _assertProjectDirectory(id);
    await for (final entity in _projectDir(id).list(followLinks: false)) {
      final name = entity.uri.pathSegments.last;
      final stale =
          (isMaskFileName(name) && !keep.contains(name)) ||
          (name.startsWith('mask-') && name.endsWith('.tmp'));
      if (stale && entity is! Directory) await entity.delete();
    }
  }

  /// Encodes [document] in the version 2 layout; see [encodeMaskDocument].
  static Uint8List encodeDocument(MaskDocument document) =>
      encodeMaskDocument(document);

  /// Decodes and validates a version 2 document; see [decodeMaskDocument].
  static MaskDocument decodeDocument(Uint8List bytes) =>
      decodeMaskDocument(bytes);

  static int _checksum(Uint8List alpha) => maskChecksum(alpha);
}
