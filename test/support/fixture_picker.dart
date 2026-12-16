import 'dart:io';

import 'package:lumora/media/media_import.dart';
import 'package:lumora/media/media_model.dart';

/// Stands in for the Android system picker only. It copies a real fixture into
/// a private temporary directory, as the native channel does, so validation,
/// decoding, and cleanup run against real files.
class FixturePicker implements MediaPickerPlatform {
  FixturePicker(this.fixture, {this.error, this.displayName});

  /// Fixture file name under test/fixtures/media, or null for a cancellation.
  String? fixture;
  MediaImportError? error;
  String? displayName;
  final Directory directory = Directory.systemTemp.createTempSync(
    'lumora_imports',
  );
  final List<String> discarded = [];
  int picks = 0;
  int cleanups = 0;

  File get source => File('test/fixtures/media/$fixture');

  List<File> get privateFiles =>
      directory.listSync().whereType<File>().toList();

  @override
  Future<PickedMedia?> pick(MediaSource source, {required int maxBytes}) async {
    picks++;
    if (error != null) throw MediaImportException(error!);
    if (fixture == null) return null;
    final id = 'fixture-$picks';
    final copy = await this.source.copy('${directory.path}/$id.media');
    return PickedMedia(
      id: id,
      path: copy.path,
      byteSize: await copy.length(),
      displayName: displayName ?? fixture,
    );
  }

  @override
  Future<void> discard(String path) async {
    discarded.add(path);
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<int> cleanupAbandoned() async {
    cleanups++;
    return 0;
  }
}
