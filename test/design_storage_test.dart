// Phase 08C: file-backed Social images, schema 5, migration and ownership.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/brand_kit.dart';
import 'package:lumora/design/design_asset.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/design/design_autosave.dart';
import 'package:lumora/design/design_canvas.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/design/design_project.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/design/design_start.dart' show designFromImage;
import 'package:lumora/design/design_templates.dart' show logoSlot;
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/main.dart';
import 'package:material_ui/material_ui.dart' show FilledButton, TextField;
import 'package:lumora/media/media_import.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';

import 'design_gate_test.dart' show RawPlatform, stripes, withImage;
import 'support/fixture_picker.dart';
import 'support/guest_store.dart';
import 'support/project_env.dart';

class _Setup {
  _Setup() : projects = TempProjects() {
    projects.root.createSync(recursive: true);
  }
  final TempProjects projects;
  late final store = ProjectStore(projects.projectsRoot);
  late final library = ProjectLibrary.withStore(
    store,
    exportsDir: projects.exportsDir,
  );

  Future<File> source() =>
      File('test/fixtures/media/landscape.png')
          .copy('${projects.root.path}/in-${ProjectStore.newId()}.media');

  Future<Project> create(DesignDocument page, {Directory? assets}) async =>
      store.create(
        sourceFile: await source(),
        source: const ProjectSource(
          format: ImageFormat.png,
          width: 120,
          height: 80,
          byteSize: 1,
        ),
        title: 'Design',
        edit: EditState.initial,
        design: page,
        assets: assets,
      );

  File manifest(String id) => store.manifestFile(id);
  Map<String, Object?> json(String id) =>
      jsonDecode(manifest(id).readAsStringSync()) as Map<String, Object?>;
  AssetVault vault(String id) => AssetVault(store.projectDir(id));
  List<String> files(String id, String folder) {
    final dir = Directory('${store.projectDir(id).path}/$folder');
    return dir.existsSync()
        ? [for (final f in dir.listSync()) f.uri.pathSegments.last]
        : const [];
  }
}

Future<Uint8List> png(int width, int height) async =>
    base64Decode(await stripes(width, height));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('schema 5', () {
    test(
      'a page with image files is written and read back as schema 5',
      () async {
        final s = _Setup();
        final pending = AssetVault(s.store.pendingDir());
        final ref = await pending.adoptBytes(await png(300, 200));
        expect(ref, matches(RegExp(r'^[0-9a-f]{32}-300x200\.png$')));
        final project = await s.create(withImage(ref), assets: pending.home);
        final json = s.json(project.id);
        expect(json['schemaVersion'], designFileSchemaVersion);
        // No image bytes in the manifest.
        expect(s.manifest(project.id).lengthSync(), lessThan(4096));
        expect(s.files(project.id, assetsFolder), [ref]);
        expect(pending.home.existsSync(), isFalse);
        final read = await s.store.read(project.id);
        expect(read.design!.toJson(), withImage(ref).toJson());
      },
    );

    test('schema 3 and 4 manifests may not name image files', () async {
      final s = _Setup();
      final ref = '${ProjectStore.newId()}-10x10.png';
      final project = await s.create(DesignDocument.post());
      final json = s.json(project.id);
      json['schemaVersion'] = designExtendedSchemaVersion;
      (json['design'] as Map)['image'] = ref;
      s.manifest(project.id).writeAsStringSync(jsonEncode(json));
      expect(() => s.store.read(project.id), throwsFormatException);
    });

    test('a manifest is never published naming a missing file', () async {
      final s = _Setup();
      final project = await s.create(DesignDocument.post());
      final before = s.manifest(project.id).readAsStringSync();
      final ghost = '${ProjectStore.newId()}-10x10.png';
      await expectLater(
        s.store.save(project.copyWith(design: withImage(ghost))),
        throwsA(isA<FileSystemException>()),
      );
      expect(s.manifest(project.id).readAsStringSync(), before);
      await expectLater(
        s.create(withImage(ghost)),
        throwsA(isA<FileSystemException>()),
      );
      expect(s.projects.projectIds, [project.id]);
    });
  });

  group('migration', () {
    Future<(String, Project)> legacy(_Setup s, int edge) async {
      final embedded = await stripes(edge, edge);
      return (embedded, await s.create(withImage(embedded)));
    }

    for (final (schema, edge) in [(3, 64), (4, 1200)]) {
      test(
        'schema $schema images move to files on open, byte for byte',
        () async {
          final s = _Setup();
          final (embedded, project) = await legacy(s, edge);
          expect(s.json(project.id)['schemaVersion'], schema);
          await s.library.load();
          final opened = await upgradeDesign(
            s.library,
            await s.library.openDesign(project.id),
          );
          final ref = opened.design!.layers.single.asset!;
          expect(isAssetRef(ref), isTrue);
          expect(assetSize(ref), (edge, edge));
          expect(s.json(project.id)['schemaVersion'], designFileSchemaVersion);
          expect(
            s.manifest(project.id).readAsStringSync(),
            isNot(contains('iVBOR')),
          );
          // Same pixels as stored before: nothing is recovered or lost.
          expect(
            s.vault(project.id).file(ref).readAsBytesSync(),
            base64Decode(embedded),
          );
          // Opening again changes nothing.
          final again = await upgradeDesign(
            s.library,
            await s.library.openDesign(project.id),
          );
          expect(again.design!.layers.single.asset, ref);
          expect(s.files(project.id, assetsFolder), [ref]);
        },
      );
    }

    test('an interrupted upgrade leaves the old manifest, and a retry cleans up', () async {
      final s = _Setup();
      final (_, project) = await legacy(s, 64);
      final before = s.manifest(project.id).readAsStringSync();
      // Files were staged, then the app died before the manifest was replaced.
      await s
          .vault(project.id)
          .adoptAll((await s.store.read(project.id)).design!);
      expect(s.files(project.id, assetsFolder), hasLength(1));
      expect(s.manifest(project.id).readAsStringSync(), before);
      await s.library.load();
      expect(s.library.projects.single.outline!.embedded, isTrue);
      final opened = await upgradeDesign(
        s.library,
        await s.library.openDesign(project.id),
      );
      expect(s.files(project.id, assetsFolder), [
        opened.design!.layers.single.asset,
      ]);
    });

    test(
      'a failed upgrade changes nothing and the design still opens',
      () async {
        final s = _Setup();
        final (_, project) = await legacy(s, 64);
        final before = s.manifest(project.id).readAsStringSync();
        // A file where the folder belongs fails every write, like a full disk.
        File('${s.store.projectDir(project.id).path}/$assetsFolder')
            .writeAsStringSync('x');
        await s.library.load();
        final full = await s.library.openDesign(project.id);
        await expectLater(
          upgradeDesign(s.library, full),
          throwsA(isA<FileSystemException>()),
        );
        expect(s.manifest(project.id).readAsStringSync(), before);
        expect(
          (await s.store.read(project.id)).design!.toJson(),
          full.design!.toJson(),
        );
      },
    );
  });

  group('library', () {
    test('keeps outlines only and never decodes embedded images', () async {
      final s = _Setup();
      final (_, light) = (null, await s.create(DesignDocument.post()));
      final heavy = await s.create(withImage(await stripes(64, 64)));
      // A damaged image is only found when the design opens.
      final json = s.json(heavy.id);
      final layer = ((json['design'] as Map)['layers'] as List).single as Map;
      layer['asset'] = 'AAAA${layer['asset']}';
      s.manifest(heavy.id).writeAsStringSync(jsonEncode(json));
      await s.library.load();
      expect(s.library.projects, hasLength(2));
      for (final p in s.library.projects) {
        expect(p.design, isNull);
        expect(p.studio, ProjectStudio.social);
        expect((p.outline!.width, p.outline!.height), (1080, 1080));
      }
      expect(s.library.byId(heavy.id)!.outline!.embedded, isTrue);
      expect(s.library.byId(light.id)!.outline!.embedded, isFalse);
      expect(() => s.library.openDesign(heavy.id), throwsFormatException);
    });

    test('rename and export records leave the stored page untouched', () async {
      final s = _Setup();
      final project = await s.create(withImage(await stripes(64, 64)));
      await s.library.load();
      final design = jsonEncode(s.json(project.id)['design']);
      final listed = s.library.byId(project.id)!;
      expect(listed.toJson, throwsStateError);
      await s.library.rename(listed, 'Renamed');
      final json = s.json(project.id);
      expect(json['title'], 'Renamed');
      expect(json['schemaVersion'], 3);
      expect(jsonEncode(json['design']), design);
    });

    test('launch sweeps images of designs that were never saved', () async {
      final s = _Setup();
      final pending = AssetVault(s.store.pendingDir());
      await pending.adoptBytes(await png(10, 10));
      await s.create(DesignDocument.post());
      await s.library.load();
      expect(pending.home.existsSync(), isFalse);
    });
  });

  group('images', () {
    test('a transparent PNG keeps its alpha', () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final vault = AssetVault(temp);
      final original = File('test/fixtures/media/product_alpha.png');
      final ref = await vault.adoptFile(original);
      expect(vault.file(ref).readAsBytesSync(), original.readAsBytesSync());
      final image = await vault.decode(ref);
      final data = (await image.toByteData())!;
      expect(data.getUint8(3), 0);
      image.dispose();
    });

    test('limits, formats, links and names are checked', () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final vault = AssetVault(temp);
      Matcher rejected(String reason) => throwsA(
        isA<AssetRejected>().having((e) => e.reason, 'reason', reason),
      );
      await expectLater(
        vault.adoptBytes(Uint8List.fromList(utf8.encode('not an image'))),
        rejected('format'),
      );
      await expectLater(
        vault.adoptFile(File('test/fixtures/media/dimension_bomb.png')),
        rejected('dimensions'),
      );
      final huge = File('${temp.path}/huge.png');
      final raf = huge.openSync(mode: FileMode.write)
        ..setPositionSync(assetLimits.maxBytes + 1)
        ..writeByteSync(0);
      raf.closeSync();
      await expectLater(vault.adoptFile(huge), rejected('size'));
      for (final name in ['../x.png', 'a/b.png', '${'A' * 32}-1x1.png', 'x']) {
        expect(isAssetRef(name), isFalse, reason: name);
        expect(() => vault.file(name), throwsFormatException);
      }
      // Path-like names are not files, so they must be embedded PNGs: rejected.
      final traversal = withImage(base64Encode(await png(4, 4))).toJson()
        ..['image'] = '../../etc/passwd';
      expect(() => DesignDocument.fromJson(traversal), throwsFormatException);
      final ref = await vault.adoptBytes(await png(20, 20));
      final outside = File('${temp.path}/outside.png')
        ..writeAsBytesSync(await png(20, 20));
      vault.file(ref).deleteSync();
      Link(vault.file(ref).path).createSync(outside.path);
      await expectLater(vault.decode(ref), rejected('missing'));
      await expectLater(
        vault.adoptFile(File(vault.file(ref).path)),
        rejected('not a file'),
      );
    });

    test('missing and replaced originals are reported', () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final vault = AssetVault(temp);
      final ref = await vault.adoptBytes(await png(1500, 20));
      (await vault.preview(ref)).dispose();
      expect(vault.previewFile(ref).existsSync(), isTrue);
      vault.file(ref).writeAsBytesSync(await png(30, 30));
      await expectLater(
        vault.decode(ref),
        throwsA(isA<AssetRejected>().having((e) => e.reason, 'r', 'changed')),
      );
      vault.file(ref).writeAsBytesSync([1, 2, 3]);
      await expectLater(vault.decode(ref), throwsA(isA<AssetRejected>()));
      vault.file(ref).deleteSync();
      // A cached preview does not hide a missing original.
      await expectLater(vault.preview(ref), throwsA(isA<AssetRejected>()));
    });

    test(
      'previews are bounded, cached and rebuilt when missing or damaged',
      () async {
        final temp = Directory.systemTemp.createTempSync();
        addTearDown(() => temp.deleteSync(recursive: true));
        final vault = AssetVault(temp);
        final small = await vault.adoptBytes(await png(800, 600));
        final large = await vault.adoptBytes(await png(2400, 1600));
        final a = await vault.preview(small);
        expect((a.width, a.height), (800, 600));
        expect(vault.previewFile(small).existsSync(), isFalse);
        final b = await vault.preview(large);
        expect((b.width, b.height), (previewImageEdge, 683));
        a.dispose();
        b.dispose();
        expect(vault.previewFile(large).existsSync(), isTrue);
        vault.previewFile(large).writeAsBytesSync([0, 1, 2]);
        final c = await vault.preview(large);
        expect(c.width, previewImageEdge);
        c.dispose();
        vault.previewFile(large).deleteSync();
        final d = await vault.preview(large);
        d.dispose();
        expect(vault.previewFile(large).existsSync(), isTrue);
      },
    );

    test(
      'export decodes each image at the size it is drawn, from the original',
      () async {
        final projects = TempProjects();
        projects.root.createSync(recursive: true);
        final vault = AssetVault(Directory('${projects.root.path}/design'));
        final ref = await vault.adoptBytes(await png(2160, 2160));
        final page = withImage(ref, size: .5);
        expect(exportDecodeEdges(page, 1080, 1080), {ref: 542});
        // 2048 px drawn from 2160 stored, plus 2 px headroom.
        expect(exportDecodeEdges(page, 4096, 4096), {ref: 2050});
        expect(exportDecodeEdges(withImage(ref), 4096, 4096), {ref: 2160});
        // A full-page layer at the stored size shows every 1 px stripe.
        final full = withImage(ref);
        final platform = RawPlatform();
        final preview = await vault.preview(ref);
        final result = await exportDesign(
          DesignRenderer(full, null, {ref: preview}),
          File('unused'),
          projects.exportsDir,
          platform,
          spec: const DesignExportSpec(longEdge: 2160),
          vault: vault,
        );
        preview.dispose();
        expect((result.width, result.height), (2160, 2160));
        final row = 1080 * 2160 * 4;
        expect(platform.raw[row + 1000 * 4], lessThan(40));
        expect(platform.raw[row + 1001 * 4], greaterThan(215));
        // The export sheet shows the same estimate the preflight checks.
        expect(
          designExportBytes(full, const DesignExportSpec(longEdge: 2160)),
          // Decoded at its stored size: no second, larger copy.
          2160 * 2160 * 16 + 2160 * 2160 * 4,
        );
        expect(upscaledImages(full, 2160, 2160), 0);
        expect(upscaledImages(full, 4096, 4096), 1);
      },
    );
  });

  group('ownership', () {
    test('duplicates own their images; deleting one keeps the other', () async {
      final s = _Setup();
      final pending = AssetVault(s.store.pendingDir());
      final ref = await pending.adoptBytes(await png(40, 40));
      final original = await s.create(withImage(ref), assets: pending.home);
      await s.library.load();
      final copy = await s.library.duplicate(
        s.library.byId(original.id)!,
        'Copy',
      );
      expect(s.files(copy.id, assetsFolder), [ref]);
      await s.library.delete(original.id);
      expect(s.store.projectDir(original.id).existsSync(), isFalse);
      final image = await s.vault(copy.id).decode(ref);
      expect(image.width, 40);
      image.dispose();
    });

    test('a brand logo is copied into the design', () async {
      final s = _Setup();
      final logo = await stripes(32, 32);
      final kit = BrandKit(
        name: 'B',
        palette: const [0xff000000, 0xffffffff],
        primary: logo,
      );
      final vault = AssetVault(s.store.pendingDir());
      final ref = await vault.adopt(logo);
      expect(await vault.adopt(logo), ref, reason: 'one copy per session');
      final page = kit.apply(
        DesignDocument.post().add(
          DesignLayer(kind: LayerKind.shape, name: logoSlot),
        ),
        logo: ref,
      );
      expect(page.layers.last.asset, ref);
      expect(vault.file(ref).readAsBytesSync(), base64Decode(logo));
    });

    test('closing a design removes images only undo used', () async {
      final s = _Setup();
      // The library loads at launch, before any design session.
      await s.library.load();
      final pending = AssetVault(s.store.pendingDir());
      final kept = await pending.adoptBytes(await png(1200, 20));
      final dropped = await pending.adoptBytes(await png(1300, 20));
      for (final ref in [kept, dropped]) {
        (await pending.preview(ref)).dispose();
      }
      final media = await MediaImporter(FixturePicker('landscape.jpg'))
          .importImage(MediaSource.photoPicker);
      final saver = DesignAutosaver(
        library: s.library,
        media: media,
        initial: DesignDocument.post(),
        vault: pending,
      );
      addTearDown(saver.dispose);
      expect(await saver.flush(withImage(kept), createIfNeeded: true), isTrue);
      final id = saver.project!.id;
      expect(s.files(id, assetsFolder), unorderedEquals([kept, dropped]));
      await saver.end();
      expect(s.files(id, assetsFolder), [kept]);
      expect(s.files(id, previewsFolder), ['${kept.substring(0, 32)}.png']);
      await s.library.clearPreviews();
      expect(s.files(id, previewsFolder), isEmpty);
      expect(s.files(id, assetsFolder), [kept]);
      final usage = await s.store.usage();
      expect(usage.assets, greaterThan(0));
      expect(usage.previews, 0);
    });
  });

  testWidgets('a missing image is shown, explained and blocks export', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = _Setup();
    final before = await tester.runAsync(() async {
      final pending = AssetVault(s.store.pendingDir());
      final ref = await pending.adoptBytes(await png(40, 40));
      final project = await s.create(withImage(ref), assets: pending.home);
      s.vault(project.id).file(ref).deleteSync();
      return s.manifest(project.id).readAsStringSync();
    });
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        mediaPicker: FixturePicker('landscape.jpg'),
        projectEnvironment: s.projects.environment,
        exportPlatform: const HostExportPlatform(),
      ),
    );
    await settleIO(tester, find.text('Projects'));
    await tester.tap(find.text('Projects').last);
    await settleIO(tester, find.text('Design'));
    await tester.tap(find.text('Design').first);
    await settleIO(tester, find.byType(DesignCanvas));
    const notice =
        'An image in this design is missing or damaged. It shows as a gray '
        'box. Replace or delete it to save changes and export.';
    expect(find.text(notice), findsOneWidget);
    await tester.tap(find.byTooltip('Export'));
    await tester.pump();
    expect(find.text(notice), findsNWidgets(2));
    // Editing waits for the image instead of failing to save every time.
    // Let the snackbar leave the tool row.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text(notice), findsOneWidget);
    await tester.tap(find.text('Add text').last);
    await settleIO(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    // Past the autosave delay, with real IO allowed to finish.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 700));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
    }
    await tester.pump();
    expect(
      find.text('Could not complete this action. Try again.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    expect(s.manifest(s.projects.projectIds.single).readAsStringSync(), before);
  });

  group('review findings', () {
    test('a failed first save keeps the pending images', () async {
      final s = _Setup();
      final pending = AssetVault(s.store.pendingDir());
      final ref = await pending.adoptBytes(await png(40, 40));
      ProjectStore.failNextPublish = true;
      await expectLater(
        s.create(withImage(ref), assets: pending.home),
        throwsA(isA<FileSystemException>()),
      );
      expect(pending.file(ref).existsSync(), isTrue);
      expect(s.projects.projectIds, isEmpty);
      // The retry succeeds with the same files.
      final project = await s.create(withImage(ref), assets: pending.home);
      expect(s.files(project.id, assetsFolder), [ref]);
    });

    test('an image added during the first save lands in the project', () async {
      final s = _Setup();
      await s.library.load();
      final pending = AssetVault(s.store.pendingDir());
      final first = await pending.adoptBytes(await png(40, 40));
      final second = await png(50, 50);
      final media = await MediaImporter(FixturePicker('landscape.jpg'))
          .importImage(MediaSource.photoPicker);
      final saving = saveDesign(
        s.library,
        media,
        null,
        withImage(first),
        vault: pending,
      );
      final ref = await pending.adoptBytes(second);
      final project = await saving;
      expect(s.files(project.id, assetsFolder), unorderedEquals([first, ref]));
      expect(pending.file(ref).existsSync(), isTrue);
      await media.release();
    });

    test('an oversized transfer is kept smaller only when confirmed', () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final big = File('${temp.path}/big.png')
        ..writeAsBytesSync(await png(6000, 5000));
      final vault = AssetVault(Directory('${temp.path}/design'));
      (int, int, int, int)? asked;
      expect(
        await designFromImage(
          big,
          vault,
          confirmReduced: (a, b, c, d) async {
            asked = (a, b, c, d);
            return false;
          },
        ),
        isNull,
      );
      expect(asked!.$1, 6000);
      expect(
        asked!.$3 * asked!.$4,
        lessThanOrEqualTo(assetLimits.maxPngPixels),
      );
      final page = await designFromImage(
        big,
        vault,
        confirmReduced: (_, _, _, _) async => true,
      );
      final ref = page!.layers.single.asset!;
      expect(assetSize(ref), (asked!.$3, asked!.$4));
      expect(
        big.lengthSync(),
        greaterThan(0),
        reason: 'the export is untouched',
      );
    });

    test('only images that cannot scale while decoding count in full', () {
      final id = '0' * 32;
      DesignDocument page(String ext) =>
          withImage('$id-6000x6000.$ext', size: .1);
      const spec = DesignExportSpec();
      final png = designExportBytes(page('png'), spec);
      final jpg = designExportBytes(page('jpg'), spec);
      expect(png - jpg, 6000 * 6000 * 4);
      // Decoded at stored size: the image itself is the only copy.
      expect(
        designExportBytes(withImage('$id-500x500.png'), spec),
        1080 * 1080 * 16 + 500 * 500 * 4,
      );
    });
  });
}
