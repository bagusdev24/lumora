// Host-only memory profile for repeated Social editing and export:
//   flutter test tool/profile_design_memory.dart
// Process RSS of the desktop test engine. It says nothing about Android.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_asset.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_editor.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/design/social_workspace.dart' show previewImageEdge;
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

Future<String> _picture(int seed) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (var i = 0; i < 64; i++) {
    canvas.drawRect(
      ui.Rect.fromLTWH(i * 25.0, 0, 25, 1600),
      ui.Paint()..color = ui.Color(0xff000000 | (seed * 7919 + i * 65793)),
    );
  }
  final image = await recorder.endRecording().toImage(1600, 1600);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return base64Encode(data!.buffer.asUint8List());
}

String _mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

void main() {
  test('design memory profile', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    for (final count in [1, 6, 12]) {
      final assets = [for (var i = 0; i < count; i++) await _picture(i)];
      var full = 0, preview = 0;
      for (final data in assets) {
        final a = await DesignAsset.decode(data);
        final b = await DesignAsset.decode(data, maxEdge: previewImageEdge);
        full += a.width * a.height * 4;
        preview += b.width * b.height * 4;
        a.dispose();
        b.dispose();
      }
      stdout.writeln(
        '$count images: encoded ${_mb(assets.fold(0, (s, a) => s + a.length))}'
        ' MB, decoded full ${_mb(full)} MB, editor preview ${_mb(preview)} MB',
      );
    }
    final assets = [for (var i = 0; i < 12; i++) await _picture(i)];
    final editor = DesignEditor(
      DesignDocument(
        format: DesignFormat.portrait,
        background: 0xffffffff,
        layers: [
          for (final (i, a) in assets.indexed)
            DesignLayer(
              kind: LayerKind.asset,
              asset: a,
              x: .15 + (i % 4) * .23,
              y: .2 + (i ~/ 4) * .3,
              width: .3,
              height: .3,
            ),
        ],
      ),
    );
    final images = {
      for (final a in assets)
        a: await DesignAsset.decode(a, maxEdge: previewImageEdge),
    };
    stdout.writeln('cycle | RSS MB (start ${_mb(ProcessInfo.currentRss)})');
    for (var cycle = 1; cycle <= 200; cycle++) {
      editor.select(editor.page.layers.first.id);
      editor.nudge(const ui.Offset(3, 3));
      final renderer = DesignRenderer(editor.page, null, images);
      await designThumbnail(renderer);
      final result = await exportDesign(
        renderer,
        File('unused'),
        temp,
        _Discard(),
      );
      await result.file.delete();
      if (cycle % 20 == 0) {
        stdout.writeln('$cycle | ${_mb(ProcessInfo.currentRss)}');
      }
    }
    for (final image in images.values) {
      image.dispose();
    }
    stdout.writeln('peak RSS ${_mb(ProcessInfo.maxRss)} MB');
    expect(temp.listSync(recursive: true).whereType<File>(), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
