// Host-only memory profile for a project library full of image designs:
//   flutter test tool/profile_design_library.dart
// Process RSS of the desktop test engine. It says nothing about Android.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';

String _mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

void main() {
  test('design library memory profile', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = ProjectStore(Directory('${temp.path}/projects'));
    // Only the text length matters while loading: nothing is decoded.
    final png = base64Encode(
      // A signature and a 1024 x 1024 header, then filler.
      Uint8List(1500000)..setAll(0, [
        ...[137, 80, 78, 71, 13, 10, 26, 10],
        ...[0, 0, 0, 13, 73, 72, 68, 82],
        ...[0, 0, 4, 0, 0, 0, 4, 0, 8, 6, 0, 0, 0],
      ]),
    );
    final page = DesignDocument(
      format: DesignFormat.post,
      background: 0xffffffff,
      layers: [
        for (var i = 0; i < 5; i++)
          DesignLayer(kind: LayerKind.asset, asset: png),
      ],
    );
    var count = 0;
    for (final target in [1, 10, 25, 50]) {
      for (; count < target; count++) {
        // Creating a project moves the source file into it.
        await store.create(
          sourceFile: File('${temp.path}/source')..writeAsBytesSync([1]),
          source: const ProjectSource(
            format: ImageFormat.png,
            width: 640,
            height: 480,
            byteSize: 1,
          ),
          title: 'P$count',
          edit: EditState.initial,
          design: page,
        );
      }
      final before = ProcessInfo.currentRss;
      final watch = Stopwatch()..start();
      final scan = await store.loadAll();
      watch.stop();
      expect(scan.projects, hasLength(target));
      // ignore: avoid_print
      print(
        '$target designs, ${_mb(png.length * 5 * target)} MiB of image text: '
        'loadAll ${watch.elapsedMilliseconds} ms, '
        'RSS ${_mb(before)} -> ${_mb(ProcessInfo.currentRss)} MiB',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
