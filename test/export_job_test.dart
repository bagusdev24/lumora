import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_job.dart';
import 'package:lumora/export/export_pipeline.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/workspace/image_geometry.dart';

class _FailingEncoder extends HostExportPlatform {
  const _FailingEncoder();

  @override
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required ExportFormat format,
    required int quality,
    required String outputPath,
  }) async {
    await File(outputPath).writeAsString('partial');
    throw const ExportPlatformException('encodeFailed');
  }
}

/// A platform whose resource query is unavailable, as when the channel is
/// missing or the system call fails.
class _NoResources extends HostExportPlatform {
  const _NoResources();

  @override
  Future<DeviceResources> resources() async =>
      throw const ExportPlatformException('unavailable');
}

Future<RgbaBuffer> _decode(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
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

List<String> _pngChunks(Uint8List bytes) {
  final chunks = <String>[];
  var i = 8;
  while (i + 8 <= bytes.length) {
    final length = ByteData.sublistView(bytes, i, i + 4).getUint32(0);
    chunks.add(String.fromCharCodes(bytes.sublist(i + 4, i + 8)));
    i += 12 + length;
  }
  return chunks;
}

void main() {
  late Directory exports;
  final recipe = RenderRecipe(
    manual: Adjustments.neutral
        .withValue(Adjustment.exposure, 0.4)
        .withValue(Adjustment.vignette, -40),
  );

  setUp(() => exports = Directory.systemTemp.createTempSync('lumora_exports'));
  tearDown(() => exports.deleteSync(recursive: true));

  ExportJob job(
    String fixture, {
    ui.Size size = const ui.Size(120, 80),
    ImageGeometry geometry = ImageGeometry.identity,
    ExportSettings settings = const ExportSettings(format: ExportFormat.png),
    ExportPlatform platform = const HostExportPlatform(),
    String name = 'Glacier.png',
  }) => ExportJob(
    source: File('test/fixtures/media/$fixture'),
    sourceSize: size,
    geometry: geometry,
    recipe: recipe,
    settings: settings,
    fileName: name,
    exportsDir: exports,
    platform: platform,
  );

  List<String> leftovers() => exports
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .toList();

  testWidgets('PNG export uses original pixels and matches the pipeline', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final export = job('landscape.png');
      await export.run();
      expect(export.stage, ExportStage.completed);
      final result = export.result!;
      expect((result.width, result.height), (120, 80));
      expect(result.fileName, 'Glacier.png');
      expect(result.byteSize, await result.file.length());

      final source = await _decode(File('test/fixtures/media/landscape.png'));
      final expected = renderExport(
        source,
        export.plan,
        ImageGeometry.identity,
        recipe,
        const ExportSettings(format: ExportFormat.png),
      );
      final actual = await _decode(result.file);
      expect(actual.pixels, expected.pixels);
      expect(leftovers(), ['Glacier.png']);
    });
  });

  testWidgets('an unavailable resource query does not fail the export', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final export = job('landscape.png', platform: const _NoResources());
      await export.run();
      expect(export.stage, ExportStage.completed);
      expect(leftovers(), ['Glacier.png']);
    });
  });

  testWidgets('exports contain no metadata chunks', (tester) async {
    await tester.runAsync(() async {
      final export = job('orientation_6.jpg', size: const ui.Size(80, 120));
      await export.run();
      final chunks = _pngChunks(await export.result!.file.readAsBytes());
      expect(chunks.first, 'IHDR');
      expect(chunks.last, 'IEND');
      for (final private in ['eXIf', 'tEXt', 'iTXt', 'zTXt', 'tIME']) {
        expect(chunks, isNot(contains(private)));
      }
    });
  });

  testWidgets('EXIF orientation, rotation, and crop set the output size', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const size = ui.Size(80, 120);
      final oriented = job('orientation_6.jpg', size: size);
      await oriented.run();
      expect((oriented.result!.width, oriented.result!.height), (80, 120));

      final geometry = ImageGeometry.identity.rotateClockwise().withCrop(
        const ui.Rect.fromLTRB(0, 0, 0.5, 1),
        size,
      );
      final rotated = job(
        'orientation_6.jpg',
        size: size,
        geometry: geometry,
        name: 'Rotated.png',
      );
      await rotated.run();
      expect((rotated.result!.width, rotated.result!.height), (60, 80));
    });
  });

  testWidgets('a mismatched source is refused instead of misrendered', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final export = job('landscape.png', size: const ui.Size(80, 120));
      await export.run();
      expect(export.failure, ExportFailure.decodeFailed);
    });
  });

  testWidgets('cancelling while rendering leaves no files', (tester) async {
    await tester.runAsync(() async {
      final export = job(
        'landscape.jpg',
        settings: const ExportSettings(
          format: ExportFormat.png,
          social: SocialPreset.marketplace,
        ),
      );
      export.addListener(() {
        if (export.stage == ExportStage.rendering) export.cancel();
      });
      await export.run();
      expect(export.stage, ExportStage.cancelled);
      expect(export.result, isNull);
      expect(leftovers(), isEmpty);
    });
  });

  testWidgets('unsupported encoders fail honestly and clean up', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final export = job(
        'landscape.jpg',
        settings: const ExportSettings(),
        name: 'Glacier.jpg',
      );
      await export.run();
      expect(export.stage, ExportStage.failed);
      expect(export.failure, ExportFailure.unsupportedFormat);
      expect(leftovers(), isEmpty);
    });
  });

  testWidgets('encoder failures remove the partial file', (tester) async {
    await tester.runAsync(() async {
      final export = job('landscape.png', platform: const _FailingEncoder());
      await export.run();
      expect(export.failure, ExportFailure.encodeFailed);
      expect(leftovers(), isEmpty);
    });
  });

  testWidgets('insufficient storage stops before writing', (tester) async {
    await tester.runAsync(() async {
      final export = job(
        'landscape.png',
        platform: const HostExportPlatform(freeStorage: 1024),
      );
      await export.run();
      expect(export.failure, ExportFailure.insufficientStorage);
      expect(export.stage, ExportStage.failed);
      expect(leftovers(), isEmpty);
    });
  });

  testWidgets('a missing source fails without output', (tester) async {
    await tester.runAsync(() async {
      final export = job('does_not_exist.png');
      await export.run();
      expect(export.failure, ExportFailure.missingSource);
    });
  });

  testWidgets('repeated names never overwrite earlier exports', (tester) async {
    await tester.runAsync(() async {
      await job('landscape.png').run();
      final second = job('landscape.png');
      await second.run();
      expect(second.result!.fileName, 'Glacier (2).png');
    });
  });

  test('sweeping removes work files and stale exports only', () async {
    final work = Directory('${exports.path}/.work')..createSync();
    File('${work.path}/1.rgba').writeAsStringSync('raw');
    final old = File('${exports.path}/old.png')..writeAsStringSync('old');
    old.setLastModifiedSync(DateTime.now().subtract(const Duration(days: 3)));
    final fresh = File('${exports.path}/fresh.png')..writeAsStringSync('new');
    await sweepExports(exports);
    expect(work.existsSync(), isFalse);
    expect(old.existsSync(), isFalse);
    expect(fresh.existsSync(), isTrue);
    expect(await exportsUsage(exports), 3);
    await clearExports(exports);
    expect(exports.existsSync(), isFalse);
    exports.createSync();
  });
}
