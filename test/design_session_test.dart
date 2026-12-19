import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_autosave.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/design/design_start.dart';
import 'package:lumora/design/template_store.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/media/media_import.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_store.dart';

import 'support/fixture_picker.dart';
import 'support/project_env.dart';

/// Records the encode request and writes the raw bytes through unchanged.
class RecordingPlatform extends HostExportPlatform {
  ExportFormat? format;
  int? quality;
  List<int> firstPixel = const [];

  @override
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required ExportFormat format,
    required int quality,
    required String outputPath,
  }) async {
    this.format = format;
    this.quality = quality;
    final raw = await File(rawPath).readAsBytes();
    expect(raw.length, width * height * 4);
    firstPixel = raw.sublist(0, 4);
    await File(outputPath).writeAsBytes(raw);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DesignDocument clear() => DesignDocument(
    format: DesignFormat.post,
    background: 0xff000000,
    transparent: true,
    layers: const [],
  );

  test(
    'transparent page exports alpha as PNG and a white matte as JPEG',
    () async {
      final projects = TempProjects();
      final platform = RecordingPlatform();
      final source = File('test/fixtures/media/landscape.png');
      final renderer = DesignRenderer(clear(), null, {});
      await exportDesign(renderer, source, projects.exportsDir, platform);
      expect(platform.firstPixel, [0, 0, 0, 0]);
      final jpeg = await exportDesign(
        renderer,
        source,
        projects.exportsDir,
        platform,
        spec: const DesignExportSpec(
          format: ExportFormat.jpeg,
          quality: 70,
          longEdge: 720,
        ),
      );
      expect(platform.firstPixel, [255, 255, 255, 255]);
      expect((platform.format, platform.quality), (ExportFormat.jpeg, 70));
      expect((jpeg.width, jpeg.height), (720, 720));
      expect(jpeg.file.path, endsWith('.jpg'));
    },
  );

  test('cancelled or oversized exports leave no files', () async {
    final projects = TempProjects();
    final source = File('test/fixtures/media/landscape.png');
    final renderer = DesignRenderer(clear(), null, {});
    await expectLater(
      exportDesign(
        renderer,
        source,
        projects.exportsDir,
        const HostExportPlatform(),
        cancel: ExportCancel()..requested = true,
      ),
      throwsA(isA<ExportPlatformException>()),
    );
    expect(
      projects.exportsDir.listSync(recursive: true).whereType<File>(),
      isEmpty,
    );
  });

  test(
    'concurrent first saves create one project with the newest page',
    () async {
      final projects = TempProjects();
      final env = await projects.environment();
      final library = ProjectLibrary.withStore(
        ProjectStore(env.projectsRoot),
        exportsDir: env.exportsDir,
      );
      await library.load();
      final picker = FixturePicker('landscape.jpg');
      final media = await MediaImporter(picker)
          .importImage(MediaSource.photoPicker);
      final first = DesignDocument.post();
      final saver = DesignAutosaver(
        library: library,
        media: media,
        initial: first,
      );
      addTearDown(saver.dispose);
      final second = first.copyWith(background: 0xff112233);
      final one = saver.flush(first, createIfNeeded: true);
      final two = saver.flush(second);
      expect(await one, isTrue);
      expect(await two, isTrue);
      expect(projects.projectIds, hasLength(1));
      final store = ProjectStore(env.projectsRoot);
      var scan = await store.loadAll();
      expect(
        (await store.read(scan.projects.single.id)).design!.background,
        0xff112233,
      );
      expect(scan.editing, hasLength(1));
      await saver.end();
      scan = await store.loadAll();
      expect(scan.editing, isEmpty);
    },
  );

  test('a change made while the thumbnail renders is still written', () async {
    final projects = TempProjects();
    final env = await projects.environment();
    final library = ProjectLibrary.withStore(
      ProjectStore(env.projectsRoot),
      exportsDir: env.exportsDir,
    );
    await library.load();
    final picker = FixturePicker('landscape.jpg');
    final media = await MediaImporter(picker)
        .importImage(MediaSource.photoPicker);
    final first = DesignDocument.post();
    final rendering = Completer<void>(), release = Completer<Uint8List>();
    final saver = DesignAutosaver(
      library: library,
      media: media,
      initial: first,
      thumbnail: (_) {
        if (!rendering.isCompleted) rendering.complete();
        return release.future;
      },
    );
    addTearDown(saver.dispose);
    final one = saver.flush(first, createIfNeeded: true);
    await rendering.future;
    final two = saver.flush(first.copyWith(background: 0xff445566));
    release.complete(Uint8List.fromList([1]));
    await one;
    await two;
    final store = ProjectStore(env.projectsRoot);
    final scan = await store.loadAll();
    expect(
      (await store.read(scan.projects.single.id)).design!.background,
      0xff445566,
    );
  });

  test(
    'another studio image becomes a self-contained transparent layer',
    () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final copy = await File('test/fixtures/media/product_alpha.png')
          .copy('${temp.path}/cutout.png');
      final vault = AssetVault(Directory('${temp.path}/design'));
      final doc = (await designFromImage(copy, vault))!;
      // The design owns the original bytes, not a re-encoded copy.
      expect(
        vault.file(doc.layers.single.asset!).readAsBytesSync(),
        copy.readAsBytesSync(),
      );
      await copy.delete();
      final image = await DesignRenderer(
        doc.copyWith(transparent: true),
        null,
        {
          doc.layers.single.asset!: await (() async {
            final codec = await ui.instantiateImageCodec(
              (await File('test/fixtures/media/product_alpha.png')
                  .readAsBytes()),
            );
            return (await codec.getNextFrame()).image;
          })(),
        },
      ).render(200);
      final data = (await image.toByteData())!;
      expect(data.getUint32(0) & 0xff, 0);
      image.dispose();
      expect(doc.layers.single.kind, LayerKind.asset);
    },
  );

  test('template favorites and recents persist and tolerate damage', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}/templates.json');
    final store = TemplateStore(file);
    await store.toggle('quote');
    await store.used('quote');
    await store.used('travel');
    final again = TemplateStore(file);
    await again.load();
    expect(again.favorites, {'quote'});
    expect(again.recents, ['travel', 'quote']);
    file.writeAsStringSync('{broken');
    final damaged = TemplateStore(file);
    await damaged.load();
    expect(damaged.favorites, isEmpty);
  });
}
