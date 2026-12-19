/// Batch export of generated designs: one at a time through the existing
/// design export, from the stored pages and original images, into a fresh
/// folder per run. Finished files are never overwritten.
library;

import 'dart:io';

import '../design/design_assets.dart';
import '../design/design_document.dart';
import '../design/design_export.dart';
import '../design/design_renderer.dart';
import '../export/export_job.dart' show exportStorageReserve;
import '../export/export_platform.dart';
import '../projects/project_library.dart';
import 'campaign_model.dart';
import 'zip_writer.dart';

/// Lowercase ASCII words joined by hyphens, at most 40 characters.
String safeSlug(String text) {
  final slug = text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final cut = slug.length > 40
      ? slug.substring(0, 40).replaceAll(RegExp(r'-+$'), '')
      : slug;
  return cut.isEmpty ? 'design' : cut;
}

String formatFolder(CampaignFormat f) => switch (f.format) {
  DesignFormat.post => 'square',
  DesignFormat.portrait => 'portrait',
  DesignFormat.story => 'story',
  DesignFormat.thumbnail || DesignFormat.landscape => 'banner',
  DesignFormat.marketplace => 'marketplace',
  DesignFormat.poster => 'poster',
  DesignFormat.custom => 'custom',
};

class CampaignOutput {
  const CampaignOutput({
    required this.item,
    required this.file,
    required this.archiveName,
    required this.width,
    required this.height,
    required this.bytes,
  });
  final String item;
  final File file;

  /// `campaign/format/file`, also the gallery display name's source.
  final String archiveName;
  final int width, height, bytes;
}

class CampaignExportRun {
  CampaignExportRun(this.folder, this.slug);
  final Directory folder;
  final String slug;
  final outputs = <CampaignOutput>[];

  /// Item id to a stable failure code.
  final failures = <String, String>{};
  bool cancelled = false;

  int get bytes => outputs.fold(0, (sum, o) => sum + o.bytes);
}

String _stamp(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}';
}

Future<File> _unique(Directory dir, String base, String extension) async {
  for (var n = 1; ; n++) {
    final f = File('${dir.path}/$base${n == 1 ? '' : '-$n'}.$extension');
    if (await FileSystemEntity.type(f.path, followLinks: false) ==
        FileSystemEntityType.notFound) {
      return f;
    }
  }
}

/// Exports [items] (done items with projects) sequentially. One failure is
/// recorded and the rest continue; cancelling stops after the current file
/// and keeps the finished ones.
Future<CampaignExportRun> exportCampaignDesigns({
  required Campaign campaign,
  required List<CampaignItem> items,
  required ProjectLibrary library,
  required ExportPlatform platform,
  required Directory exportsDir,
  DesignExportSpec spec = const DesignExportSpec(),
  ExportCancel? cancel,
  void Function(int done, int total)? onProgress,
  DateTime? now,
}) async {
  final slug = safeSlug(campaign.name);
  final stamp = _stamp(now ?? DateTime.now());
  var folder = Directory('${exportsDir.path}/campaign-$slug-$stamp');
  for (var n = 2; await folder.exists(); n++) {
    folder = Directory('${exportsDir.path}/campaign-$slug-$stamp-$n');
  }
  await folder.create(recursive: true);
  final run = CampaignExportRun(folder, slug);
  final todo = [
    for (final i in items)
      if (i.state == ItemState.done && i.project != null) i,
  ];
  var done = 0;
  for (final item in todo) {
    if (cancel?.requested ?? false) {
      run.cancelled = true;
      break;
    }
    final product = campaign.product(item.product);
    DesignDocument? page;
    try {
      page = (await library.openDesign(item.project!)).design;
    } on Object {
      page = null;
    }
    if (page == null || product == null) {
      run.failures[item.id] = 'missingDesign';
      onProgress?.call(++done, todo.length);
      continue;
    }
    final sub = Directory('${folder.path}/${formatFolder(item.format)}');
    try {
      await sub.create(recursive: true);
      final result = await exportDesign(
        DesignRenderer(page, null, const {}),
        library.store!.sourceFile(item.project!),
        sub,
        platform,
        spec: spec,
        cancel: cancel,
        vault: AssetVault(library.projectDir(item.project!)),
      );
      final target = await _unique(
        sub,
        '${safeSlug(product.name)}-${item.pack}-${item.format.key}',
        spec.format.extension,
      );
      final file = await result.file.rename(target.path);
      run.outputs.add(
        CampaignOutput(
          item: item.id,
          file: file,
          archiveName:
              '$slug/${formatFolder(item.format)}/${file.uri.pathSegments.last}',
          width: result.width,
          height: result.height,
          bytes: result.byteSize,
        ),
      );
    } on ExportPlatformException catch (e) {
      if (e.code == 'cancelled') {
        run.cancelled = true;
        break;
      }
      run.failures[item.id] = e.code;
    } on AssetRejected {
      run.failures[item.id] = 'missingImage';
    } on Object {
      run.failures[item.id] = 'exportFailed';
    }
    onProgress?.call(++done, todo.length);
  }
  // Export work folders are empty once each file is finished.
  await for (final e in folder.list(recursive: true, followLinks: false)) {
    if (e is Directory && e.path.endsWith('/.work')) {
      try {
        await e.delete();
      } on FileSystemException {
        // Not empty: an interrupted file; swept with the exports cache.
      }
    }
  }
  return run;
}

/// Packs the files of [run] into `<folder>.zip` beside it, streaming one file
/// at a time. Checks free space first and publishes only a complete archive.
Future<File> zipCampaignExport(
  CampaignExportRun run, {
  required ExportPlatform platform,
  bool Function()? cancelled,
}) async {
  final free = (await platform.resources()).freeStorage;
  if (free != null && free < run.bytes + exportStorageReserve) {
    throw const ExportPlatformException('insufficientStorage');
  }
  return writeStoredZip(
    [for (final o in run.outputs) (o.archiveName, o.file)],
    File('${run.folder.path}.zip'),
    cancelled: cancelled,
  );
}

/// Saves each output to the gallery in turn. Returns how many failed.
Future<int> saveCampaignToGallery(
  CampaignExportRun run,
  ExportPlatform platform,
  DesignExportSpec spec,
) async {
  var failed = 0;
  for (final o in run.outputs) {
    try {
      await platform.saveToGallery(
        path: o.file.path,
        displayName: o.archiveName.replaceAll('/', '-'),
        format: spec.format,
      );
    } on Object {
      failed++;
    }
  }
  return failed;
}
