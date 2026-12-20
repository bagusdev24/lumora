/// The app stops between publishing a design and recording it in the
/// campaign. Every test goes through real files and a fresh load, as a
/// restart would.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_session.dart';
import 'package:lumora/campaign/campaign_store.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/projects/project_library.dart';

import 'design_gate_test.dart' show stripes;
import 'support/project_env.dart';

const _pid = '0123456789abcdef0123456789abcdef';
const _post = CampaignFormat(DesignFormat.post);

/// Refuses to record a finished item while [down], like a process that died
/// or a disk that filled up right after the design was published.
class _StoppingStore extends CampaignStore {
  _StoppingStore(super.root);
  bool down = true;

  @override
  Future<Campaign> save(Campaign campaign) {
    if (down && campaign.count(ItemState.done) > 0) {
      throw const FileSystemException('stopped');
    }
    return super.save(campaign);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TempProjects projects;
  late _StoppingStore stopping;
  late Directory root;

  setUp(() {
    projects = TempProjects();
    root = Directory('${projects.root.path}/campaigns');
    stopping = _StoppingStore(root);
  });

  Future<CampaignSession> open(CampaignStore store, Campaign campaign) async {
    final library = ProjectLibrary(projects.environment());
    await library.load();
    final session = CampaignSession(
      store: store,
      library: library,
      platform: const HostExportPlatform(),
      campaign: campaign,
      language: 'id',
    );
    addTearDown(session.dispose);
    return session;
  }

  /// A campaign whose only design was published but never recorded.
  Future<CampaignSession> interrupted({String name = 'Kopi Susu'}) async {
    final c = await stopping.create(CampaignBrief(name: 'Promo'));
    final image = await stopping
        .vault(c.id)
        .adoptBytes(base64Decode(await stripes(800, 600)));
    final session = await open(
      stopping,
      await stopping.save(
        c.copyWith(
          products: [CampaignProduct(id: _pid, name: name, image: image)],
          packs: ['launch'],
          formats: [_post],
          items: [CampaignItem.plan(_pid, 'launch', _post)],
        ),
      ),
    );
    await session.runner.start();
    expect(session.runner.storageFailed, isTrue);
    expect(projects.projectIds, hasLength(1));
    return session;
  }

  /// The app starts again: everything is read back from disk.
  Future<CampaignSession> restart() async {
    final store = CampaignStore(root);
    final campaign = (await store.loadAll()).campaigns.single;
    expect(campaign.job, JobState.interrupted);
    expect(campaign.items.single.state, ItemState.queued);
    return open(store, campaign);
  }

  Future<void> editByHand(CampaignSession s) async {
    final project = await s.library.openDesign(projects.projectIds.single);
    await s.library.save(
      project.copyWith(
        design: project.design!.copyWith(background: 0xff123456),
      ),
    );
  }

  final long = List.filled(16, 'Supercalifragilistic').join().substring(0, 80);

  test('the text-fitted mark survives', () async {
    await interrupted(name: long);
    final s = await restart();
    // What an uninterrupted run would have recorded.
    expect(
      s.generator.render(s.campaign, s.campaign.items.single).overflow,
      isTrue,
    );
    await s.runner.start();
    expect(s.campaign.items.single.state, ItemState.done);
    expect(s.campaign.items.single.overflow, isTrue);
    expect(projects.projectIds, hasLength(1));
  });

  test('a missing thumbnail is drawn again', () async {
    await interrupted();
    final id = projects.projectIds.single;
    final s = await restart();
    // The app stopped before the thumbnail was written.
    s.library.thumbnailFile(id).deleteSync();
    await s.runner.start();
    expect(s.library.thumbnailFile(id).existsSync(), isTrue);
    expect(projects.projectIds, [id]);
  });

  test('an existing thumbnail is not replaced', () async {
    await interrupted();
    final s = await restart();
    final file = s.library.thumbnailFile(projects.projectIds.single)
      ..writeAsBytesSync([1, 2, 3]);
    await s.runner.start();
    expect(file.readAsBytesSync(), [1, 2, 3]);
  });

  test('an edit made before resuming still counts as an edit', () async {
    await interrupted();
    var s = await restart();
    await editByHand(s);
    await s.runner.start();
    await s.refreshEdited();
    expect(s.edited, {s.campaign.items.single.id});

    expect(await s.remove({s.campaign.items.single.id}), 1);
    expect(projects.projectIds, hasLength(1));
  });

  test('an edited design is kept when removed without resuming', () async {
    await interrupted();
    final s = await restart();
    await editByHand(s);
    await s.refreshEdited();
    expect(s.edited, {s.campaign.items.single.id});

    expect(await s.remove({s.campaign.items.single.id}), 1);
    expect(projects.projectIds, hasLength(1));
  });

  test('campaign changes before resuming do not look like an edit', () async {
    await interrupted();
    final s = await restart();
    await s.update(
      (c) => c.copyWith(products: [c.products.single.copyWith(cta: 'Beli')]),
    );
    await s.runner.start();
    await s.refreshEdited();
    expect(s.edited, isEmpty);
  });

  test('a failed save can be resumed without a restart', () async {
    final s = await interrupted();
    final id = projects.projectIds.single;
    expect(s.campaign.job, JobState.interrupted);
    expect(s.campaign.count(ItemState.queued), 1);

    stopping.down = false;
    await s.runner.start();
    expect(s.campaign.job, JobState.completed);
    expect(s.campaign.items.single.state, ItemState.done);
    expect(projects.projectIds, [id]);
  });
}
