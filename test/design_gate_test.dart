import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_asset.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';

import 'support/project_env.dart';

/// Vertical one pixel black and white stripes: any downscale turns them gray.
Future<String> stripes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xffffffff), ui.BlendMode.src);
  for (var x = 0; x < width; x += 2) {
    canvas.drawRect(
      ui.Rect.fromLTWH(x.toDouble(), 0, 1, height.toDouble()),
      ui.Paint()..color = const ui.Color(0xff000000),
    );
  }
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return base64Encode(data!.buffer.asUint8List());
}

class RawPlatform extends HostExportPlatform {
  RawPlatform({this.available});
  final int? available;
  Uint8List raw = Uint8List(0);

  @override
  Future<DeviceResources> resources() async =>
      DeviceResources(availableMemory: available, freeStorage: null);

  @override
  Future<void> encode({
    required String rawPath,
    required int width,
    required int height,
    required format,
    required int quality,
    required String outputPath,
  }) async {
    raw = await File(rawPath).readAsBytes();
    await File(outputPath).writeAsBytes([1]);
  }
}

DesignDocument withImage(String asset, {double size = 1}) => DesignDocument(
  format: DesignFormat.post,
  background: 0xffffffff,
  layers: [
    DesignLayer(kind: LayerKind.asset, asset: asset, width: size, height: size),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('schema', () {
    test('text with line breaks needs schema 4', () {
      final page = DesignDocument.post().add(
        DesignLayer(kind: LayerKind.text, text: 'one\ntwo'),
      );
      expect(page.extended, isTrue);
    });

    test('an image the first release cannot decode needs schema 4', () async {
      expect(withImage(await stripes(1200, 16)).extended, isTrue);
      expect(withImage(await stripes(64, 64)).extended, isFalse);
    });

    test(
      'newer and damaged manifests are reported and left untouched',
      () async {
        final projects = TempProjects();
        final store = ProjectStore(projects.projectsRoot);
        projects.root.createSync(recursive: true);
        Future<Project> make(DesignDocument design) async {
          final source = await File('test/fixtures/media/landscape.jpg')
              .copy('${projects.root.path}/in.media');
          return store.create(
            sourceFile: source,
            source: const ProjectSource(
              format: ImageFormat.jpeg,
              width: 640,
              height: 480,
              byteSize: 1,
            ),
            title: 'P',
            edit: EditState.initial,
            design: design,
          );
        }

        final legacy = await make(DesignDocument.post());
        final current = await make(
          DesignDocument.post().copyWith(transparent: true),
        );
        final newer = await make(DesignDocument.post());
        final damaged = await make(DesignDocument.post());
        File manifest(Project p) =>
            File('${projects.projectsRoot.path}/${p.id}/project.json');
        void rewrite(Project p, void Function(Map<String, Object?>) edit) {
          final json = jsonDecode(
            manifest(p).readAsStringSync(),
          ) as Map<String, Object?>;
          edit(json);
          manifest(p).writeAsStringSync(jsonEncode(json));
        }

        rewrite(newer, (j) => j['schemaVersion'] = projectSchemaVersion + 1);
        rewrite(damaged, (j) => (j['design'] as Map)['format'] = 'hologram');
        final before = {
          for (final p in [legacy, current, newer, damaged])
            p.id: manifest(p).readAsStringSync(),
        };
        final scan = await store.loadAll();
        expect(scan.projects.map((p) => p.id), {legacy.id, current.id});
        expect(
          {for (final d in scan.damaged) d.id: d.reason},
          {
            newer.id: ProjectDamage.newerVersion,
            damaged.id: ProjectDamage.invalid,
          },
        );
        for (final entry in before.entries) {
          expect(
            File('${projects.projectsRoot.path}/${entry.key}/project.json')
                .readAsStringSync(),
            entry.value,
          );
        }
        expect(jsonDecode(before[legacy.id]!)['schemaVersion'], 3);
        expect(jsonDecode(before[current.id]!)['schemaVersion'], 4);
      },
    );
  });

  group('resolution and memory', () {
    test('a photo is stored as its original file', () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final photo = File('${temp.path}/photo.png')
        ..writeAsBytesSync(base64Decode(await stripes(2400, 1600)));
      final vault = AssetVault(temp);
      final ref = await vault.adoptFile(photo);
      expect(vault.file(ref).readAsBytesSync(), photo.readAsBytesSync());
      final image = await vault.decode(ref);
      expect(assetSize(ref), (image.width, image.height));
      expect((image.width, image.height), (2400, 1600));
      image.dispose();
    });

    test('export decodes full layer pixels, not the editor preview', () async {
      final projects = TempProjects();
      final data = await stripes(1080, 1080);
      final preview = await DesignAsset.decode(data, maxEdge: 64);
      expect(preview.width, 64);
      final platform = RawPlatform();
      await exportDesign(
        DesignRenderer(withImage(data), null, {data: preview}),
        File('unused'),
        projects.exportsDir,
        platform,
      );
      preview.dispose();
      final row = 540 * 1080 * 4;
      expect(platform.raw[row + 500 * 4], lessThan(40));
      expect(platform.raw[row + 501 * 4], greaterThan(215));
    });

    test('decoded layer images count against the memory budget', () async {
      final projects = TempProjects();
      // Twelve full-page images, each decoded at about 1080 px for export.
      final page = DesignDocument(
        format: DesignFormat.post,
        background: 0xffffffff,
        layers: [
          for (var i = 0; i < 12; i++)
            DesignLayer(
              kind: LayerKind.asset,
              asset: await stripes(2048, 2048 - i * 8),
              width: 1,
              height: 1,
            ),
        ],
      );
      expect(
        exportDecodeEdges(page, 1080, 1080).values,
        everyElement(lessThanOrEqualTo(1082)),
      );
      // Half of this budget is 64 MiB: the canvas fits, the images do not.
      await expectLater(
        exportDesign(
          DesignRenderer(page, null, const {}),
          File('unused'),
          projects.exportsDir,
          RawPlatform(available: 128 * 1024 * 1024),
        ),
        throwsA(
          isA<ExportPlatformException>().having(
            (e) => e.code,
            'code',
            'insufficientMemory',
          ),
        ),
      );
    });

    test('images drawn larger than their pixels are counted', () async {
      final page = withImage(await stripes(500, 500), size: .5);
      // 540 canvas pixels from 500 source pixels is within tolerance.
      expect(upscaledImages(page, 1080, 1080), 0);
      expect(upscaledImages(page, 2048, 2048), 1);
      final background = DesignDocument(
        format: DesignFormat.post,
        background: 0xffffffff,
        image: await stripes(400, 400),
        layers: [DesignLayer(kind: LayerKind.photo)],
      );
      expect(upscaledImages(background, 1080, 1080), 1);
      expect(
        upscaledImages(background, 1080, 1080, photo: const ui.Size(800, 800)),
        2,
      );
    });
  });
}
