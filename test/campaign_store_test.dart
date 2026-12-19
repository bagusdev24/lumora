import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_store.dart';
import 'package:lumora/design/design_document.dart';

const _pid = '0123456789abcdef0123456789abcdef';
const _ref = '00112233445566778899aabbccddeeff-4x4.png';

void main() {
  late Directory root;
  late CampaignStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('lumora_campaigns');
    store = CampaignStore(Directory('${root.path}/campaigns'));
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<Campaign> withProduct(Campaign c) async {
    final asset = store.vault(c.id).file(_ref);
    await asset.parent.create(recursive: true);
    await asset.writeAsBytes([1, 2, 3]);
    return store.save(
      c.copyWith(
        products: [CampaignProduct(id: _pid, name: 'Kopi', image: _ref)],
        packs: ['launch'],
        formats: [const CampaignFormat(DesignFormat.post)],
      ),
    );
  }

  test('creates, saves and loads campaigns, newest first', () async {
    final a = await store.create(CampaignBrief(name: 'A'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final b = await store.create(CampaignBrief(name: 'B'));
    final scan = await store.loadAll();
    expect(scan.campaigns.map((c) => c.id), [b.id, a.id]);
    expect(scan.damaged, isEmpty);
    expect(store.manifest(a.id).existsSync(), isTrue);
  });

  test('one damaged campaign does not block the others', () async {
    final good = await store.create(CampaignBrief(name: 'Good'));
    final bad = await store.create(CampaignBrief(name: 'Bad'));
    await store.manifest(bad.id).writeAsString('{"version": 1, "id": ');
    final newer = await store.create(CampaignBrief(name: 'Newer'));
    final json = jsonDecode(
      await store.manifest(newer.id).readAsString(),
    ) as Map<String, Object?>;
    await store
        .manifest(newer.id)
        .writeAsString(jsonEncode(json..['version'] = 99));
    final scan = await store.loadAll();
    expect(scan.campaigns.map((c) => c.id), [good.id]);
    expect(scan.damaged.map((d) => d.id).toSet(), {bad.id, newer.id});
    expect(scan.damaged.firstWhere((d) => d.id == newer.id).tooNew, isTrue);
    // Damaged campaigns are left on disk for a later version or recovery.
    expect(store.dir(bad.id).existsSync(), isTrue);
  });

  test('a campaign that was generating opens as interrupted', () async {
    var c = await withProduct(await store.create(CampaignBrief(name: 'Run')));
    final item = CampaignItem.plan(
      _pid,
      'launch',
      c.formats.single,
    ).copyWith(state: ItemState.running, project: _pid);
    c = await store.save(c.copyWith(items: [item], job: JobState.running));
    final loaded = (await store.loadAll()).campaigns.single;
    expect(loaded.job, JobState.interrupted);
    expect(loaded.items.single.state, ItemState.queued);
    expect(loaded.items.single.project, _pid);
  });

  test('saves are atomic and leave no temporary files', () async {
    final c = await store.create(CampaignBrief(name: 'Atomic'));
    await Future.wait([
      for (var i = 0; i < 10; i++)
        store.save(c.copyWith(brief: CampaignBrief(name: 'Name $i'))),
    ]);
    final names = store
        .dir(c.id)
        .listSync()
        .map((e) => e.uri.pathSegments.last);
    expect(names.where((n) => n.contains('.tmp')), isEmpty);
    final loaded = (await store.loadAll()).campaigns.single;
    expect(loaded.name, 'Name 9');
  });

  test('duplicate copies owned images and drops generated outputs', () async {
    var c = await withProduct(await store.create(CampaignBrief(name: 'Orig')));
    c = await store.save(
      c.copyWith(items: [CampaignItem.plan(_pid, 'launch', c.formats.single)]),
    );
    final copy = await store.duplicate(c, 'Copy');
    expect(copy.id, isNot(c.id));
    expect(copy.items, isEmpty);
    expect(copy.products.single.image, _ref);
    expect(store.vault(copy.id).file(_ref).existsSync(), isTrue);
    await store.delete(c.id);
    expect(store.dir(c.id).existsSync(), isFalse);
    // The copy owns its own files.
    expect(store.vault(copy.id).file(_ref).readAsBytesSync(), [1, 2, 3]);
  });

  test('unreferenced campaign images are removed', () async {
    final c = await withProduct(await store.create(CampaignBrief(name: 'P')));
    const orphan = 'ffeeddccbbaa99887766554433221100-4x4.png';
    await store.vault(c.id).file(orphan).writeAsBytes([9]);
    await store.removeUnreferencedAssets(c);
    expect(store.vault(c.id).file(_ref).existsSync(), isTrue);
    expect(store.vault(c.id).file(orphan).existsSync(), isFalse);
  });

  test('symbolic links and foreign folders are ignored', () async {
    await store.create(CampaignBrief(name: 'Real'));
    final outside = Directory('${root.path}/outside')..createSync();
    Link('${store.root.path}/${'a' * 32}').createSync(outside.path);
    Directory('${store.root.path}/notes').createSync();
    final scan = await store.loadAll();
    expect(scan.campaigns, hasLength(1));
    expect(scan.damaged, isEmpty);
  });

  test('ids are validated before touching the disk', () {
    expect(() => store.dir('../x'), throwsArgumentError);
  });
}
