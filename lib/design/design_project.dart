import 'dart:io';

import '../media/media_import.dart';
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../workspace/edit_state.dart';
import 'design_asset.dart' show isAssetRef;
import 'design_assets.dart';
import 'design_document.dart';

/// Publish a new page or update the latest manifest without reverting a
/// concurrent rename or an export record.
///
/// Images of [page] live in [vault]. The first save moves the vault's pending
/// folder into the new project.
Future<Project> saveDesign(
  ProjectLibrary library,
  ImportedMedia media,
  Project? current,
  DesignDocument page, {
  AssetVault? vault,
}) async {
  if (current != null) {
    final latest = library.byId(current.id);
    if (latest == null || latest.studio != ProjectStudio.social) {
      throw StateError('Missing design');
    }
    return library.save(
      latest.copyWith(design: page, updatedAt: DateTime.now().toUtc()),
    );
  }
  final source = media.source;
  Future<Project> create() async {
    final project = await library.create(
      sourceFile: File(source.internalPath),
      source: ProjectSource.of(source),
      title: source.displayName ?? 'Lumora',
      edit: EditState.initial,
      design: page,
      assets: vault?.home,
    );
    media.transferOwnership();
    return project;
  }

  // Images picked while the folders move wait, then go to the project.
  return vault == null
      ? create()
      : vault.relocate(create, (p) => library.projectDir(p.id));
}

/// Moves the embedded images of a schema 3 or 4 page into files (schema 5).
///
/// Files are written and checked first; the new manifest replacing the old
/// one is the commit. Until then the old manifest is the only truth, so an
/// interruption leaves a readable project and a retry starts over. Files of a
/// failed attempt are removed. Stored pixels are kept exactly: nothing lost
/// before the upgrade comes back.
Future<Project> upgradeDesign(ProjectLibrary library, Project project) async {
  final page = project.design;
  if (page == null || page.assets.every(isAssetRef)) return project;
  final vault = AssetVault(library.projectDir(project.id));
  try {
    final next = await vault.adoptAll(page);
    final latest = library.byId(project.id) ?? project;
    final saved = await library.save(latest.copyWith(design: next));
    try {
      await vault.keepOnly(assetRefs(next));
    } on Object {
      // Committed; leftovers are removed when the design is next closed.
    }
    return saved;
  } catch (_) {
    var keep = assetRefs(page);
    try {
      final disk = await library.openDesign(project.id);
      keep = {...keep, ...assetRefs(disk.design!)};
    } on Object {
      // Keep only what the old page names.
    }
    try {
      await vault.keepOnly(keep);
    } on Object {
      // Orphans are removed when the design is next closed.
    }
    rethrow;
  }
}
