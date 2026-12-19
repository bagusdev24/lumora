/// A minimal ZIP writer for finished exports: stored entries (PNG and JPEG
/// are already compressed), streamed from disk one file at a time, so memory
/// stays at one read buffer whatever the archive size. No ZIP64: archives
/// stop below 2 GiB.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

class ZipRejected implements Exception {
  const ZipRejected(this.reason);
  final String reason;
  @override
  String toString() => 'ZipRejected($reason)';
}

const maxZipBytes = 0x7fffffff;

final _segment = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,99}$');

/// A relative path of plain segments: no traversal, no absolute paths, no
/// backslashes, no hidden names.
bool safeZipName(String name) {
  if (name.isEmpty || name.length > 240) return false;
  final parts = name.split('/');
  return parts.every((p) => _segment.hasMatch(p) && p != '..' && p != '.');
}

final _crcTable = () {
  final table = Uint32List(256);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    }
    table[n] = c;
  }
  return table;
}();

int crc32Update(int crc, List<int> bytes) {
  var c = crc ^ 0xffffffff;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
  }
  return c ^ 0xffffffff;
}

Future<int> _crcOf(File file, bool Function() cancelled) async {
  var crc = 0;
  await for (final chunk in file.openRead()) {
    if (cancelled()) throw const ZipRejected('cancelled');
    crc = crc32Update(crc, chunk);
  }
  return crc;
}

class _Entry {
  _Entry(this.name, this.size, this.crc, this.offset);
  final List<int> name;
  final int size, crc, offset;
}

/// Writes [entries] (archive name, file) to [target]. The archive appears
/// only when complete; a failure or cancellation removes the partial file.
/// An existing [target] is never replaced.
Future<File> writeStoredZip(
  List<(String, File)> entries,
  File target, {
  bool Function()? cancelled,
  DateTime? time,
}) async {
  final stop = cancelled ?? () => false;
  final names = <String>{};
  var total = 22;
  for (final (name, file) in entries) {
    if (!safeZipName(name) || !names.add(name)) {
      throw const ZipRejected('name');
    }
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const ZipRejected('missing');
    }
    total += await file.length() + 76 + name.length * 2;
  }
  if (total > maxZipBytes) throw const ZipRejected('tooLarge');
  if (await target.exists()) throw const ZipRejected('exists');

  final t = (time ?? DateTime.now()).toLocal();
  final dosTime = (t.hour << 11) | (t.minute << 5) | (t.second ~/ 2);
  final dosDate = ((t.year - 1980).clamp(0, 127) << 9) | (t.month << 5) | t.day;

  final part = File('${target.path}.part');
  final sink = part.openWrite();
  var offset = 0;
  final written = <_Entry>[];
  void add(BytesBuilder header) {
    final bytes = header.takeBytes();
    sink.add(bytes);
    offset += bytes.length;
  }

  void u16(BytesBuilder b, int v) => b.add([v & 0xff, (v >> 8) & 0xff]);
  void u32(BytesBuilder b, int v) =>
      b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >>> 24) & 0xff]);

  try {
    for (final (name, file) in entries) {
      final encoded = name.codeUnits;
      final size = await file.length();
      final crc = await _crcOf(file, stop);
      written.add(_Entry(encoded, size, crc, offset));
      final h = BytesBuilder();
      u32(h, 0x04034b50);
      u16(h, 20); // Version needed.
      u16(h, 0); // Flags.
      u16(h, 0); // Stored.
      u16(h, dosTime);
      u16(h, dosDate);
      u32(h, crc);
      u32(h, size);
      u32(h, size);
      u16(h, encoded.length);
      u16(h, 0);
      h.add(encoded);
      add(h);
      var copied = 0;
      await for (final chunk in file.openRead()) {
        if (stop()) throw const ZipRejected('cancelled');
        sink.add(chunk);
        copied += chunk.length;
      }
      if (copied != size) throw const ZipRejected('changed');
      offset += size;
    }
    final directory = offset;
    for (final e in written) {
      final h = BytesBuilder();
      u32(h, 0x02014b50);
      u16(h, 20);
      u16(h, 20);
      u16(h, 0);
      u16(h, 0);
      u16(h, dosTime);
      u16(h, dosDate);
      u32(h, e.crc);
      u32(h, e.size);
      u32(h, e.size);
      u16(h, e.name.length);
      u16(h, 0);
      u16(h, 0);
      u16(h, 0);
      u16(h, 0);
      u32(h, 0);
      u32(h, e.offset);
      h.add(e.name);
      add(h);
    }
    final end = BytesBuilder();
    u32(end, 0x06054b50);
    u16(end, 0);
    u16(end, 0);
    u16(end, written.length);
    u16(end, written.length);
    u32(end, offset - directory);
    u32(end, directory);
    u16(end, 0);
    add(end);
    await sink.flush();
    await sink.close();
    if (await target.exists()) throw const ZipRejected('exists');
    return await part.rename(target.path);
  } catch (_) {
    try {
      await sink.close();
    } on Object {
      // Already closed.
    }
    if (await part.exists()) await part.delete();
    rethrow;
  }
}
