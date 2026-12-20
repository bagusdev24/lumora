import 'package:material_ui/material_ui.dart';

import '../design/design_start.dart';
import '../design/social_workspace.dart';
import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../product/product_workspace_screen.dart';
import '../studios/studio_copy.dart';
import '../studios/studio_registry.dart';
import '../video/video_import_screen.dart';
import '../workspace/workspace_screen.dart';
import 'media_import.dart';
import 'media_model.dart';
import 'media_services.dart';

Route<void> _route(BuildContext context, WidgetBuilder builder) {
  final duration = LumoraMotion.resolve(context, LumoraMotion.normal);
  return PageRouteBuilder<void>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// Opens the import flow above the shell so the editor gets the full screen.
void openMediaImport(BuildContext context, {StudioId studio = StudioId.photo}) {
  if (!studioById(studio).supports(StudioCapability.mediaImport)) return;
  Navigator.of(context, rootNavigator: true).push(
    _route(
      context,
      (_) => studio == StudioId.video
          ? const VideoImportScreen()
          : MediaImportScreen(studio: studio),
    ),
  );
}

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// Shared import runner: one picker call, typed failures, safe ownership.
mixin _ImportRunner<T extends StatefulWidget> on State<T> {
  bool importing = false;
  MediaImportError? failure;
  MediaSource lastSource = MediaSource.photoPicker;

  Future<ImportedMedia?> runImport(MediaSource source) async {
    final importer = MediaServices.of(context);
    final copy = AppLocalizations.of(context)!;
    setState(() {
      importing = true;
      failure = null;
      lastSource = source;
    });
    try {
      final media = await importer.importImage(source);
      if (!mounted) {
        await media.release();
        return null;
      }
      setState(() => importing = false);
      return media;
    } on MediaImportException catch (error) {
      debugPrint('Lumora import: $error');
      if (!mounted) return null;
      setState(() {
        importing = false;
        if (error.error != MediaImportError.cancelled) failure = error.error;
      });
      if (error.error == MediaImportError.cancelled) {
        LumoraSnackbar.show(context, message: copy.importCancelled);
      }
      return null;
    }
  }

  Widget importBusy(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LumoraProgressIndicator(label: copy.importInProgress),
        const SizedBox(height: LumoraSpacing.xs),
        Text(copy.importInProgress),
        const SizedBox(height: LumoraSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LumoraButton(
            label: copy.cancelAction,
            outlined: true,
            onPressed: () => MediaServices.of(context).cancel(),
          ),
        ),
      ],
    );
  }

  Widget? importFailure(BuildContext context, VoidCallback onRetry) {
    final error = failure;
    if (error == null) return null;
    return ImportErrorPanel(error: error, onRetry: onRetry);
  }
}

class ImportErrorPanel extends StatelessWidget {
  const ImportErrorPanel({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final MediaImportError error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final (title, body) = importErrorCopy(
      error,
      copy,
      MediaServices.of(context).limits,
      _locale(context),
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(LumoraRadius.medium),
          border: Border(
            left: BorderSide(color: theme.colorScheme.error, width: 3),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(LumoraSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: LumoraSpacing.xxs),
              Text(body, style: theme.textTheme.bodyMedium),
              const SizedBox(height: LumoraSpacing.sm),
              LumoraButton(
                label: copy.chooseAnotherPhoto,
                outlined: true,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MediaImportScreen extends StatefulWidget {
  const MediaImportScreen({super.key, required this.studio});

  final StudioId studio;

  @override
  State<MediaImportScreen> createState() => _MediaImportScreenState();
}

class _MediaImportScreenState extends State<MediaImportScreen>
    with _ImportRunner {
  Future<void> _import(MediaSource source) async {
    final media = await runImport(source);
    if (media == null || !mounted) return;
    Navigator.of(context).pushReplacement(
      _route(
        context,
        (_) => MediaPreviewScreen(
          media: media,
          source: source,
          studio: widget.studio,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final limits = MediaServices.of(context).limits;
    final error = importFailure(context, () => _import(lastSource));

    return PopScope(
      canPop: !importing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && importing) MediaServices.of(context).cancel();
      },
      child: Scaffold(
        appBar: LumoraAppBar(title: Text(studioCopy(widget.studio, copy).$1)),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  LumoraSpacing.xl,
                  LumoraSpacing.xs,
                  LumoraSpacing.xl,
                  LumoraSpacing.xxl,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      copy.importTitle,
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: LumoraSpacing.xs),
                  Text(
                    copy.importIntro(
                      formatBytes(limits.maxBytes, _locale(context)),
                    ),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: tokens.secondaryText,
                    ),
                  ),
                  const SizedBox(height: LumoraSpacing.xl),
                  if (error != null) ...[
                    error,
                    const SizedBox(height: LumoraSpacing.lg),
                  ],
                  if (importing)
                    importBusy(context)
                  else ...[
                    const Divider(height: 1),
                    ImportSourceRow(
                      icon: Icons.photo_library_outlined,
                      title: copy.importGallery,
                      body: copy.importGalleryBody,
                      onTap: () => _import(MediaSource.photoPicker),
                    ),
                    const Divider(height: 1),
                    ImportSourceRow(
                      icon: Icons.folder_open_outlined,
                      title: copy.importFiles,
                      body: copy.importFilesBody,
                      onTap: () => _import(MediaSource.files),
                    ),
                    const Divider(height: 1),
                    if (widget.studio == StudioId.social) ...[
                      ImportSourceRow(
                        icon: Icons.dashboard_customize_outlined,
                        title: copy.designFromTemplate,
                        body: copy.designFromTemplateBody,
                        onTap: () => startTemplateDesign(context),
                      ),
                      const Divider(height: 1),
                      ImportSourceRow(
                        icon: Icons.crop_square,
                        title: copy.designBlank,
                        body: copy.designBlankBody,
                        onTap: () => startBlankDesign(context),
                      ),
                      const Divider(height: 1),
                    ],
                  ],
                  const SizedBox(height: LumoraSpacing.xxl),
                  ImportPrivacyNote(
                    title: copy.importPrivacyTitle,
                    body: copy.importPrivacyBody,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ImportSourceRow extends StatelessWidget {
  const ImportSourceRow({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '$title. $body',
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.md),
            child: Row(
              children: [
                Icon(icon, size: 28, color: tokens.activeIcon),
                const SizedBox(width: LumoraSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleLarge),
                      const SizedBox(height: LumoraSpacing.xxs),
                      Text(
                        body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LumoraSpacing.xs),
                Icon(Icons.chevron_right, color: tokens.activeIcon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ImportPrivacyNote extends StatelessWidget {
  const ImportPrivacyNote({super.key, required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline, size: 20, color: tokens.activeIcon),
          const SizedBox(width: LumoraSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: LumoraSpacing.xxs),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows the imported photo with metadata that was actually extracted.
class MediaPreviewScreen extends StatefulWidget {
  const MediaPreviewScreen({
    super.key,
    required this.media,
    required this.source,
    this.studio = StudioId.photo,
  });

  final ImportedMedia media;
  final MediaSource source;

  /// The studio whose editor opens after the preview.
  final StudioId studio;

  @override
  State<MediaPreviewScreen> createState() => _MediaPreviewScreenState();
}

class _MediaPreviewScreenState extends State<MediaPreviewScreen>
    with _ImportRunner {
  late ImportedMedia _media = widget.media;
  bool _transferred = false;

  @override
  void initState() {
    super.initState();
    lastSource = widget.source;
  }

  @override
  void dispose() {
    if (!_transferred) _media.release();
    super.dispose();
  }

  Future<void> _replace() async {
    final next = await runImport(lastSource);
    if (next == null || !mounted) return;
    final previous = _media;
    setState(() => _media = next);
    await previous.release();
  }

  void _openWorkspace() {
    _transferred = true;
    final media = _media;
    Navigator.of(context).pushReplacement(
      _route(
        context,
        (_) => widget.studio == StudioId.social
            ? SocialWorkspace(media: media)
            : widget.studio == StudioId.product
            ? ProductWorkspaceScreen(media: media)
            : CreativeWorkspaceScreen(media: media),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final source = _media.source;
    final error = importFailure(context, _replace);

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          source.displayName ?? copy.untitledPhoto,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: LumoraSpacing.md),
        _MetadataList(source: source),
        const SizedBox(height: LumoraSpacing.lg),
        ImportPrivacyNote(
          title: copy.importPrivacyTitle,
          body: copy.privateCopyNote,
        ),
        const SizedBox(height: LumoraSpacing.xl),
        if (error != null) ...[error, const SizedBox(height: LumoraSpacing.md)],
        if (importing)
          importBusy(context)
        else ...[
          LumoraButton(
            label: copy.openWorkspace,
            icon: Icons.tune,
            onPressed: _openWorkspace,
          ),
          const SizedBox(height: LumoraSpacing.xs),
          LumoraButton(
            label: copy.replacePhoto,
            outlined: true,
            onPressed: _replace,
          ),
        ],
      ],
    );

    return PopScope(
      canPop: !importing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && importing) MediaServices.of(context).cancel();
      },
      child: Scaffold(
        appBar: LumoraAppBar(
          title: Text(copy.previewTitle),
          actions: [
            LumoraIconButton(
              icon: Icons.close,
              label: copy.cancelAction,
              onPressed: importing ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= 720 &&
                  MediaQuery.textScalerOf(context).scale(16) <= 24;
              final canvas = _PreviewCanvas(media: _media);
              if (wide) {
                return Row(
                  children: [
                    Expanded(child: canvas),
                    SizedBox(
                      width: 380,
                      child: ListView(
                        padding: const EdgeInsets.all(LumoraSpacing.xl),
                        children: [details],
                      ),
                    ),
                  ],
                );
              }
              return ListView(
                children: [
                  SizedBox(
                    height: (constraints.maxHeight * 0.5).clamp(200, 560),
                    child: canvas,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(LumoraSpacing.xl),
                    child: details,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PreviewCanvas extends StatelessWidget {
  const _PreviewCanvas({required this.media});
  final ImportedMedia media;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return ColoredBox(
      color: LumoraEditorColors.canvas(Theme.of(context).brightness),
      child: Padding(
        padding: const EdgeInsets.all(LumoraSpacing.md),
        child: Semantics(
          image: true,
          label:
              '${copy.previewImageLabel}: '
              '${media.source.displayName ?? copy.untitledPhoto}',
          child: RawImage(
            image: media.preview,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

class _MetadataList extends StatelessWidget {
  const _MetadataList({required this.source});
  final SourceMedia source;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final locale = _locale(context);
    final orientation = source.exifOrientation;
    final rows = [
      (
        copy.metaDimensions,
        copy.dimensionsValue(
          formatCount(source.pixelWidth, locale),
          formatCount(source.pixelHeight, locale),
        ),
      ),
      (copy.metaFormat, source.format.label),
      (copy.metaSize, formatBytes(source.byteSize, locale)),
      if (orientation != null && orientation != 1)
        (copy.metaOrientation, copy.orientationCorrected),
    ];
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Column(
      children: [
        for (final (label, value) in rows)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: LumoraSpacing.md),
                  Flexible(
                    flex: 2,
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
