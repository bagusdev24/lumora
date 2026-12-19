/// What a generation run would make, before anything runs: compatible
/// combinations only, outputs that already exist kept, missing data named,
/// and a storage estimate from the actual image files.
library;

import 'campaign_model.dart';
import 'campaign_packs.dart';

/// Storage a generated design needs beyond copies of its images and their
/// previews (counted from the files themselves): an upper bound, so the
/// storage check errs on the safe side. A 384 px RGBA thumbnail that cannot
/// compress is 576 KiB; the manifest and placeholder source stay under
/// 64 KiB. Host measurements: about 55 KB for a photo design, 181 KiB for a
/// full-bleed design of random pixels.
const designOverheadBytes = 384 * 384 * 4 + 64 * 1024;

class BlockedOutput {
  const BlockedOutput(this.product, this.pack, this.missing);
  final CampaignProduct product;
  final CampaignPack pack;
  final Set<CampaignField> missing;
}

class CampaignPlan {
  CampaignPlan({
    required this.add,
    required this.blocked,
    required this.existing,
    required this.estimatedBytes,
    required this.total,
  });

  /// New items, queued.
  final List<CampaignItem> add;
  final List<BlockedOutput> blocked;

  /// Selected combinations that already have an item.
  final int existing;

  /// Disk the new designs need: each owns copies of its images.
  final int estimatedBytes;

  /// Items the campaign would hold afterwards.
  final int total;

  bool get needsConfirmation => add.length > CampaignLimits.confirmAbove;
  bool get overLimit => total > CampaignLimits.items;

  /// [campaign] with the new items queued after the existing ones.
  Campaign apply(Campaign campaign) {
    if (overLimit) throw StateError('Too many outputs');
    return campaign.copyWith(
      items: [...campaign.items, ...add],
      job: add.isEmpty ? campaign.job : JobState.idle,
    );
  }
}

/// [assetBytes] maps an asset name to the bytes its copy costs (original and
/// preview); missing names count as zero.
CampaignPlan planCampaign(
  Campaign campaign, {
  required Map<String, int> assetBytes,
}) {
  final have = {for (final i in campaign.items) i.id};
  final add = <CampaignItem>[];
  final blocked = <BlockedOutput>[];
  var existing = 0, bytes = 0;
  final logo = campaign.brand?.logo;
  for (final product in campaign.products) {
    for (final packId in campaign.packs) {
      final pack = campaignPackById(packId);
      if (pack == null) continue;
      final missing = pack.missing(product);
      if (missing.isNotEmpty) {
        blocked.add(BlockedOutput(product, pack, missing));
        continue;
      }
      for (final format in campaign.formats) {
        final item = CampaignItem.plan(product.id, pack.id, format);
        if (have.contains(item.id)) {
          existing++;
          continue;
        }
        add.add(item);
        bytes +=
            (assetBytes[product.image] ?? 0) +
            (logo == null ? 0 : assetBytes[logo] ?? 0) +
            designOverheadBytes;
      }
    }
  }
  return CampaignPlan(
    add: add,
    blocked: blocked,
    existing: existing,
    estimatedBytes: bytes,
    total: campaign.items.length + add.length,
  );
}
