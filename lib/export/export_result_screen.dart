/// The encoded export, with explicit gallery and share actions.
library;

import 'package:material_ui/material_ui.dart';

import '../design/design_start.dart';
import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart';
import '../projects/project_screens.dart';
import '../projects/project_services.dart';
import 'export_job.dart';
import 'export_platform.dart';

enum _GalleryState { idle, saving, saved, failed }

class ExportResultScreen extends StatefulWidget {
  const ExportResultScreen({
    super.key,
    required this.result,
    required this.projectId,
    required this.recordAt,
    required this.fromWorkspace,
    this.elapsed,
  });

  final ExportResult result;
  final String projectId;

  /// Identifies this export in the project's history.
  final DateTime recordAt;
  final bool fromWorkspace;

  /// Measured export duration, shown for transparency.
  final Duration? elapsed;

  @override
  State<ExportResultScreen> createState() => _ExportResultScreenState();
}

class _ExportResultScreenState extends State<ExportResultScreen> {
  DeviceResources? _resources;
  _GalleryState _gallery = _GalleryState.idle;
  bool _sharing = false;
  bool _transferring = false;
  bool _shareOpened = false;
  bool _shareFailed = false;

  Future<void> _useInSocial() async {
    setState(() => _transferring = true);
    final copy = AppLocalizations.of(context)!;
    await startDesign(
      context,
      (vault) => designFromImage(
        widget.result.file,
        vault,
        // Larger than a design keeps: the person decides, with the sizes.
        confirmReduced: (w, h, kw, kh) async =>
            mounted &&
            await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(copy.designReduceTitle),
                    content: Text(copy.designReduceBody(w, h, kw, kh)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(copy.cancelAction),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(copy.designReduceAction),
                      ),
                    ],
                  ),
                ) ==
                true,
      ),
    );
    if (mounted) setState(() => _transferring = false);
  }

  @override
  void initState() {
    super.initState();
    _loadResources();
  }

  Future<void> _loadResources() async {
    final platform = ProjectServices.read(context)!.platform;
    DeviceResources resources;
    try {
      resources = await platform.resources();
    } on Object {
      resources = const DeviceResources(
        availableMemory: null,
        freeStorage: null,
      );
    }
    if (mounted) setState(() => _resources = resources);
  }

  /// Saved is shown only after the platform confirms the gallery entry was
  /// published.
  Future<void> _saveToGallery() async {
    if (_gallery == _GalleryState.saving || _gallery == _GalleryState.saved) {
      return;
    }
    final services = ProjectServices.read(context)!;
    setState(() => _gallery = _GalleryState.saving);
    try {
      await services.platform.saveToGallery(
        path: widget.result.file.path,
        displayName: widget.result.fileName,
        format: widget.result.format,
      );
    } on Object catch (error) {
      debugPrint('Lumora: gallery save failed: ${error.runtimeType}');
      if (mounted) setState(() => _gallery = _GalleryState.failed);
      return;
    }
    if (!mounted) return;
    setState(() => _gallery = _GalleryState.saved);
    final library = services.notifier!;
    final project = library.byId(widget.projectId);
    if (project == null) return;
    try {
      await library.save(
        project.copyWith(
          exports: [
            for (final record in project.exports)
              record.at == widget.recordAt ? record.markSaved() : record,
          ],
        ),
      );
    } on Object catch (error) {
      debugPrint('Lumora: export record update failed: ${error.runtimeType}');
    }
  }

  /// Opens the Android share sheet. Lumora never picks a recipient and can't
  /// know whether anything was sent.
  Future<void> _share() async {
    if (_sharing) return;
    final platform = ProjectServices.read(context)!.platform;
    setState(() {
      _sharing = true;
      _shareFailed = false;
    });
    try {
      await platform.share(
        path: widget.result.file.path,
        format: widget.result.format,
      );
      if (mounted) setState(() => _shareOpened = true);
    } on Object catch (error) {
      debugPrint('Lumora: share failed: ${error.runtimeType}');
      if (mounted) setState(() => _shareFailed = true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _continueEditing() {
    if (widget.fromWorkspace) {
      Navigator.of(context).pop();
      return;
    }
    final library = ProjectServices.read(context)!.notifier!;
    final project = library.byId(widget.projectId);
    if (project == null) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    openProject(navigator.context, project);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final result = widget.result;
    final resources = _resources;
    final gallerySupported = resources?.gallerySupported ?? false;
    final shareSupported = resources?.shareSupported ?? false;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: tokens.secondaryText,
    );

    final preview = ColoredBox(
      color: LumoraEditorColors.canvas(theme.brightness),
      child: Padding(
        padding: const EdgeInsets.all(LumoraSpacing.md),
        child: Center(
          child: Image.file(
            result.file,
            fit: BoxFit.contain,
            semanticLabel: copy.exportedImageLabel(result.fileName),
            errorBuilder: (_, _, _) => Text(
              copy.exportPreviewUnavailable,
              style: const TextStyle(color: LumoraColors.frostWhite),
            ),
          ),
        ),
      ),
    );

    final statusLines = <String>[
      copy.exportReady,
      if (_gallery == _GalleryState.saved) copy.gallerySaved,
      if (_shareOpened) copy.shareSheetOpened,
    ];

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          result.fileName,
          style: theme.textTheme.titleLarge,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(
          [
            copy.pixelSize(
              formatCount(result.width, locale),
              formatCount(result.height, locale),
            ),
            result.format.label,
            formatBytes(result.byteSize, locale),
          ].join(', '),
          style: secondary,
        ),
        const SizedBox(height: LumoraSpacing.md),
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in statusLines)
                Padding(
                  padding: const EdgeInsets.only(bottom: LumoraSpacing.xxs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check, size: 18, color: tokens.action),
                      const SizedBox(width: LumoraSpacing.xs),
                      Expanded(child: Text(line)),
                    ],
                  ),
                ),
              if (_gallery == _GalleryState.failed)
                Text(
                  copy.galleryFailed,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (_shareFailed)
                Text(
                  copy.shareFailed,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
            ],
          ),
        ),
        const SizedBox(height: LumoraSpacing.md),
        LumoraButton(
          label: switch (_gallery) {
            _GalleryState.saving => copy.gallerySaving,
            _GalleryState.saved => copy.gallerySavedShort,
            _ => copy.saveToGallery,
          },
          icon: _gallery == _GalleryState.saved
              ? Icons.check
              : Icons.download_outlined,
          onPressed:
              gallerySupported &&
                  _gallery != _GalleryState.saving &&
                  _gallery != _GalleryState.saved
              ? _saveToGallery
              : null,
        ),
        if (resources != null && !gallerySupported) ...[
          const SizedBox(height: LumoraSpacing.xxs),
          Text(copy.galleryUnsupported, style: secondary),
        ],
        const SizedBox(height: LumoraSpacing.xs),
        LumoraButton(
          label: copy.shareAction,
          icon: Icons.share_outlined,
          outlined: true,
          onPressed: shareSupported && !_sharing ? _share : null,
        ),
        const SizedBox(height: LumoraSpacing.xxs),
        Text(copy.shareNote, style: secondary),
        const SizedBox(height: LumoraSpacing.md),
        const Divider(),
        Wrap(
          spacing: LumoraSpacing.xs,
          children: [
            TextButton(
              onPressed: _continueEditing,
              child: Text(copy.continueEditing),
            ),
            TextButton(
              onPressed: () => ProjectServices.showProjects(context),
              child: Text(copy.backToProjects),
            ),
            // The design gets its own copy of this image; it is not linked
            // to this export or its project.
            TextButton(
              onPressed: _transferring ? null : _useInSocial,
              child: Text(copy.designUseInSocial),
            ),
          ],
        ),
        const SizedBox(height: LumoraSpacing.sm),
        Text(copy.exportTemporaryNote, style: theme.textTheme.bodySmall),
      ],
    );

    return Scaffold(
      appBar: LumoraAppBar(title: Text(copy.exportDoneTitle)),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 840 ||
                (constraints.maxWidth >= 600 &&
                    constraints.maxWidth > constraints.maxHeight);
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: preview),
                  SizedBox(
                    width: constraints.maxWidth >= 840 ? 400 : 320,
                    child: ListView(
                      padding: const EdgeInsets.all(LumoraSpacing.md),
                      children: [details],
                    ),
                  ),
                ],
              );
            }
            return ListView(
              children: [
                SizedBox(height: constraints.maxHeight * 0.45, child: preview),
                Padding(
                  padding: const EdgeInsets.all(LumoraSpacing.md),
                  child: details,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
