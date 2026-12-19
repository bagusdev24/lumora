// Host-only memory profile for Social editing and export with file-backed
// images (2400 px originals):
//   flutter test tool/profile_design_memory.dart
// Process RSS of the desktop test engine. It says nothing about Android.
import 'dart:math' as math;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_asset.dart' show assetSize;
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_editor.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/export/export_platform.dart';

class _Discard extends HostExportPlatform {
  @override
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required format,
    required int quality,
    required String outputPath,
  }) => File(outputPath).writeAsBytes([1]);
}

Future<Uint8List> _picture(int seed, {int edge = 2400}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (var i = 0; i < 64; i++) {
    canvas.drawRect(
      ui.Rect.fromLTWH(i * edge / 64, 0, edge / 64, edge.toDouble()),
      ui.Paint()..color = ui.Color(0xff000000 | (seed * 7919 + i * 65793)),
    );
  }
  final image = await recorder.endRecording().toImage(edge, edge);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

String _mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

void main() {
  test('design memory profile', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final vault = AssetVault(Directory('${temp.path}/design'));
    final exports = Directory('${temp.path}/exports')..createSync();
    final refs = [
      for (var i = 0; i < 12; i++) await vault.adoptBytes(await _picture(i)),
    ];
    DesignDocument page(int images, int total) => DesignDocument(
      format: DesignFormat.portrait,
      background: 0xffffffff,
      layers: [
        for (var i = 0; i < total; i++)
          i < images
              ? DesignLayer(
                  kind: LayerKind.asset,
                  asset: refs[i],
                  x: .15 + (i % 4) * .23,
                  y: .2 + (i ~/ 4) * .3,
                  width: .3,
                  height: .3,
                )
              : i.isEven
              ? DesignLayer(
                  kind: LayerKind.text,
                  text: 'Layer $i',
                  y: i / total,
                )
              : DesignLayer(
                  kind: LayerKind.shape,
                  x: i / total,
                  width: .1,
                  height: .1,
                ),
      ],
    );

    stdout.writeln(
      'layers | images | preview decode ms (cold, warm) | '
      'preview MiB | full MiB | export-decoded MiB 1080/2160 | '
      'render ms | export ms 1080/2160',
    );
    for (final (images, total) in [(5, 5), (12, 12), (12, 50), (12, 100)]) {
      final doc = page(images, total);
      Future<Map<String, ui.Image>> previews() async => {
        for (final r in doc.assets) r: await vault.preview(r),
      };
      // Cold: previews are rebuilt from the originals.
      await vault.previews
          .delete(recursive: true)
          .catchError((_) => vault.previews);
      final w1 = Stopwatch()..start();
      for (final i in (await previews()).values) {
        i.dispose();
      }
      final cold = w1.elapsedMilliseconds;
      final w2 = Stopwatch()..start();
      final decoded = await previews();
      final warm = w2.elapsedMilliseconds;
      int bytes(Iterable<(int, int)> s) =>
          s.fold(0, (sum, e) => sum + e.$1 * e.$2 * 4);
      final preview = bytes(decoded.values.map((i) => (i.width, i.height)));
      final full = bytes(doc.assets.map(assetSize));
      int exportBytes(int w, int h) => bytes(
        exportDecodeEdges(doc, w, h).entries.map((e) {
          final (sw, sh) = assetSize(e.key);
          final f = e.value / math.max(sw, sh);
          return ((sw * f).ceil(), (sh * f).ceil());
        }),
      );
      final renderer = DesignRenderer(doc, null, decoded);
      final r = Stopwatch()..start();
      (await renderer.render()).dispose();
      final render = r.elapsedMilliseconds;
      final times = <int>[];
      for (final edge in [1350, 2700]) {
        final e = Stopwatch()..start();
        final result = await exportDesign(
          renderer,
          File('unused'),
          exports,
          _Discard(),
          spec: DesignExportSpec(longEdge: edge),
          vault: vault,
        );
        times.add(e.elapsedMilliseconds);
        await result.file.delete();
      }
      for (final i in decoded.values) {
        i.dispose();
      }
      stdout.writeln(
        '$total | $images | $cold, $warm | ${_mb(preview)} | ${_mb(full)} | '
        '${_mb(exportBytes(1080, 1350))}/${_mb(exportBytes(2160, 2700))} | '
        '$render | ${times.join('/')}',
      );
    }

    final editor = DesignEditor(page(12, 50));
    final images = {
      for (final r in editor.page.assets) r: await vault.preview(r),
    };
    stdout.writeln('cycle | RSS MiB (start ${_mb(ProcessInfo.currentRss)})');
    for (var cycle = 1; cycle <= 200; cycle++) {
      editor.select(editor.page.layers.first.id);
      editor.nudge(const ui.Offset(3, 3));
      final renderer = DesignRenderer(editor.page, null, images);
      await designThumbnail(renderer);
      final result = await exportDesign(
        renderer,
        File('unused'),
        exports,
        _Discard(),
        vault: vault,
      );
      await result.file.delete();
      if (cycle % 20 == 0) {
        stdout.writeln('$cycle | ${_mb(ProcessInfo.currentRss)}');
      }
    }
    for (final image in images.values) {
      image.dispose();
    }
    stdout.writeln('peak RSS ${_mb(ProcessInfo.maxRss)} MiB');
    // Export leaves no work files behind.
    expect(exports.listSync(recursive: true).whereType<File>(), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
