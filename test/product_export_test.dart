import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_job.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_composition.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_render.dart';
import 'package:lumora/product/product_segmentation.dart';

const _fixture = 'test/fixtures/media/product_alpha.png';

Future<RgbaBuffer> _decode(File file, {int? width, int? height}) async {
  final codec = await ui.instantiateImageCodec(
    await file.readAsBytes(),
    targetWidth: width,
    targetHeight: height,
  );
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  final buffer = RgbaBuffer(
    image.width,
    image.height,
    Uint8List.sublistView(data!),
  );
  image.dispose();
  return buffer;
}

void _expectSameImage(RgbaBuffer actual, RgbaBuffer expected) {
  expect((actual.width, actual.height), (expected.width, expected.height));
  for (var i = 0; i < actual.pixels.length; i += 4) {
    final alpha = expected.pixels[i + 3];
    expect(actual.pixels[i + 3], alpha, reason: 'alpha at ${i ~/ 4}');
    if (alpha == 0) continue;
    // Premultiplied encoding rounds colors of partly transparent pixels.
    final tolerance = alpha == 255 ? 0 : (255 / alpha).ceil();
    for (var c = 0; c < 3; c++) {
      expect(
        (actual.pixels[i + c] - expected.pixels[i + c]).abs(),
        lessThanOrEqualTo(tolerance),
        reason: 'channel $c at ${i ~/ 4}',
      );
    }
  }
}

void main() {
  late Directory exports;
  setUp(() => exports = Directory.systemTemp.createTempSync('lumora_pexport'));
  tearDown(() => exports.deleteSync(recursive: true));

  final mask = MaskDocument(initialCoverage()).apply(
    MaskStroke(
      mode: MaskBrushMode.erase,
      points: const [MaskPoint(0.3, 0.3), MaskPoint(0.45, 0.4)],
      radius: 0.08,
      hardness: 0.5,
    ),
  );

  ExportJob job(
    ProductEdit edit, {
    ExportFormat format = ExportFormat.png,
    int? longEdge,
    File? background,
  }) => ExportJob.product(
    source: File(_fixture),
    sourceSize: const ui.Size(64, 48),
    product: ProductRenderSpec(
      edit: edit,
      mask: mask,
      backgroundFile: background,
      longEdge: longEdge,
    ),
    format: format,
    quality: 90,
    fileName: 'Product.png',
    exportsDir: exports,
    platform: const HostExportPlatform(),
  );

  testWidgets('a transparent PNG export keeps source and mask alpha', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final before = File(_fixture).readAsBytesSync();
      final edit = ProductEdit.initial.copyWith(
        canvasWidth: 128,
        canvasHeight: 96,
        transform: const ProductTransform(scale: 0.5),
      );
      final export = job(edit);
      await export.run();
      expect(export.stage, ExportStage.completed);
      final result = export.result!;
      expect((result.width, result.height), (128, 96));
      final actual = await _decode(result.file);
      final source = await _decode(File(_fixture));
      _expectSameImage(
        actual,
        renderProduct(
          foreground: source,
          mask: mask,
          edit: edit,
          canvasWidth: 128,
          canvasHeight: 96,
        ),
      );
      expect(actual.pixels[3], 0, reason: 'transparent canvas corner');
      final ring = actual.pixels[(48 * 128 + 64 + 16) * 4 + 3];
      expect(ring, inInclusiveRange(120, 136), reason: 'ring stays 50%');
      expect(File(_fixture).readAsBytesSync(), before);
    });
  });

  testWidgets('a larger long edge renders from source pixels, not a preview', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final edit = ProductEdit.initial.copyWith(
        canvasWidth: 64,
        canvasHeight: 64,
        background: const ProductBackgroundSpec.solid(0xFFEAF6FF),
        transform: const ProductTransform(scale: 1),
      );
      final export = job(edit, longEdge: 256);
      await export.run();
      expect(export.stage, ExportStage.completed);
      expect((export.result!.width, export.result!.height), (256, 256));
      final actual = await _decode(export.result!.file);
      final source = await _decode(File(_fixture));
      _expectSameImage(
        actual,
        renderProduct(
          foreground: source,
          mask: mask,
          edit: edit,
          canvasWidth: 256,
          canvasHeight: 256,
        ),
      );
    });
  });

  testWidgets('an imported background image is decoded and composed', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final background = File('test/fixtures/media/landscape.png');
      final edit = ProductEdit.initial.copyWith(
        canvasWidth: 120,
        canvasHeight: 80,
        background: ProductBackgroundSpec.image('background-${'0' * 32}.media'),
      );
      final export = job(edit, background: background);
      await export.run();
      expect(export.stage, ExportStage.completed);
      final actual = await _decode(export.result!.file);
      final expected = renderProduct(
        foreground: await _decode(File(_fixture)),
        mask: mask,
        edit: edit,
        canvasWidth: 120,
        canvasHeight: 80,
        backgroundImage: await _decode(background),
      );
      _expectSameImage(actual, expected);
      expect(actual.pixels[3], 255, reason: 'image background is opaque');
    });
  });

  test('white JPEG matte preserves partial edge color before encoding', () {
    final out = renderProductExport(
      foreground: RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 128])),
      mask: MaskDocument(initialCoverage()),
      edit: ProductEdit.initial.copyWith(
        canvasWidth: 1,
        canvasHeight: 1,
        transform: const ProductTransform(),
      ),
      canvasWidth: 1,
      canvasHeight: 1,
      format: ExportFormat.jpeg,
      flattenArgb: 0xFFFFFFFF,
    );
    expect(out.pixels, [255, 127, 127, 255]);
  });

  test('JPEG output flattens transparency onto the chosen color', () {
    final source = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 128]));
    final edit = ProductEdit.initial.copyWith(
      canvasWidth: 64,
      canvasHeight: 64,
      transform: const ProductTransform(scale: 0.25),
    );
    final canvas = renderProductExport(
      foreground: source,
      mask: MaskDocument(initialCoverage()),
      edit: edit,
      canvasWidth: 2,
      canvasHeight: 2,
      format: ExportFormat.jpeg,
      flattenArgb: 0xFF000000,
    );
    for (var i = 0; i < 4; i++) {
      expect(canvas.pixels[i * 4 + 3], 255);
    }
    expect(canvas.pixels.sublist(0, 3), [0, 0, 0]);
  });
}
