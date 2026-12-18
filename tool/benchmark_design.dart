// Host-only timings for the Social design engine:
//   flutter test tool/benchmark_design.dart
// Numbers come from the desktop test engine. They say nothing about Android.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_geometry.dart';
import 'package:lumora/design/design_renderer.dart';

DesignDocument mixed(int count) => DesignDocument(
  format: DesignFormat.portrait,
  background: 0xffffffff,
  gradient: 0xffb9deff,
  layers: [
    for (var i = 0; i < count; i++)
      DesignLayer(
        kind: [LayerKind.photo, LayerKind.text, LayerKind.shape][i % 3],
        x: .1 + (i % 9) * .1,
        y: .1 + (i % 7) * .12,
        width: .25,
        height: .12,
        angle: (i % 5) * .2,
        opacity: i % 4 == 0 ? .7 : 1,
        text: i % 3 == 1 ? 'Layer $i teks panjang untuk dibungkus' : '',
        style: i % 3 == 1 ? const TextSpec(size: 32, shadow: true) : null,
      ),
  ],
);

Future<double> median(Future<void> Function() run) async {
  await run();
  final times = <int>[];
  for (var i = 0; i < 5; i++) {
    final clock = Stopwatch()..start();
    await run();
    times.add(clock.elapsedMicroseconds);
  }
  times.sort();
  return times[2] / 1000;
}

void main() {
  test('design engine host timings', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final decoded = await ui.instantiateImageCodec(
      File('test/fixtures/media/landscape.png').readAsBytesSync(),
    );
    final photo = (await decoded.getNextFrame()).image;
    stdout.writeln('layers | record ms | 384px ms | full ms | drag+snap ms');
    for (final count in [5, 20, 50, 100]) {
      final doc = mixed(count);
      final renderer = DesignRenderer(doc, photo, const {});
      final record = await median(() async {
        final recorder = ui.PictureRecorder();
        renderer.paint(ui.Canvas(recorder), doc.size);
        recorder.endRecording().dispose();
      });
      Future<void> raster([int? edge]) async {
        final image = await renderer.render(edge);
        await image.toByteData();
        image.dispose();
      }

      final thumb = await median(() => raster(384));
      final full = await median(raster);
      final drag = await median(() async {
        final ids = {doc.layers.first.id};
        snap(
          layerBounds(doc.layers.first, doc.size),
          [for (final l in doc.layers.skip(1)) layerBounds(l, doc.size)],
          doc.size,
          12,
        );
        transformLayers(doc, ids, move: const ui.Offset(5, 5));
      });
      stdout.writeln(
        '$count | ${record.toStringAsFixed(2)} | ${thumb.toStringAsFixed(1)} | '
        '${full.toStringAsFixed(1)} | ${drag.toStringAsFixed(2)}',
      );
    }
    photo.dispose();
  });
}
