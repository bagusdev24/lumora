/// Entry points that open Social Studio without picking a photo first.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../export/export_screen.dart' show exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart';
import '../projects/project_services.dart';
import '../projects/project_store.dart' show ProjectStore;
import 'design_assets.dart';
import 'design_document.dart';
import 'design_renderer.dart';
import 'design_template_screen.dart';
import 'social_workspace.dart';

/// A neutral picture that stands in for the project photo until it is replaced.
Future<File> writePlaceholderSource(Directory directory) async {
  final image = await DesignRenderer(
    DesignDocument.post(),
    null,
    const {},
    placeholders: true,
  ).render();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await directory.create(recursive: true);
    final file = File('${directory.path}/blank-${ProjectStore.newId()}.media');
    await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
    return file;
  } finally {
    image.dispose();
  }
}

/// Copies an image made by another studio into the new design's own files.
/// The original bytes are kept, and the design keeps no reference to the
/// source project or file.
Future<DesignDocument?> designFromImage(
  File image,
  AssetVault vault, {
  Future<bool> Function(int width, int height, int keptWidth, int keptHeight)?
  confirmReduced,
}) async {
  String asset;
  try {
    asset = await vault.adoptFile(image);
  } on AssetRejected catch (e) {
    // Exports can be larger than a design keeps. Never shrink silently.
    if (e.reason != 'dimensions' && e.reason != 'size') rethrow;
    final (w, h) = await AssetVault.measure(image);
    final (kw, kh) = AssetVault.reducedSize(w, h);
    if (confirmReduced == null || !await confirmReduced(w, h, kw, kh)) {
      return null;
    }
    asset = await vault.adoptReduced(image, kw, kh);
  }
  return DesignDocument(
    format: DesignFormat.post,
    background: 0xffffffff,
    layers: [
      DesignLayer(kind: LayerKind.asset, asset: asset, width: .86, height: .86),
    ],
  );
}

Future<void> startBlankDesign(BuildContext context) => startDesign(
  context,
  (_) async => DesignDocument(
    format: DesignFormat.post,
    background: 0xffffffff,
    layers: const [],
  ),
);

Future<void> startTemplateDesign(BuildContext context) async {
  final language = Localizations.localeOf(context).languageCode;
  final template = await chooseTemplate(context);
  if (template == null || !context.mounted) return;
  await startDesign(context, (_) async => template.build(language));
}

/// Opens the editor on [page]. Nothing is saved until the first edit or Save.
Future<void> startDesign(
  BuildContext context,

  /// Null cancels quietly, for example when a person declines a smaller copy.
  Future<DesignDocument?> Function(AssetVault vault) page,
) async {
  final library = ProjectServices.read(context)?.notifier;
  final env = library?.environment;
  final copy = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final importer = MediaServices.of(context);
  if (env == null) {
    messenger.showSnackBar(SnackBar(content: Text(copy.designFailure)));
    return;
  }
  File? file;
  AssetVault? vault;
  try {
    // Images live here until the first save moves them into the project.
    vault = AssetVault(library!.pendingAssets());
    final document = await page(vault);
    if (document == null) {
      if (await vault.home.exists()) await vault.home.delete(recursive: true);
      return;
    }
    file = await writePlaceholderSource(env.exportsDir);
    final media = await importer.openOwned(file.path, displayName: 'Lumora');
    if (!navigator.mounted) {
      await media.release();
      return;
    }
    final placeholder = file;
    await navigator.push(
      exportRoute<void>(
        navigator.context,
        (_) => SocialWorkspace(media: media, initial: document, vault: vault),
      ),
    );
    // A saved project moved the file away; otherwise it is ours to remove.
    if (await placeholder.exists()) await placeholder.delete();
  } on Object catch (error) {
    debugPrint('Lumora: design start failed: ${error.runtimeType}');
    messenger.showSnackBar(SnackBar(content: Text(copy.designFailure)));
    if (file != null && await file.exists()) await file.delete();
    final pending = vault?.home;
    if (pending != null && await pending.exists()) {
      await pending.delete(recursive: true);
    }
  }
}
