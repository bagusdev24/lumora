/// Campaign folders, beside the project folders:
///
/// ```text
/// campaigns/<id>/campaign.json   campaign schema 1, replaced atomically
/// campaigns/<id>/assets/          product photos and the brand logo
/// campaigns/<id>/previews/        derived 1024 px copies
/// ```
///
/// Generated designs are Social projects in `projects/`; deleting a campaign
/// never deletes them.
library;

import 'dart:convert';
import 'dart:io';

import '../design/design_assets.dart';
import '../projects/project_library.dart' show ProjectEnvironment;
import '../projects/project_model.dart' show isProjectId;
import '../projects/project_store.dart' show ProjectStore;
import 'campaign_model.dart';

const campaignManifest = 'campaign.json';

/// Largest manifest read. Text only, so this is far above real campaigns.
const _maxManifestBytes = 4 * 1024 * 1024;
const _stagingPrefix = '.staging-';

Directory campaignsRootFor(ProjectEnvironment env) =>
    Directory('${env.projectsRoot.parent.path}/campaigns');

class DamagedCampaign {
  const DamagedCampaign(this.id, {this.tooNew = false});
  final String id;

  /// Written by a newer version of the app; kept untouched.
  final bool tooNew;
}

class CampaignScan {
  const CampaignScan(this.campaigns, this.damaged);
  final List<Campaign> campaigns;
  final List<DamagedCampaign> damaged;
}

class CampaignStore {
  CampaignStore(this.root);
  final Directory root;

  final _queues = <String, Future<void>>{};

  Future<T> _serial<T>(String id, Future<T> Function() task) {
    final previous = _queues[id] ?? Future.value();
    final result = previous.then((_) => task());
    final done = result.then<void>((_) {}, onError: (_) {});
    _queues[id] = done;
    done.whenComplete(() {
      if (identical(_queues[id], done)) _queues.remove(id);
    });
    return result;
  }

  Directory dir(String id) {
    if (!isProjectId(id)) {
      throw ArgumentError.value(id, 'id', 'Not a campaign ID');
    }
    return Directory('${root.path}/$id');
  }

  File manifest(String id) => File('${dir(id).path}/$campaignManifest');

  AssetVault vault(String id) => AssetVault(dir(id));

  static Future<void> _writeAtomic(File target, List<int> bytes) async {
    final temp = File('${target.path}.${ProjectStore.newId()}.tmp');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  List<int> _encode(Campaign c) => utf8.encode(jsonEncode(c.toJson()));

  /// Publishes a new folder in one rename, so a half-made campaign is never
  /// listed.
  Future<Campaign> create(
    CampaignBrief brief, {
    Future<void> Function(Directory staging)? fill,
    Campaign Function(String id)? build,
  }) async {
    await root.create(recursive: true);
    final id = ProjectStore.newId();
    final now = DateTime.now().toUtc();
    final campaign =
        build?.call(id) ??
        Campaign(id: id, brief: brief, createdAt: now, updatedAt: now);
    final staging = Directory('${root.path}/$_stagingPrefix$id');
    await staging.create();
    try {
      await fill?.call(staging);
      await _writeAtomic(
        File('${staging.path}/$campaignManifest'),
        _encode(campaign),
      );
      await staging.rename(dir(id).path);
    } catch (_) {
      if (await staging.exists()) await staging.delete(recursive: true);
      rethrow;
    }
    return campaign;
  }

  /// Replaces the manifest atomically; writes of one campaign run in order.
  Future<Campaign> save(Campaign campaign) => _serial(campaign.id, () async {
    if (!await dir(campaign.id).exists()) {
      throw const FileSystemException('Campaign was deleted');
    }
    final next = campaign.copyWith(updatedAt: DateTime.now().toUtc());
    await _writeAtomic(manifest(campaign.id), _encode(next));
    return next;
  });

  Future<Campaign> read(String id) async {
    final file = manifest(id);
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await file.length() > _maxManifestBytes) {
      throw const FormatException('Missing campaign manifest');
    }
    return Campaign.fromJson(jsonDecode(await file.readAsString()));
  }

  /// Every campaign, newest first. Only the manifests are read; no image is
  /// opened. Work interrupted by the app stopping is reconciled in memory.
  Future<CampaignScan> loadAll() async {
    if (!await root.exists()) return const CampaignScan([], []);
    final campaigns = <Campaign>[];
    final damaged = <DamagedCampaign>[];
    await for (final entry in root.list(followLinks: false)) {
      final name = entry.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (entry is Directory && name.startsWith(_stagingPrefix)) {
        // Never published: an interrupted create.
        try {
          await entry.delete(recursive: true);
        } on FileSystemException {
          // Retried at the next launch.
        }
        continue;
      }
      if (entry is! Directory || !isProjectId(name)) continue;
      try {
        final c = await read(name);
        if (c.id != name) throw const FormatException('Campaign id mismatch');
        campaigns.add(c.reconciled());
      } on CampaignTooNew {
        damaged.add(DamagedCampaign(name, tooNew: true));
      } on Object {
        damaged.add(DamagedCampaign(name));
      }
    }
    campaigns.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return CampaignScan(campaigns, damaged);
  }

  /// A new campaign with the same brief, catalog, brand and choices. Images
  /// are copied, so either campaign can be deleted. Generated designs and
  /// export history belong to the original and are not copied.
  Future<Campaign> duplicate(Campaign original, String name) async {
    final source = vault(original.id);
    final copy = await create(
      original.brief.copyWith(name: name),
      fill: (staging) async {
        final target = AssetVault(staging);
        for (final ref in original.assetRefs) {
          await target.copyFrom(source, ref);
        }
      },
      build: (id) {
        final now = DateTime.now().toUtc();
        return Campaign(
          id: id,
          brief: original.brief.copyWith(name: name),
          createdAt: now,
          updatedAt: now,
          products: original.products,
          brand: original.brand,
          packs: original.packs,
          formats: original.formats,
        );
      },
    );
    return copy;
  }

  /// Removes the campaign folder only. Generated Social projects stay.
  Future<void> delete(String id) => _serial(id, () async {
    final d = dir(id);
    if (await FileSystemEntity.type(d.path, followLinks: false) ==
        FileSystemEntityType.directory) {
      await d.delete(recursive: true);
    }
  });

  Future<void> removeUnreferencedAssets(Campaign campaign) =>
      vault(campaign.id).keepOnly(campaign.assetRefs);

  /// Bytes on disk for [id]: manifest, images and previews.
  Future<int> usage(String id) async {
    var total = 0;
    final d = dir(id);
    if (!await d.exists()) return 0;
    await for (final e in d.list(recursive: true, followLinks: false)) {
      if (e is File) total += await e.length();
    }
    return total;
  }
}
