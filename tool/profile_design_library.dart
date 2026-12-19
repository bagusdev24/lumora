// Host-only profile of the project library and of opening a Social design.
// One scenario per process, so peak RSS belongs to that scenario:
//   flutter test tool/profile_design_library.dart \
//     --dart-define=SCENARIO=files --dart-define=COUNT=50
// SCENARIO: embedded (schema 3/4 manifests, about 9.5 MiB of image text each)
// or files (schema 5, the same five images as files next to the manifest).
// Process RSS of the desktop test engine. It says nothing about Android.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_project.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';

const _scenario = String.fromEnvironment('SCENARIO', defaultValue: 'files');
const _count = int.fromEnvironment('COUNT', defaultValue: 50);

String _mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

/// A noisy 1024 x 1024 PNG of about 1.4 MiB that really decodes.
Future<Uint8List> _photo(int seed) async {
  final random = math.Random(seed);
  const edge = 1024;
  final pixels = Uint8List(edge * edge * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    final y = i ~/ (edge * 4);
    pixels[i] = (y >> 2) + random.nextInt(7);
    pixels[i + 1] = 90 + random.nextInt(7);
    pixels[i + 2] = 160 + random.nextInt(7);
    pixels[i + 3] = 255;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: edge,
    height: edge,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return Uint8List.sublistView(data!);
}

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

void main() {
  test('design library profile', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = ProjectStore(Directory('${temp.path}/projects'));
    final photos = [for (var i = 0; i < 5; i++) await _photo(i)];
    final thumbnail = await _photo(9);
    // ignore: avoid_print
    print('image ${_mb(photos.first.length)} MiB');
    final embedded = _scenario == 'embedded';

    for (var n = 0; n < _count; n++) {
      // A vault for the pending images, as a design session would use.
      final pending = AssetVault(store.pendingDir());
      final refs = <String>[];
      if (!embedded) {
        await pending.assets.create(recursive: true);
        for (final bytes in photos) {
          final ref = '${ProjectStore.newId()}-1024x1024.png';
          await pending.file(ref).writeAsBytes(bytes);
          refs.add(ref);
        }
      }
      final page = DesignDocument(
        format: DesignFormat.post,
        background: 0xffffffff,
        layers: [
          for (var i = 0; i < 5; i++)
            DesignLayer(
              kind: LayerKind.asset,
              asset: embedded ? base64Encode(photos[i]) : refs[i],
            ),
        ],
      );
      final project = await store.create(
        sourceFile: File('${temp.path}/source')..writeAsBytesSync([1]),
        source: const ProjectSource(
          format: ImageFormat.png,
          width: 640,
          height: 480,
          byteSize: 1,
        ),
        title: 'P$n',
        edit: EditState.initial,
        design: page,
        assets: embedded ? null : pending.home,
      );
      await store.writeThumbnail(project.id, thumbnail);
    }
    final manifests = [
      for (final d in store.root.listSync().whereType<Directory>())
        if (isProjectId(d.uri.pathSegments.where((s) => s.isNotEmpty).last))
          File('${d.path}/${ProjectStore.manifestName}').lengthSync(),
    ];
    await _settle();

    final library = ProjectLibrary.withStore(store);
    final rssBefore = ProcessInfo.currentRss;
    final load = Stopwatch()..start();
    await library.load();
    load.stop();
    final rssLoaded = ProcessInfo.currentRss;
    await _settle();
    final rssSettled = ProcessInfo.currentRss;
    expect(library.projects, hasLength(_count));

    // The first screen of the library shows about twelve thumbnails.
    final thumbs = Stopwatch()..start();
    for (final p in library.projects.take(12)) {
      final codec = await ui.instantiateImageCodec(
        await library.thumbnailFile(p.id).readAsBytes(),
        targetWidth: 192,
      );
      (await codec.getNextFrame()).image.dispose();
      codec.dispose();
    }
    thumbs.stop();

    // Opening one design: read the page, upgrade if needed, decode previews.
    Future<int> open() async {
      final watch = Stopwatch()..start();
      var project = await library.openDesign(library.projects.first.id);
      project = await upgradeDesign(library, project);
      final vault = AssetVault(library.projectDir(project.id));
      for (final key in project.design!.assets) {
        (await vault.preview(key)).dispose();
      }
      return watch.elapsedMilliseconds;
    }

    final cold = await open();
    final warm = await open();
    // ignore: avoid_print
    print(
      '$_scenario x $_count: manifests ${_mb(manifests.reduce((a, b) => a + b))} MiB, '
      'loadAll ${load.elapsedMilliseconds} ms, 12 thumbnails ${thumbs.elapsedMilliseconds} ms, '
      'open $cold ms then $warm ms, '
      'RSS ${_mb(rssBefore)} -> ${_mb(rssLoaded)} (settled ${_mb(rssSettled)}) MiB, '
      'peak ${_mb(ProcessInfo.maxRss)} MiB',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
