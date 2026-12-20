/// Application state for one open campaign: the runner is the single source
/// of truth, and every change is saved before the screens rebuild.
library;

import 'package:flutter/foundation.dart';

import '../design/brand_kit.dart';
import '../design/design_asset.dart';
import '../design/design_assets.dart';
import '../export/export_platform.dart';
import '../projects/project_library.dart';
import '../projects/project_store.dart' show ProjectStore;
import 'campaign_generator.dart';
import 'campaign_model.dart';
import 'campaign_plan.dart';
import 'campaign_queue.dart';
import 'campaign_store.dart';

class CampaignSession extends ChangeNotifier {
  CampaignSession({
    required this.store,
    required this.library,
    required this.platform,
    required Campaign campaign,
    required this.language,
  }) {
    runner = CampaignRunner(
      campaign,
      save: store.save,
      worker: (c, item) => generator.call(c, item),
      prepare: (c, item) => generator.prepare(c, item),
    )..addListener(notifyListeners);
  }

  final CampaignStore store;
  final ProjectLibrary library;
  final ExportPlatform platform;
  late final CampaignRunner runner;

  /// Language of generated text; set from the app locale.
  String language;

  /// Item ids whose Social project was changed after generation.
  Set<String> edited = {};

  /// Item ids with at least one finished export in this session or before.
  final Set<String> exported = {};

  Campaign get campaign => runner.campaign;
  AssetVault get vault => store.vault(campaign.id);

  CampaignGenerator get generator => CampaignGenerator(
    library: library,
    campaigns: store,
    exportsDir: library.environment!.exportsDir,
    language: language,
  );

  /// Saves [change] and removes images nothing refers to anymore.
  Future<void> update(Campaign Function(Campaign c) change) async {
    if (runner.running) throw StateError('Campaign is generating');
    final next = await store.save(change(campaign));
    runner.campaign = next;
    try {
      await store.removeUnreferencedAssets(next);
    } on Object {
      // Orphans are retried at the next change.
    }
  }

  /// Bytes a design's copy of each campaign image costs (original and
  /// preview), read from the files.
  Future<Map<String, int>> assetBytes() async {
    final out = <String, int>{};
    for (final ref in campaign.assetRefs) {
      var bytes = 0;
      for (final f in [vault.file(ref), vault.previewFile(ref)]) {
        if (await f.exists()) bytes += await f.length();
      }
      out[ref] = bytes;
    }
    return out;
  }

  Future<CampaignPlan> plan() async =>
      planCampaign(campaign, assetBytes: await assetBytes());

  Future<void> refreshEdited() async {
    final g = generator;
    final next = <String>{};
    for (final item in campaign.items) {
      if (await g.isEdited(item)) next.add(item.id);
    }
    edited = next;
    notifyListeners();
  }

  /// Takes a brand snapshot: colors are copied and the logo becomes a file of
  /// this campaign, so changing the Brand Kit later changes nothing here.
  Future<void> useBrand(BrandKit? kit) async {
    if (kit == null) {
      await update((c) => c.copyWith(brand: null));
      return;
    }
    final logo = kit.primary ?? kit.mark;
    final ref = logo == null
        ? null
        : await vault.adoptBytes(DesignAsset.bytes(logo));
    await update(
      (c) => c.copyWith(
        brand: BrandSnapshot(
          name: kit.name,
          palette: kit.palette,
          roles: kit.roles,
          bold: kit.bold,
          logo: ref,
        ),
      ),
    );
  }

  /// Removes items from the campaign. A design that was never edited is
  /// deleted with it; an edited one stays in Projects as the person's work.
  /// Returns how many edited designs were kept.
  Future<int> remove(Set<String> ids) async {
    var kept = 0;
    final g = generator;
    for (final item in campaign.items.where((i) => ids.contains(i.id))) {
      final project = item.project;
      if (project == null || library.byId(project) == null) continue;
      if (await g.isEdited(item)) {
        kept++;
      } else {
        await library.delete(project);
      }
    }
    await update(
      (c) => c.copyWith(
        items: [
          for (final i in c.items)
            if (!ids.contains(i.id)) i,
        ],
      ),
    );
    edited.removeAll(ids);
    return kept;
  }

  /// Queues [ids] again from the current data with new project ids. Old
  /// designs are deleted; callers confirm first when any was edited.
  Future<void> regenerate(Set<String> ids) async {
    for (final item in campaign.items.where((i) => ids.contains(i.id))) {
      final project = item.project;
      if (project != null && library.byId(project) != null) {
        await library.delete(project);
      }
    }
    await update(
      (c) => c.copyWith(
        job: JobState.idle,
        items: [
          for (final i in c.items)
            ids.contains(i.id)
                ? CampaignItem.plan(i.product, i.pack, i.format)
                : i,
        ],
      ),
    );
    edited.removeAll(ids);
  }

  /// Bytes on disk for the campaign folder.
  Future<int> usage() => store.usage(campaign.id);

  Future<int?> freeStorage() async {
    try {
      return (await platform.resources()).freeStorage;
    } on Object {
      return null;
    }
  }

  @override
  void dispose() {
    runner.removeListener(notifyListeners);
    runner.dispose();
    super.dispose();
  }
}

/// A fresh id for products added by hand.
String newProductId() => ProjectStore.newId();
