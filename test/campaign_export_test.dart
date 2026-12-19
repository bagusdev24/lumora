import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_export.dart';
import 'package:lumora/campaign/campaign_generator.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_queue.dart';
import 'package:lumora/campaign/campaign_store.dart';
import 'package:lumora/campaign/zip_writer.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_store.dart';

import 'design_gate_test.dart' show stripes;
import 'support/project_env.dart';

const _pid = '0123456789abcdef0123456789abcdef';

(int, int) _pngSize(File f) {
  final b = f.readAsBytesSync();
  final d = ByteData.sublistView(b);
  return (d.getUint32(16), d.getUint32(20));
}

/// Entries of a stored ZIP, read from its central directory, with CRCs
/// checked against the data.
Map<String, Uint8List> _readZip(File f) {
  final b = f.readAsBytesSync();
  final d = ByteData.sublistView(b);
  final end = b.length - 22;
  expect(d.getUint32(end, Endian.little), 0x06054b50);
  final count = d.getUint16(end + 10, Endian.little);
  var at = d.getUint32(end + 16, Endian.little);
  final out = <String, Uint8List>{};
  for (var i = 0; i < count; i++) {
    expect(d.getUint32(at, Endian.little), 0x02014b50);
    final crc = d.getUint32(at + 16, Endian.little);
    final size = d.getUint32(at + 20, Endian.little);
    final nameLength = d.getUint16(at + 28, Endian.little);
    final local = d.getUint32(at + 42, Endian.little);
    final name = utf8.decode(b.sublist(at + 46, at + 46 + nameLength));
    final dataAt = local + 30 + d.getUint16(local + 26, Endian.little);
    final data = Uint8List.sublistView(b, dataAt, dataAt + size);
    expect(crc32Update(0, data), crc, reason: name);
    out[name] = data;
    at += 46 + nameLength;
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TempProjects projects;
  late ProjectLibrary library;
  late CampaignStore campaigns;

  setUp(() async {
    projects = TempProjects();
    projects.root.createSync(recursive: true);
    library = ProjectLibrary.withStore(
      ProjectStore(projects.projectsRoot),
      exportsDir: projects.exportsDir,
    );
    await library.load();
    campaigns = CampaignStore(Directory('${projects.root.path}/campaigns'));
  });

  /// One product, three formats, generated through the real queue.
  Future<Campaign> generated() async {
    var c = await campaigns.create(CampaignBrief(name: 'Promo Akhir Tahun!'));
    final image = await campaigns
        .vault(c.id)
        .adoptBytes(base64Decode(await stripes(900, 1200)));
    final formats = [
      const CampaignFormat(DesignFormat.post),
      const CampaignFormat(DesignFormat.story),
      const CampaignFormat(DesignFormat.landscape),
    ];
    c = await campaigns.save(
      c.copyWith(
        products: [
          CampaignProduct(
            id: _pid,
            name: 'Kopi Susu / Aren',
            price: 25000,
            image: image,
          ),
        ],
        packs: ['launch'],
        formats: formats,
        items: [for (final f in formats) CampaignItem.plan(_pid, 'launch', f)],
      ),
    );
    final runner = CampaignRunner(
      c,
      save: campaigns.save,
      worker: CampaignGenerator(
        library: library,
        campaigns: campaigns,
        exportsDir: projects.exportsDir,
        language: 'id',
      ).call,
    );
    await runner.start();
    expect(runner.campaign.count(ItemState.done), 3);
    return runner.campaign;
  }

  Future<CampaignExportRun> run(
    Campaign c, {
    List<CampaignItem>? items,
    DesignExportSpec spec = const DesignExportSpec(),
    ExportCancel? cancel,
    ExportPlatform platform = const HostExportPlatform(),
  }) => exportCampaignDesigns(
    campaign: c,
    items: items ?? c.items,
    library: library,
    platform: platform,
    exportsDir: projects.exportsDir,
    spec: spec,
    cancel: cancel,
    now: DateTime(2026, 12, 19, 10, 30),
  );

  test(
    'vertical slice: one product, three formats, sequential PNG export',
    () async {
      final c = await generated();
      final result = await run(c);
      expect(result.failures, isEmpty);
      expect(result.outputs, hasLength(3));
      final sizes = {
        for (final o in result.outputs) o.archiveName: _pngSize(o.file),
      };
      expect(sizes, {
        'promo-akhir-tahun/square/kopi-susu-aren-launch-post.png': (1080, 1080),
        'promo-akhir-tahun/story/kopi-susu-aren-launch-story.png': (1080, 1920),
        'promo-akhir-tahun/banner/kopi-susu-aren-launch-landscape.png': (
          1920,
          1080,
        ),
      });
      for (final o in result.outputs) {
        expect(o.bytes, o.file.lengthSync());
        expect(o.file.path, startsWith(projects.exportsDir.path));
      }
      // No work files left behind.
      expect(
        result.folder
            .listSync(recursive: true)
            .map((e) => e.path.substring(result.folder.path.length)),
        unorderedEquals([
          '/square',
          '/square/kopi-susu-aren-launch-post.png',
          '/story',
          '/story/kopi-susu-aren-launch-story.png',
          '/banner',
          '/banner/kopi-susu-aren-launch-landscape.png',
        ]),
      );
    },
  );

  test('a second export never overwrites the first', () async {
    final c = await generated();
    final a = await run(c, items: [c.items.first]);
    final b = await run(c, items: [c.items.first]);
    expect(a.folder.path, isNot(b.folder.path));
    expect(a.outputs.single.file.existsSync(), isTrue);
    expect(b.outputs.single.file.existsSync(), isTrue);
  });

  test('one missing design fails alone; the rest export', () async {
    final c = await generated();
    await library.delete(c.items[1].project!);
    final result = await run(c);
    expect(result.outputs, hasLength(2));
    expect(result.failures, {c.items[1].id: 'missingDesign'});
  });

  test('cancelling keeps finished files and stops the rest', () async {
    final c = await generated();
    final cancel = ExportCancel();
    final result = await exportCampaignDesigns(
      campaign: c,
      items: c.items,
      library: library,
      platform: const HostExportPlatform(),
      exportsDir: projects.exportsDir,
      cancel: cancel,
      onProgress: (done, total) {
        if (done == 1) cancel.requested = true;
      },
    );
    expect(result.cancelled, isTrue);
    expect(result.outputs, hasLength(1));
    expect(result.outputs.single.file.existsSync(), isTrue);
  });

  test(
    'JPEG export reports the host as unsupported instead of faking it',
    () async {
      final c = await generated();
      final result = await run(
        c,
        items: [c.items.first],
        spec: const DesignExportSpec(format: ExportFormat.jpeg),
      );
      expect(result.outputs, isEmpty);
      expect(result.failures.values.single, 'unsupported');
    },
  );

  test('PNG keeps transparency', () async {
    final c = await generated();
    final id = c.items.first.project!;
    final project = await library.openDesign(id);
    await library.save(
      project.copyWith(design: project.design!.copyWith(transparent: true)),
    );
    final result = await run(c, items: [c.items.first]);
    final codec = await ui.instantiateImageCodec(
      result.outputs.single.file.readAsBytesSync(),
    );
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    // The top-left corner has no layer: fully transparent.
    expect(pixels.getUint8(3), 0);
    image.dispose();
  });

  group('zip', () {
    test('packages exports by format folder with valid entries', () async {
      final c = await generated();
      final result = await run(c);
      final zip = await zipCampaignExport(
        result,
        platform: const HostExportPlatform(),
      );
      expect(zip.path, endsWith('.zip'));
      final entries = _readZip(zip);
      expect(entries.keys.toSet(), {
        for (final o in result.outputs) o.archiveName,
      });
      for (final o in result.outputs) {
        expect(entries[o.archiveName], o.file.readAsBytesSync());
      }
      expect(File('${zip.path}.part').existsSync(), isFalse);
    });

    test('rejects unsafe entry names', () {
      for (final bad in [
        '../x.png',
        '/abs.png',
        r'a\b.png',
        'a/../b.png',
        '.hidden',
        '',
      ]) {
        expect(safeZipName(bad), isFalse, reason: bad);
      }
      expect(safeZipName('promo/square/a-b_c.1.png'), isTrue);
    });

    test('a cancelled archive leaves no partial file', () async {
      final dir = Directory('${projects.root.path}/z')..createSync();
      final file = File('${dir.path}/a.png')
        ..writeAsBytesSync(List.filled(10, 1));
      final target = File('${dir.path}/out.zip');
      await expectLater(
        writeStoredZip([('a.png', file)], target, cancelled: () => true),
        throwsA(isA<ZipRejected>()),
      );
      expect(target.existsSync(), isFalse);
      expect(File('${target.path}.part').existsSync(), isFalse);
    });

    test('not enough free storage is refused before writing', () async {
      final c = await generated();
      final result = await run(c);
      await expectLater(
        zipCampaignExport(
          result,
          platform: const HostExportPlatform(freeStorage: 1024),
        ),
        throwsA(
          isA<ExportPlatformException>().having(
            (e) => e.code,
            'code',
            'insufficientStorage',
          ),
        ),
      );
    });
  });

  test('safe slugs', () {
    expect(safeSlug('Promo Akhir Tahun!'), 'promo-akhir-tahun');
    expect(safeSlug('../../etc/passwd'), 'etc-passwd');
    expect(safeSlug('Kopi ☕ Susu'), 'kopi-susu');
    expect(safeSlug('☕☕'), 'design');
    expect(safeSlug('a' * 100).length, 40);
  });
}
