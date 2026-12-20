/// Turns one campaign item into an ordinary Social project (schema 5).
///
/// The project gets its own copies of the images, so it stays editable after
/// the campaign is deleted, and the campaign's files are never changed.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../design/design_assets.dart';
import '../design/design_document.dart';
import '../design/design_export.dart' show designThumbnail;
import '../design/design_renderer.dart';
import '../design/design_start.dart' show writePlaceholderSource;
import '../media/media_model.dart' show ImageFormat;
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../workspace/edit_state.dart';
import 'campaign_binding.dart';
import 'campaign_model.dart';
import 'campaign_packs.dart';
import 'campaign_queue.dart';
import 'campaign_store.dart';

const _formatNames = {
  DesignFormat.post: 'Post',
  DesignFormat.portrait: 'Portrait',
  DesignFormat.story: 'Story',
  DesignFormat.thumbnail: 'Thumbnail',
  DesignFormat.landscape: 'Banner',
  DesignFormat.marketplace: 'Marketplace',
  DesignFormat.poster: 'Poster',
};

String campaignFormatLabel(CampaignFormat f) =>
    _formatNames[f.format] ?? '${f.width} × ${f.height}';

class CampaignGenerator {
  CampaignGenerator({
    required this.library,
    required this.campaigns,
    required this.exportsDir,
    required this.language,
  });

  final ProjectLibrary library;
  final CampaignStore campaigns;
  final Directory exportsDir;
  final String language;

  /// The page [item] would get from the current campaign data.
  CampaignRender render(Campaign c, CampaignItem item) {
    final product = c.product(item.product);
    final pack = campaignPackById(item.pack);
    if (product == null || pack == null) {
      throw const CampaignWorkError('missingData');
    }
    try {
      return bindCampaignDesign(
        pack,
        item.format,
        product,
        c.brief,
        brand: c.brand,
        language: language,
      );
    } on CampaignMissing {
      throw const CampaignWorkError('missingData');
    }
  }

  /// [item] with the fingerprint and text-fitted mark of the design about to
  /// be published, to be saved before publishing. Once the project exists the
  /// values saved then are kept: campaign data may have changed since.
  Future<CampaignItem> prepare(Campaign c, CampaignItem item) async {
    final published = await library.store!.projectDir(item.project!).exists();
    if (published && item.fingerprint != null) return item;
    final rendered = render(c, item);
    return item.copyWith(
      fingerprint: rendered.fingerprint,
      overflow: rendered.overflow,
    );
  }

  /// Publishes the project for [item] under its reserved id, or adopts the
  /// one an interrupted attempt already published.
  Future<CampaignItem> call(Campaign c, CampaignItem item) async {
    final id = item.project;
    if (id == null || !isProjectId(id)) {
      throw const CampaignWorkError('notReserved');
    }
    final store = library.store!;
    if (await store.projectDir(id).exists()) {
      final page = await _page(id);
      if (!await library.thumbnailFile(id).exists()) await _thumbnail(id, page);
      return item.copyWith(
        state: ItemState.done,
        fingerprint: item.fingerprint ?? designFingerprint(page),
        error: null,
      );
    }
    final rendered = render(c, item);
    final page = rendered.page;
    final pending = AssetVault(library.pendingAssets());
    File? placeholder;
    try {
      final source = campaigns.vault(c.id);
      for (final ref in assetRefs(page)) {
        try {
          await pending.copyFrom(source, ref);
        } on AssetRejected {
          throw const CampaignWorkError('missingImage');
        }
      }
      placeholder = await writePlaceholderSource(exportsDir);
      final product = c.product(item.product)!;
      await library.create(
        sourceFile: placeholder,
        source: ProjectSource(
          format: ImageFormat.png,
          byteSize: await placeholder.length(),
          width: 1080,
          height: 1080,
        ),
        title: '${product.name} · ${campaignFormatLabel(item.format)}',
        edit: EditState.initial,
        design: page,
        assets: pending.home,
        id: id,
      );
    } on FileSystemException {
      throw const CampaignWorkError('storageFailed');
    } finally {
      if (placeholder != null && await placeholder.exists()) {
        await placeholder.delete();
      }
      if (await pending.home.exists()) {
        await pending.home.delete(recursive: true);
      }
    }
    await _thumbnail(id, page);
    return item.copyWith(
      state: ItemState.done,
      fingerprint: designFingerprint(page),
      overflow: rendered.overflow,
      error: null,
    );
  }

  Future<DesignDocument> _page(String id) async {
    try {
      final page = (await library.openDesign(id)).design;
      if (page == null) throw const FormatException('Not a design');
      return page;
    } on Object {
      throw const CampaignWorkError('damagedDesign');
    }
  }

  /// The library thumbnail, drawn from previews one image at a time. A
  /// failure here leaves a valid project without a thumbnail.
  Future<void> _thumbnail(String id, DesignDocument page) async {
    final vault = AssetVault(library.projectDir(id));
    final images = <String, ui.Image>{};
    try {
      for (final ref in assetRefs(page)) {
        images[ref] = await vault.preview(ref);
      }
      await library.writeThumbnail(
        id,
        await designThumbnail(DesignRenderer(page, null, images)),
      );
    } on Object catch (e) {
      debugPrint('Lumora: campaign thumbnail failed: ${e.runtimeType}');
    } finally {
      for (final image in images.values) {
        image.dispose();
      }
    }
  }

  /// True when the project no longer holds the page as generated. Also asked
  /// of unfinished items: an interrupted run may have published the project,
  /// and it can be edited before the campaign resumes.
  Future<bool> isEdited(CampaignItem item) async {
    final id = item.project;
    if (id == null) return false;
    try {
      return designFingerprint(await _page(id)) != item.fingerprint;
    } on CampaignWorkError {
      return false;
    }
  }
}
