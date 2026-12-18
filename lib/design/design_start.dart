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
import 'design_asset.dart';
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

/// Copies an image made by another studio into a self-contained layer. The new
/// design keeps no reference to the source project or file.
Future<DesignDocument> designFromImage(
  File image, {
  void Function(int width, int height)? onReduced,
}) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(image.path);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? decoded;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final wide = descriptor.width >= descriptor.height;
    final edge = descriptor.width > descriptor.height
        ? descriptor.width
        : descriptor.height;
    final limit = edge > 1600 ? 1600 : null;
    codec = await descriptor.instantiateCodec(
      targetWidth: wide ? limit : null,
      targetHeight: wide ? null : limit,
    );
    decoded = (await codec.getNextFrame()).image;
    final asset = await DesignAsset.fit(decoded);
    final (w, h) = DesignAsset.dimensions(asset);
    if (w < descriptor.width || h < descriptor.height) onReduced?.call(w, h);
    return DesignDocument(
      format: DesignFormat.post,
      background: 0xffffffff,
      layers: [
        DesignLayer(
          kind: LayerKind.asset,
          asset: asset,
          width: .86,
          height: .86,
        ),
      ],
    );
  } finally {
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

Future<void> startBlankDesign(BuildContext context) => startDesign(
  context,
  () async => DesignDocument(
    format: DesignFormat.post,
    background: 0xffffffff,
    layers: const [],
  ),
);

Future<void> startTemplateDesign(BuildContext context) async {
  final language = Localizations.localeOf(context).languageCode;
  final template = await chooseTemplate(context);
  if (template == null || !context.mounted) return;
  await startDesign(context, () async => template.build(language));
}

/// Opens the editor on [page]. Nothing is saved until the first edit or Save.
Future<void> startDesign(
  BuildContext context,
  Future<DesignDocument> Function() page,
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
  try {
    final document = await page();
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
        (_) => SocialWorkspace(media: media, initial: document),
      ),
    );
    // A saved project moved the file away; otherwise it is ours to remove.
    if (await placeholder.exists()) await placeholder.delete();
  } on Object catch (error) {
    debugPrint('Lumora: design start failed: ${error.runtimeType}');
    messenger.showSnackBar(SnackBar(content: Text(copy.designFailure)));
    if (file != null && await file.exists()) await file.delete();
  }
}
