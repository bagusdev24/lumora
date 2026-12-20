/// Project library: the Projects tab, Home's recent projects, project
/// actions, details, and storage management.
library;

import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../discovery/discovery_widgets.dart';
import '../export/export_job.dart';
import '../export/export_screen.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/import_screens.dart';
import '../media/media_services.dart';
import '../product/product_export_screen.dart';
import '../product/product_mask.dart';
import '../product/product_mask_store.dart';
import '../product/product_segmentation.dart';
import '../product/product_workspace_screen.dart';
import '../design/design_project.dart' show upgradeDesign;
import '../design/social_workspace.dart';
import '../video/video_asset.dart' show VideoLimits;
import '../video/video_copy.dart';
import '../video/video_export_screen.dart';
import '../video/video_workspace.dart';
import '../workspace/workspace_screen.dart';
import 'project_library.dart';
import 'project_model.dart';
import 'project_services.dart';
import 'project_store.dart';

/// Opens a saved project in the editor. Its private source is decoded and
/// checked against the saved dimensions before the editor opens.
Future<bool> openProject(
  BuildContext context,
  Project project, {
  bool exportDesign = false,
}) async {
  final services = ProjectServices.read(context);
  final library = services?.notifier;
  if (library == null) return false;
  final copy = AppLocalizations.of(context)!;
  final importer = MediaServices.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  if (project.studio == ProjectStudio.video) {
    try {
      final opened = await library.openDesign(project.id);
      library.dismissRecovery(project.id);
      if (!navigator.mounted) return false;
      navigator.push(
        exportRoute<void>(
          navigator.context,
          (_) => VideoWorkspace(project: opened),
        ),
      );
      return true;
    } on Object catch (error) {
      debugPrint('Lumora: video open failed: ${error.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(copy.projectOpenFailed)));
      return false;
    }
  }
  try {
    final media = await importer.openOwned(
      library.sourceFile(project.id).path,
      displayName: project.title,
    );
    final source = media.source;
    if (source.pixelWidth != project.source.width ||
        source.pixelHeight != project.source.height) {
      await media.release();
      throw const FormatException('source dimensions changed');
    }
    var opened = project;
    var postponed = false;
    if (project.studio == ProjectStudio.social) {
      try {
        opened = await library.openDesign(project.id);
      } on Object {
        await media.release();
        rethrow;
      }
      try {
        opened = await upgradeDesign(library, opened);
      } on Object catch (error) {
        // The old manifest is untouched and still opens; retried next time.
        debugPrint('Lumora: design upgrade postponed: ${error.runtimeType}');
        postponed = true;
      }
    }
    MaskDocument? mask;
    if (project.product case final product?) {
      try {
        mask = await ProductMaskStore(library.store!.root)
            .readDocument(project.id, product.maskFile);
      } on Object catch (error) {
        debugPrint('Lumora: product mask unreadable: ${error.runtimeType}');
        // Never replaced silently: the person chooses to start again, and the
        // damaged file is only superseded by the next saved edit.
        final restart = navigator.mounted
            ? await LumoraDialog.show<bool>(
                navigator.context,
                title: copy.productMaskDamagedTitle,
                content: Text(copy.productMaskDamagedBody),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(navigator.context).pop(false),
                    child: Text(copy.cancelAction),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(navigator.context).pop(true),
                    child: Text(copy.productMaskDamagedAction),
                  ),
                ],
              )
            : false;
        if (restart != true) {
          await media.release();
          return false;
        }
        final (w, h) = maskWorkingSize(
          media.source.pixelWidth,
          media.source.pixelHeight,
        );
        mask = MaskDocument(
          initialCoverage(),
          workingWidth: w,
          workingHeight: h,
        );
      }
    }
    library.dismissRecovery(project.id);
    if (!navigator.mounted) {
      await media.release();
      return false;
    }
    if (postponed) {
      messenger.showSnackBar(SnackBar(content: Text(copy.designUpgradeLater)));
    }
    navigator.push(
      exportRoute<void>(
        navigator.context,
        (_) => project.studio == ProjectStudio.social
            ? SocialWorkspace(
                media: media,
                project: opened,
                exportOnOpen: exportDesign,
              )
            : project.studio == ProjectStudio.product
            ? ProductWorkspaceScreen(media: media, project: project, mask: mask)
            : CreativeWorkspaceScreen(media: media, project: project),
      ),
    );
    return true;
  } on Object catch (error) {
    debugPrint('Lumora: project open failed: ${error.runtimeType}');
    messenger.showSnackBar(SnackBar(content: Text(copy.projectOpenFailed)));
    return false;
  }
}

void openProjectExport(BuildContext context, Project project) {
  if (project.studio == ProjectStudio.social) {
    openProject(context, project, exportDesign: true);
    return;
  }
  Navigator.of(context, rootNavigator: true).push(
    exportRoute<void>(
      context,
      (_) => switch (project.studio) {
        ProjectStudio.video => VideoExportScreen(projectId: project.id),
        ProjectStudio.product => ProductExportScreen(projectId: project.id),
        _ => ExportScreen(projectId: project.id),
      },
    ),
  );
}

void openProjectStorage(BuildContext context) =>
    openDiscovery(context, (_) => const ProjectStorageScreen());

String _editedLabel(Project project, BuildContext context) {
  final copy = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final local = project.updatedAt.toLocal();
  final now = DateTime.now();
  final sameDay =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  final when = sameDay
      ? DateFormat.jm(locale).format(local)
      : DateFormat.yMMMd(locale).format(local);
  return copy.projectEdited(when);
}

/// The saved, processed thumbnail on a neutral surface.
class ProjectThumbnail extends StatelessWidget {
  const ProjectThumbnail({
    super.key,
    required this.project,
    this.aspectRatio = 4 / 3,
  });

  final Project project;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final library = ProjectServices.of(context);
    final theme = Theme.of(context);
    final missing = library.hasMissingSource(project.id);
    final placeholder = Center(
      child: Icon(
        missing
            ? Icons.broken_image_outlined
            : project.video != null
            ? Icons.movie_outlined
            : Icons.image_outlined,
        color: theme.brightness == Brightness.dark
            ? LumoraEditorColors.cropGuide
            : const Color(0x99000000),
      ),
    );
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: ColoredBox(
          color: LumoraEditorColors.canvas(theme.brightness),
          child: missing
              ? placeholder
              : Image.file(
                  library.thumbnailFile(project.id),
                  key: ValueKey(library.thumbnailVersion(project.id)),
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  cacheWidth: 512,
                  errorBuilder: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.list});

  final Project project;

  /// List rows put the thumbnail beside the text.
  final bool list;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final library = ProjectServices.of(context);
    final missing = library.hasMissingSource(project.id);
    final status = missing
        ? copy.projectSourceMissing
        : _editedLabel(project, context);
    final subtitle = project.video != null
        ? '${copy.videoShortcut} · '
              '${formatTimecode(project.video!.durationUs, tenths: false)} · '
              '$status'
        : project.studio == ProjectStudio.social
        ? '${copy.socialShortcut} · $status'
        : project.studio == ProjectStudio.product
        ? '${copy.studioProductBadge} · $status'
        : status;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          project.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: missing ? theme.colorScheme.error : tokens.secondaryText,
          ),
        ),
      ],
    );
    final more = LumoraIconButton(
      icon: Icons.more_vert,
      label: copy.projectActionsFor(project.title),
      onPressed: () => showProjectActions(context, project),
    );
    final open = Semantics(
      button: true,
      label: '${project.title}, $subtitle',
      excludeSemantics: true,
      onTap: missing ? null : () => openProject(context, project),
      child: InkWell(
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        onTap: missing
            ? () => showProjectActions(context, project)
            : () => openProject(context, project),
        child: list
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xs),
                child: Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: ProjectThumbnail(project: project),
                    ),
                    const SizedBox(width: LumoraSpacing.sm),
                    Expanded(child: text),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProjectThumbnail(project: project),
                  Padding(
                    padding: const EdgeInsets.only(top: LumoraSpacing.xs),
                    child: text,
                  ),
                ],
              ),
      ),
    );
    if (list) {
      return Row(
        children: [
          Expanded(child: open),
          more,
        ],
      );
    }
    return Stack(
      children: [
        open,
        PositionedDirectional(
          top: 0,
          end: 0,
          // The mark is small, the touch target stays full size.
          child: Stack(
            alignment: Alignment.center,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: LumoraEditorColors.cropScrim,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: LumoraSpacing.xl),
              ),
              IconTheme(
                data: const IconThemeData(color: LumoraColors.frostWhite),
                child: more,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> showProjectActions(BuildContext context, Project project) {
  final copy = AppLocalizations.of(context)!;
  final library = ProjectServices.read(context)!.notifier!;
  final missing = library.hasMissingSource(project.id);
  return LumoraBottomSheet.show<void>(
    context,
    builder: (sheet) {
      void run(void Function() action) {
        Navigator.of(sheet).pop();
        action();
      }

      Widget tile(
        IconData icon,
        String label,
        VoidCallback? onTap, {
        bool destructive = false,
      }) {
        final color = destructive ? Theme.of(sheet).colorScheme.error : null;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: LumoraSpacing.touchTarget,
          leading: Icon(icon, color: color),
          title: Text(label, style: TextStyle(color: color)),
          enabled: onTap != null,
          onTap: onTap,
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            project.title,
            style: Theme.of(sheet).textTheme.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: LumoraSpacing.xs),
          tile(
            Icons.edit_outlined,
            copy.openAction,
            missing ? null : () => run(() => openProject(context, project)),
          ),
          tile(
            Icons.ios_share,
            copy.exportAction,
            missing
                ? null
                : () => run(() => openProjectExport(context, project)),
          ),
          tile(
            Icons.drive_file_rename_outline,
            copy.renameAction,
            () => run(() => _rename(context, project)),
          ),
          tile(
            Icons.copy_outlined,
            copy.duplicateAction,
            missing ? null : () => run(() => _duplicate(context, project)),
          ),
          tile(
            Icons.info_outline,
            copy.projectDetails,
            () => run(() => _showDetails(context, project)),
          ),
          tile(
            Icons.delete_outline,
            copy.deleteAction,
            () => run(() => _delete(context, project.id, project.title)),
            destructive: true,
          ),
        ],
      );
    },
  );
}

Future<void> _rename(BuildContext context, Project project) async {
  final copy = AppLocalizations.of(context)!;
  final library = ProjectServices.read(context)!.notifier!;
  final title = await showDialog<String>(
    context: context,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (_) => _RenameDialog(initial: project.title),
  );
  if (title == null || !context.mounted) return;
  if (cleanProjectTitle(title).isEmpty) {
    LumoraSnackbar.show(context, message: copy.projectNameRequired);
    return;
  }
  try {
    await library.rename(project, title);
  } on Object {
    if (context.mounted) {
      LumoraSnackbar.show(context, message: copy.projectActionFailed);
    }
  }
}

/// Owns its text controller so it outlives the closing animation.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});
  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(copy.renameProject),
      scrollable: true,
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: Project.maxTitleLength,
        decoration: InputDecoration(labelText: copy.projectName),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(copy.cancelAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(copy.renameAction),
        ),
      ],
    );
  }
}

Future<void> _duplicate(BuildContext context, Project project) async {
  final copy = AppLocalizations.of(context)!;
  final library = ProjectServices.read(context)!.notifier!;
  if (project.studio == ProjectStudio.video) {
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => _CopyDialog(project),
    );
    if (message != null && context.mounted) {
      LumoraSnackbar.show(context, message: message);
    }
    return;
  }
  try {
    await library.duplicate(project, copy.projectCopyTitle(project.title));
    if (context.mounted) {
      LumoraSnackbar.show(context, message: copy.projectDuplicated);
    }
  } on Object {
    if (context.mounted) {
      LumoraSnackbar.show(context, message: copy.projectActionFailed);
    }
  }
}

/// Copies a video project: checks the space, shows progress and can be
/// stopped. Closes with the message to show.
class _CopyDialog extends StatefulWidget {
  const _CopyDialog(this.project);
  final Project project;

  @override
  State<_CopyDialog> createState() => _CopyDialogState();
}

class _CopyDialogState extends State<_CopyDialog> {
  int _total = 0, _copied = 0;
  bool _cancelled = false, _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run();
  }

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  Future<void> _run() async {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final services = ProjectServices.read(context)!;
    final library = services.notifier!;
    final navigator = Navigator.of(context);
    String message;
    try {
      final total = await library.assetBytes(widget.project.id);
      if (mounted) setState(() => _total = total);
      final free = (await services.platform.resources()).freeStorage;
      if (free != null && free < total + VideoLimits.storageReserve) {
        message = copy.vidDuplicateNoSpace(formatBytes(total, locale));
      } else {
        await library.duplicate(
          widget.project,
          copy.projectCopyTitle(widget.project.title),
          onCopied: (bytes) {
            if (mounted) setState(() => _copied = bytes);
          },
          cancelled: () => _cancelled,
        );
        message = copy.projectDuplicated;
      }
    } on CopyCancelled {
      message = copy.vidDuplicateCancelled;
    } on Object catch (error) {
      debugPrint('Lumora: project copy failed: ${error.runtimeType}');
      message = copy.projectActionFailed;
    }
    if (mounted) navigator.pop(message);
  }

  void _cancel() => setState(() => _cancelled = true);

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_cancelled) _cancel();
      },
      child: AlertDialog(
        scrollable: true,
        // On the dark dialog surface the progress track would disappear.
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(copy.vidDuplicating),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LumoraProgressIndicator(
              label: copy.vidDuplicating,
              value: _copied == 0 || _total == 0
                  ? null
                  : (_copied / _total).clamp(0, 1).toDouble(),
            ),
            const SizedBox(height: LumoraSpacing.xs),
            if (_total > 0)
              Text(
                copy.vidCopyingOf(
                  formatBytes(_copied, locale),
                  formatBytes(_total, locale),
                ),
              ),
          ],
        ),
        actions: [
          LumoraButton(
            label: copy.cancelAction,
            outlined: true,
            onPressed: _cancelled ? null : _cancel,
          ),
        ],
      ),
    );
  }
}

Future<void> _delete(BuildContext context, String id, String title) async {
  final copy = AppLocalizations.of(context)!;
  final library = ProjectServices.read(context)!.notifier!;
  final confirmed = await LumoraDialog.show<bool>(
    context,
    title: copy.deleteProjectTitle(title),
    content: Text(copy.deleteProjectBody),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(copy.cancelAction),
      ),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
        ),
        onPressed: () => Navigator.of(context).pop(true),
        child: Text(copy.deleteAction),
      ),
    ],
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await library.delete(id);
    if (context.mounted) {
      LumoraSnackbar.show(context, message: copy.projectDeleted);
    }
  } on Object {
    if (context.mounted) {
      LumoraSnackbar.show(context, message: copy.projectActionFailed);
    }
  }
}

Future<void> _showDetails(BuildContext context, Project project) {
  final copy = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final date = DateFormat.yMMMd(locale).add_jm();
  final video = project.video;
  final last = project.exports.isEmpty ? null : project.exports.first;
  final rows = <(String, String)>[
    (copy.detailCreated, date.format(project.createdAt.toLocal())),
    (copy.detailModified, date.format(project.updatedAt.toLocal())),
    (
      copy.detailOriginal,
      video != null
          ? '${copy.vidClipCount(video.clips.length)}, '
                '${formatTimecode(video.durationUs)}, '
                '${formatBytes(video.assets.fold(0, (sum, a) => sum + a.info.byteSize), locale)}'
          : '${copy.pixelSize(formatCount(project.source.width, locale), formatCount(project.source.height, locale))}, '
                '${project.source.format.label}, ${formatBytes(project.source.byteSize, locale)}',
    ),
    (
      copy.detailLastExport,
      last == null
          ? copy.detailNever
          : '${date.format(last.at.toLocal())}, ${last.format.label}, '
                '${copy.pixelSize(formatCount(last.width, locale), formatCount(last.height, locale))}'
                '${last.savedToGallery ? ', ${copy.gallerySavedShort}' : ''}',
    ),
    (copy.detailExports, formatCount(project.exports.length, locale)),
  ];
  return LumoraBottomSheet.show<void>(
    context,
    builder: (sheet) {
      final theme = Theme.of(sheet);
      final tokens = LumoraThemeTokens.of(sheet);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(project.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: LumoraSpacing.md),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: LumoraSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tokens.secondaryText,
                    ),
                  ),
                  Text(value, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          Text(
            video != null ? copy.vidProjectNote : copy.projectPrivateNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
        ],
      );
    },
  );
}

enum ProjectSort { modified, created, name }

/// The Projects tab.
class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  final _search = TextEditingController();
  String _query = '';
  ProjectSort _sort = ProjectSort.modified;
  bool _list = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Project> _visible(List<Project> projects) {
    final query = _query.trim().toLowerCase();
    final list = [
      for (final p in projects)
        if (query.isEmpty || p.title.toLowerCase().contains(query)) p,
    ];
    switch (_sort) {
      case ProjectSort.modified:
        break;
      case ProjectSort.created:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case ProjectSort.name:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final library = ProjectServices.of(context);
    final header = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: LumoraSpacing.sm,
      runSpacing: LumoraSpacing.xs,
      children: [
        DiscoveryHeading(copy.projectsNav, large: true),
        LumoraButton(
          label: copy.newProject,
          icon: Icons.add,
          onPressed: () => openMediaImport(context),
        ),
      ],
    );
    final slivers = <Widget>[SliverToBoxAdapter(child: header)];
    if (!library.loaded) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: LumoraSpacing.md),
            child: LumoraLoadingSkeleton(
              label: copy.projectsLoading,
              height: 160,
            ),
          ),
        ),
      );
    } else if (library.failed) {
      slivers.add(
        SliverToBoxAdapter(
          child: LumoraErrorState(
            title: copy.projectsLoadFailedTitle,
            message: copy.projectsLoadFailedBody,
            onRetry: library.load,
          ),
        ),
      );
    } else if (library.projects.isEmpty && library.damaged.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: ProjectsEmptyView(
            onNewProject: () => openMediaImport(context),
          ),
        ),
      );
    } else {
      final visible = _visible(library.projects);
      slivers
        ..add(
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: LumoraSpacing.md),
              child: LumoraSearchBar(
                label: copy.searchProjects,
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
          ),
        )
        ..add(SliverToBoxAdapter(child: _controls(copy)))
        ..add(
          const SliverToBoxAdapter(child: SizedBox(height: LumoraSpacing.sm)),
        );
      if (visible.isEmpty && library.projects.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: LumoraEmptyState(
              title: copy.noProjectMatches,
              message: copy.noProjectMatchesBody,
              icon: Icons.search_off,
            ),
          ),
        );
      } else if (_list) {
        slivers.add(
          SliverList.builder(
            itemCount: visible.length,
            itemBuilder: (context, i) =>
                _ProjectCard(project: visible[i], list: true),
          ),
        );
      } else {
        slivers.add(
          DiscoveryGrid<Project>(
            items: visible,
            minimumWidth: 160,
            maxColumns: 5,
            itemBuilder: (context, project) =>
                _ProjectCard(project: project, list: false),
          ),
        );
      }
      if (library.damaged.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(child: _DamagedProjects(library.damaged)),
        );
      }
    }
    return DiscoveryScroll(slivers: slivers);
  }

  Widget _controls(AppLocalizations copy) {
    String sortLabel(ProjectSort sort) => switch (sort) {
      ProjectSort.modified => copy.sortModified,
      ProjectSort.created => copy.sortCreated,
      ProjectSort.name => copy.sortName,
    };
    return Padding(
      padding: const EdgeInsets.only(top: LumoraSpacing.xs),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: LumoraSpacing.xxs,
        children: [
          PopupMenuButton<ProjectSort>(
            tooltip: copy.sortProjects,
            initialValue: _sort,
            onSelected: (sort) => setState(() => _sort = sort),
            itemBuilder: (_) => [
              for (final sort in ProjectSort.values)
                PopupMenuItem(value: sort, child: Text(sortLabel(sort))),
            ],
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: LumoraSpacing.touchTarget,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort, size: 20),
                  const SizedBox(width: LumoraSpacing.xs),
                  Flexible(child: Text(copy.sortedBy(sortLabel(_sort)))),
                ],
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                selected: !_list,
                child: LumoraIconButton(
                  icon: _list ? Icons.grid_view_outlined : Icons.grid_view,
                  label: copy.gridView,
                  onPressed: () => setState(() => _list = false),
                ),
              ),
              Semantics(
                selected: _list,
                child: LumoraIconButton(
                  icon: _list ? Icons.view_list : Icons.view_list_outlined,
                  label: copy.listView,
                  onPressed: () => setState(() => _list = true),
                ),
              ),
              LumoraIconButton(
                icon: Icons.storage_outlined,
                label: copy.storageTitle,
                onPressed: () => openProjectStorage(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProjectsEmptyView extends StatelessWidget {
  const ProjectsEmptyView({super.key, this.onNewProject});
  final VoidCallback? onNewProject;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return LumoraEmptyState(
      title: copy.noProjects,
      message: copy.noProjectsBody,
      icon: Icons.photo_library_outlined,
      action: onNewProject == null
          ? null
          : LumoraButton(
              label: copy.newProject,
              icon: Icons.add,
              outlined: true,
              onPressed: onNewProject,
            ),
    );
  }
}

class _DamagedProjects extends StatelessWidget {
  const _DamagedProjects(this.damaged);
  final List<DamagedProject> damaged;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: LumoraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              copy.damagedProjectsTitle(damaged.length),
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: LumoraSpacing.xxs),
          Text(
            copy.damagedProjectsBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
          for (final item in damaged)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.report_gmailerrorred_outlined),
              title: Text(switch (item.reason) {
                ProjectDamage.unreadable => copy.damageUnreadable,
                ProjectDamage.invalid => copy.damageInvalid,
                ProjectDamage.newerVersion => copy.damageNewerVersion,
              }),
              trailing: item.reason == ProjectDamage.newerVersion
                  ? null
                  : LumoraIconButton(
                      icon: Icons.delete_outline,
                      label: copy.deleteAction,
                      onPressed: () =>
                          _delete(context, item.id, copy.damagedProjectName),
                    ),
            ),
        ],
      ),
    );
  }
}

/// Recent projects and draft recovery on Home.
class RecentProjectsSection extends StatelessWidget {
  const RecentProjectsSection({super.key, this.onSeeAll});

  /// Shows the Projects tab.
  final VoidCallback? onSeeAll;

  static const _limit = 8;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final library = ProjectServices.maybeOf(context);
    if (library == null || !library.loaded) {
      return LumoraLoadingSkeleton(label: copy.projectsLoading, height: 120);
    }
    if (library.failed) {
      return LumoraErrorState(
        title: copy.projectsLoadFailedTitle,
        message: copy.projectsLoadFailedBody,
        onRetry: library.load,
      );
    }
    final projects = library.projects;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeHeading(
          copy.recentProjects,
          action: projects.isEmpty || onSeeAll == null
              ? null
              : copy.seeAllProjects(projects.length),
          onAction: onSeeAll,
        ),
        if (projects.isEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(LumoraRadius.large),
            ),
            child: Padding(
              padding: const EdgeInsets.all(LumoraSpacing.xl),
              child: Column(
                children: [
                  Icon(Icons.video_library_outlined, color: tokens.activeIcon),
                  const SizedBox(height: LumoraSpacing.xs),
                  Text(
                    copy.homeProjectsEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              const gap = LumoraSpacing.sm;
              final large = MediaQuery.textScalerOf(context).scale(16) > 24;
              final columns =
                  ((box.maxWidth + gap) / ((large ? 240 : 140) + gap))
                      .floor()
                      .clamp(1, 4);
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: LumoraSpacing.md,
                children: [
                  for (final project in projects.take(_limit))
                    SizedBox(
                      width: width.floorToDouble(),
                      child: _ProjectCard(project: project, list: false),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Offers to reopen a project that was open when the app last stopped. Its
/// last autosaved edits are already on disk.
class ProjectRecoveryBanner extends StatelessWidget {
  const ProjectRecoveryBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final library = ProjectServices.maybeOf(context);
    if (library == null || !library.loaded) return const SizedBox.shrink();
    Project? found;
    for (final p in library.projects) {
      if (library.recoverable.contains(p.id) &&
          !library.hasMissingSource(p.id)) {
        found = p;
        break;
      }
    }
    if (found == null) return const SizedBox.shrink();
    final project = found;
    return Padding(
      padding: const EdgeInsets.only(bottom: LumoraSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(LumoraRadius.medium),
        ),
        child: Padding(
          padding: const EdgeInsets.all(LumoraSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.recoveryTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: LumoraSpacing.xxs),
              Text(
                copy.recoveryBody(project.title),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: LumoraSpacing.sm),
              Wrap(
                spacing: LumoraSpacing.xs,
                runSpacing: LumoraSpacing.xs,
                children: [
                  LumoraButton(
                    label: copy.recoveryOpen,
                    onPressed: () => openProject(context, project),
                  ),
                  TextButton(
                    onPressed: () {
                      library.dismissRecovery(project.id);
                      library.markEditing(project.id, editing: false).ignore();
                    },
                    child: Text(copy.dismissAction),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Storage used by projects and temporary exports. Only app-owned files can
/// be cleared here: gallery copies are never touched.
class ProjectStorageScreen extends StatefulWidget {
  const ProjectStorageScreen({super.key});

  @override
  State<ProjectStorageScreen> createState() => _ProjectStorageScreenState();
}

class _ProjectStorageScreenState extends State<ProjectStorageScreen> {
  Future<(ProjectStorageUsage, int)>? _usage;
  bool _clearing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _usage ??= _measure();
  }

  Future<(ProjectStorageUsage, int)> _measure() async {
    final library = ProjectServices.read(context)!.notifier!;
    final exportsDir = library.environment?.exportsDir;
    return (
      await library.usage(),
      exportsDir == null ? 0 : await exportsUsage(exportsDir),
    );
  }

  /// Previews are derived from the originals, so no confirmation is needed.
  Future<void> _clearPreviews() async {
    final copy = AppLocalizations.of(context)!;
    final library = ProjectServices.read(context)!.notifier!;
    setState(() => _clearing = true);
    try {
      await library.clearPreviews();
      if (mounted) LumoraSnackbar.show(context, message: copy.previewsCleared);
    } on FileSystemException {
      if (mounted) {
        LumoraSnackbar.show(context, message: copy.projectActionFailed);
      }
    }
    if (!mounted) return;
    setState(() {
      _clearing = false;
      _usage = _measure();
    });
  }

  Future<void> _clearExports() async {
    final copy = AppLocalizations.of(context)!;
    final library = ProjectServices.read(context)!.notifier!;
    final dir = library.environment?.exportsDir;
    if (dir == null || _clearing) return;
    final confirmed = await LumoraDialog.show<bool>(
      context,
      title: copy.clearExportsTitle,
      content: Text(copy.clearExportsBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(copy.cancelAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(copy.clearAction),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearing = true);
    try {
      await clearExports(dir);
      if (mounted) LumoraSnackbar.show(context, message: copy.exportsCleared);
    } on FileSystemException {
      if (mounted) {
        LumoraSnackbar.show(context, message: copy.projectActionFailed);
      }
    }
    if (!mounted) return;
    setState(() {
      _clearing = false;
      _usage = _measure();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final library = ProjectServices.of(context);
    return DiscoveryScreen(
      title: copy.storageTitle,
      child: FutureBuilder(
        future: _usage,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (snapshot.hasError) {
            return LumoraErrorState(
              title: copy.storageFailedTitle,
              message: copy.storageFailedBody,
              onRetry: () => setState(() => _usage = _measure()),
            );
          }
          if (data == null) {
            return Padding(
              padding: const EdgeInsets.all(LumoraSpacing.md),
              child: LumoraLoadingSkeleton(
                label: copy.storageMeasuring,
                height: 160,
              ),
            );
          }
          final (projects, exports) = data;
          Widget row(String label, int bytes, {String? note}) => Padding(
            padding: const EdgeInsets.only(bottom: LumoraSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label, style: theme.textTheme.bodyLarge),
                    ),
                    Text(
                      formatBytes(bytes, locale),
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                if (note != null)
                  Text(
                    note,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.secondaryText,
                    ),
                  ),
              ],
            ),
          );
          return ListView(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            children: [
              Text(
                copy.storageProjects(library.projects.length),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LumoraSpacing.sm),
              row(
                copy.storageOriginals,
                projects.sources,
                note: copy.storageOriginalsNote,
              ),
              row(
                copy.storageDesignImages,
                projects.assets,
                note: copy.storageDesignImagesNote,
              ),
              row(copy.storageThumbnails, projects.thumbnails),
              row(copy.storageProjectData, projects.manifests),
              row(
                copy.storageDesignPreviews,
                projects.previews,
                note: copy.storageDesignPreviewsNote,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LumoraButton(
                  label: copy.clearPreviewsAction,
                  outlined: true,
                  onPressed: projects.previews == 0 || _clearing
                      ? null
                      : _clearPreviews,
                ),
              ),
              const SizedBox(height: LumoraSpacing.md),
              const Divider(),
              const SizedBox(height: LumoraSpacing.sm),
              row(
                copy.storageTemporaryExports,
                exports,
                note: copy.storageTemporaryExportsNote,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LumoraButton(
                  label: copy.clearExportsAction,
                  outlined: true,
                  onPressed: exports == 0 || _clearing ? null : _clearExports,
                ),
              ),
              const SizedBox(height: LumoraSpacing.lg),
              Text(
                copy.storageDeleteNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.secondaryText,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
