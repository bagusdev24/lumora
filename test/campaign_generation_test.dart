import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_generator.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_plan.dart';
import 'package:lumora/campaign/campaign_queue.dart';
import 'package:lumora/campaign/campaign_store.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';

import 'design_gate_test.dart' show stripes;
import 'support/project_env.dart';

const _pid = '0123456789abcdef0123456789abcdef';

Campaign _campaign(int outputs) {
  final now = DateTime.utc(2026, 12, 19);
  final formats = [
    for (final f in DesignFormat.values.take(outputs)) CampaignFormat(f),
  ];
  return Campaign(
    id: 'fedcba9876543210fedcba9876543210',
    brief: CampaignBrief(name: 'Run'),
    createdAt: now,
    updatedAt: now,
    products: [CampaignProduct(id: _pid, name: 'Kopi')],
    packs: const ['launch'],
    formats: formats,
    items: [for (final f in formats) CampaignItem.plan(_pid, 'launch', f)],
  );
}

class _Recorder {
  final saved = <Campaign>[];
  Future<Campaign> save(Campaign c) async {
    saved.add(c);
    return c;
  }
}

CampaignItem _done(CampaignItem item) =>
    item.copyWith(state: ItemState.done, fingerprint: '0123456789abcdef');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('queue', () {
    test('renders one item at a time, in order, and completes', () async {
      final rec = _Recorder();
      var active = 0, peak = 0;
      final order = <String>[];
      final runner = CampaignRunner(
        _campaign(3),
        save: rec.save,
        worker: (c, item) async {
          peak = ++active > peak ? active : peak;
          order.add(item.format.key);
          await Future<void>.delayed(const Duration(milliseconds: 2));
          active--;
          return _done(item);
        },
      );
      await runner.start();
      expect(peak, 1);
      expect(order, ['post', 'portrait', 'story']);
      expect(runner.campaign.job, JobState.completed);
      expect(runner.campaign.count(ItemState.done), 3);
    });

    test('reserves and persists the project id before work starts', () async {
      final rec = _Recorder();
      final runner = CampaignRunner(
        _campaign(1),
        save: rec.save,
        worker: (c, item) async {
          final last = rec.saved.last.items.single;
          expect(last.state, ItemState.running);
          expect(last.project, item.project);
          expect(isProjectId(item.project!), isTrue);
          return _done(item);
        },
      );
      await runner.start();
      expect(rec.saved.last.items.single.state, ItemState.done);
    });

    test('pause stops between items and resume continues', () async {
      late CampaignRunner runner;
      runner = CampaignRunner(
        _campaign(3),
        save: _Recorder().save,
        worker: (c, item) async {
          if (item.format.format == DesignFormat.post) runner.pause();
          return _done(item);
        },
      );
      await runner.start();
      expect(runner.campaign.job, JobState.paused);
      expect(runner.campaign.count(ItemState.done), 1);
      expect(runner.campaign.count(ItemState.queued), 2);
      await runner.start();
      expect(runner.campaign.job, JobState.completed);
      expect(runner.campaign.count(ItemState.done), 3);
    });

    test('cancel keeps finished work and leaves the rest queued', () async {
      late CampaignRunner runner;
      runner = CampaignRunner(
        _campaign(3),
        save: _Recorder().save,
        worker: (c, item) async {
          runner.cancel();
          return _done(item);
        },
      );
      await runner.start();
      expect(runner.campaign.job, JobState.cancelled);
      expect(runner.campaign.count(ItemState.done), 1);
      expect(runner.campaign.count(ItemState.queued), 2);
    });

    test('one failure does not stop the others; retry is idempotent', () async {
      var fail = true;
      final reserved = <String>[];
      final runner = CampaignRunner(
        _campaign(3),
        save: _Recorder().save,
        worker: (c, item) async {
          if (item.format.format == DesignFormat.portrait) {
            reserved.add(item.project!);
            if (fail) throw const CampaignWorkError('storageFull');
          }
          return _done(item);
        },
      );
      await runner.start();
      expect(runner.campaign.job, JobState.completed);
      expect(runner.campaign.count(ItemState.done), 2);
      final failed = runner.campaign.items.singleWhere(
        (i) => i.state == ItemState.failed,
      );
      expect(failed.error, 'storageFull');

      fail = false;
      await runner.retryFailed();
      await runner.start();
      expect(runner.campaign.count(ItemState.done), 3);
      // The retry used the same reservation, so it cannot publish twice.
      expect(reserved, hasLength(2));
      expect(reserved.toSet(), hasLength(1));
    });

    test('a design that cannot be prepared fails alone', () async {
      final runner = CampaignRunner(
        _campaign(3),
        save: _Recorder().save,
        prepare: (c, item) async => item.format.format == DesignFormat.portrait
            ? throw const FormatException('layout')
            : item,
        worker: (c, item) async => item.format.format == DesignFormat.portrait
            ? throw const FormatException('layout')
            : _done(item),
      );
      await runner.start();
      expect(runner.storageFailed, isFalse);
      expect(runner.campaign.job, JobState.completed);
      expect(runner.campaign.count(ItemState.done), 2);
      expect(runner.campaign.count(ItemState.failed), 1);
    });

    test('failed items can be skipped', () async {
      final runner = CampaignRunner(
        _campaign(2),
        save: _Recorder().save,
        worker: (c, item) async => throw const CampaignWorkError('x'),
      );
      await runner.start();
      await runner.skipFailed();
      expect(runner.campaign.count(ItemState.skipped), 2);
      expect(runner.campaign.count(ItemState.failed), 0);
    });

    test('a failed save stops the run instead of losing track', () async {
      var saves = 0;
      final runner = CampaignRunner(
        _campaign(3),
        save: (c) async {
          if (++saves == 4) throw const FileSystemException('disk full');
          return c;
        },
        worker: (c, item) async => _done(item),
      );
      await runner.start();
      expect(runner.storageFailed, isTrue);
      expect(runner.running, isFalse);
      expect(runner.campaign.job, JobState.interrupted);
    });
  });

  group('generator', () {
    late TempProjects projects;
    late ProjectStore store;
    late ProjectLibrary library;
    late CampaignStore campaigns;

    setUp(() async {
      projects = TempProjects();
      projects.root.createSync(recursive: true);
      store = ProjectStore(projects.projectsRoot);
      library = ProjectLibrary.withStore(
        store,
        exportsDir: projects.exportsDir,
      );
      await library.load();
      campaigns = CampaignStore(Directory('${projects.root.path}/campaigns'));
    });

    Future<Campaign> prepared({int? sale = 19000}) async {
      final c = await campaigns.create(CampaignBrief(name: 'Promo'));
      final image = await campaigns
          .vault(c.id)
          .adoptBytes(base64Decode(await stripes(1600, 1200)));
      const post = CampaignFormat(DesignFormat.post);
      return campaigns.save(
        c.copyWith(
          products: [
            CampaignProduct(
              id: _pid,
              name: 'Kopi Susu',
              price: 25000,
              salePrice: sale,
              image: image,
            ),
          ],
          packs: ['flash-sale'],
          formats: [post],
          items: [CampaignItem.plan(_pid, 'flash-sale', post)],
        ),
      );
    }

    CampaignGenerator generator() => CampaignGenerator(
      library: library,
      campaigns: campaigns,
      exportsDir: projects.exportsDir,
      language: 'id',
    );

    test('publishes an editable Social project that owns its images', () async {
      final c = await prepared();
      final item = c.items.single.copyWith(project: ProjectStore.newId());
      final done = await generator().call(c, item);
      expect(done.state, ItemState.done);
      expect(done.fingerprint, matches(RegExp(r'^[0-9a-f]{16}$')));
      final project = await library.openDesign(done.project!);
      expect(project.studio, ProjectStudio.social);
      expect(project.design!.template, 'campaign/flash-sale@1');
      expect(store.thumbnailFile(project.id).existsSync(), isTrue);
      expect(await generator().isEdited(done), isFalse);

      // Deleting the campaign leaves the design whole.
      await campaigns.delete(c.id);
      final vault = AssetVault(store.projectDir(project.id));
      for (final ref in assetRefs(project.design!)) {
        expect(vault.file(ref).existsSync(), isTrue);
      }
      expect(projects.projectIds, [project.id]);
    });

    test('a design costs no more than the planned overhead beyond its '
        'images, even when its thumbnail cannot compress', () async {
      // Random opaque pixels: the worst case for every PNG the design keeps.
      final random = math.Random(7);
      const w = 1200, h = 1500;
      final pixels = Uint8List(w * h * 4);
      for (var i = 0; i < pixels.length; i++) {
        pixels[i] = i % 4 == 3 ? 255 : random.nextInt(256);
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
      final descriptor = ui.ImageDescriptor.raw(
        buffer,
        width: w,
        height: h,
        pixelFormat: ui.PixelFormat.rgba8888,
      );
      final frame = await (await descriptor.instantiateCodec()).getNextFrame();
      final png = (await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      frame.image.dispose();
      descriptor.dispose();
      buffer.dispose();

      var c = await campaigns.create(CampaignBrief(name: 'Noise'));
      final vault = campaigns.vault(c.id);
      final ref = await vault.adoptBytes(png);
      // As the photo picker does: the preview exists before planning.
      (await vault.preview(ref)).dispose();
      // A full-bleed photo in the largest thumbnail (384 × 384).
      const post = CampaignFormat(DesignFormat.post);
      c = await campaigns.save(
        c.copyWith(
          products: [CampaignProduct(id: _pid, name: 'Noise', image: ref)],
          packs: ['food'],
          formats: [post],
        ),
      );
      final images =
          await vault.file(ref).length() +
          await vault.previewFile(ref).length();
      final plan = planCampaign(c, assetBytes: {ref: images});
      final item = plan.add.single.copyWith(project: ProjectStore.newId());
      final done = await generator().call(plan.apply(c), item);
      expect(done.state, ItemState.done);
      final dir = store.projectDir(done.project!);
      final used = dir
          .listSync(recursive: true)
          .whereType<File>()
          .fold(0, (sum, f) => sum + f.lengthSync());
      expect(used - images, lessThanOrEqualTo(designOverheadBytes));
      expect(plan.estimatedBytes, greaterThanOrEqualTo(used));
    });

    test('a retry after an interrupted publish reuses the project', () async {
      final c = await prepared();
      final item = c.items.single.copyWith(project: ProjectStore.newId());
      final first = await generator().call(c, item);
      // The app stopped before the campaign recorded the result.
      final again = await generator().call(c, item);
      expect(again.project, first.project);
      expect(again.fingerprint, first.fingerprint);
      expect(projects.projectIds, hasLength(1));
    });

    test('missing required data fails the item with a stable code', () async {
      final c = await prepared(sale: null);
      final item = c.items.single.copyWith(project: ProjectStore.newId());
      await expectLater(
        generator().call(c, item),
        throwsA(
          isA<CampaignWorkError>().having((e) => e.code, 'code', 'missingData'),
        ),
      );
      expect(projects.projectIds, isEmpty);
      expect(
        projects.projectsRoot.existsSync()
            ? projects.projectsRoot.listSync().where(
                (e) => e.path.contains('.pending'),
              )
            : const [],
        isEmpty,
      );
    });

    test('edits made in the Social editor are detected', () async {
      final c = await prepared();
      final item = c.items.single.copyWith(project: ProjectStore.newId());
      final done = await generator().call(c, item);
      final project = await library.openDesign(done.project!);
      await library.save(
        project.copyWith(
          design: project.design!.copyWith(background: 0xff000000),
        ),
      );
      expect(await generator().isEdited(done), isTrue);
    });
  });
}
