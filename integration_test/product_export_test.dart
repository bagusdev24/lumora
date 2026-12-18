// App-private Android encoder checks. No picker, gallery or share calls.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_job.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/product/product_composition.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_render.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/projects/project_library.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android product PNG alpha and JPEG mattes survive encoding', (
    tester,
  ) async {
    expect(Platform.isAndroid, isTrue);
    final env = await ProjectEnvironment.resolve();
    await env.exportsDir.create(recursive: true);
    final dir = await env.exportsDir.createTemp('qa_product_');
    addTearDown(() async {
      await dir.delete(recursive: true);
    });
    final bytes = base64Decode(_fixture);
    final source = await File('${dir.path}/source.png').writeAsBytes(bytes);
    final edit = ProductEdit.initial.copyWith(
      canvasWidth: 128,
      canvasHeight: 96,
      transform: const ProductTransform(scale: 0.5),
    );
    final mask = MaskDocument(initialCoverage()).apply(
      MaskStroke(
        mode: MaskBrushMode.erase,
        points: const [MaskPoint(0.35, 0.5)],
        radius: 0.08,
        hardness: 0.5,
      ),
    );
    for (final (format, matte, name) in [
      (ExportFormat.png, 0xffffffff, 'alpha.png'),
      (ExportFormat.jpeg, 0xffffffff, 'white.jpg'),
      (ExportFormat.jpeg, 0xff000000, 'black.jpg'),
    ]) {
      final job = ExportJob.product(
        source: source,
        sourceSize: const ui.Size(64, 48),
        product: ProductRenderSpec(edit: edit, mask: mask, flattenArgb: matte),
        format: format,
        quality: 98,
        fileName: name,
        exportsDir: dir,
        platform: const AndroidExportPlatform(),
      );
      final timer = Stopwatch()..start();
      await job.run();
      expect(job.stage, ExportStage.completed, reason: name);
      // ignore: avoid_print
      print('QA: product $name ${timer.elapsedMilliseconds} ms');
      final encoded = await job.result!.file.readAsBytes();
      final png = format == ExportFormat.png;
      expect(encoded.take(2), png ? [137, 80] : [255, 216]);
      expect(latin1.decode(encoded), isNot(contains('Exif\x00\x00')));
      final codec = await ui.instantiateImageCodec(encoded);
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          expect((image.width, image.height), (128, 96));
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          ))!;
          int pixel(int x, int y, int channel) =>
              data.getUint8((128 * y + x) * 4 + channel);
          expect(pixel(64, 48, 0), closeTo(210, 12));
          expect(pixel(64, 48, 2), closeTo(64, 12));
          if (png) {
            expect(pixel(0, 0, 3), 0);
            expect(pixel(54, 48, 3), 0);
            expect(pixel(64, 48, 3), 255);
            expect(pixel(80, 48, 3), closeTo(128, 2));
          } else {
            for (var c = 0; c < 3; c++) {
              expect(pixel(4, 4, c), closeTo(matte & 255, 3));
            }
            expect(pixel(80, 48, 3), 255);
          }
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
      expect(await source.readAsBytes(), bytes);
      expect(Directory('${dir.path}/.work').listSync(), isEmpty);
    }
  });
}

// test/fixtures/media/product_alpha.png SHA-256 21d62b3f2ab35790fce7a9e88c7f3e5c9a19aa2e73575b7615d318724c4a5fad
const _fixture =
    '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';
