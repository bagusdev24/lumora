import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/media_import.dart';
import '../media/media_services.dart';
import '../export/export_screen.dart';
import '../projects/project_autosave.dart';
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import '../projects/project_thumbnail.dart';
import 'adjust_panels.dart';
import 'edit_history.dart';
import 'edit_state.dart';
import 'editor_session.dart';
import 'image_geometry.dart';
import 'media_canvas.dart';
import 'preset_panel.dart';
import 'preview_controller.dart';

/// Universal creative workspace. Owns its [EditorSession] and releases the
/// imported working copy when it leaves the navigation stack.
class CreativeWorkspaceScreen extends StatefulWidget {
  const CreativeWorkspaceScreen({
    super.key,
    required this.media,
    this.profile = WorkspaceProfile.photo,
    this.engineFactory,
    this.project,
  });

  final ImportedMedia media;
  final WorkspaceProfile profile;

  /// The saved project being reopened, or null for a new import.
  final Project? project;

  /// Overrides the preview engine, for tests and measurements.
  final EngineFactory? engineFactory;

  @override
  State<CreativeWorkspaceScreen> createState() =>
      _CreativeWorkspaceScreenState();
}

class _CreativeWorkspaceScreenState extends State<CreativeWorkspaceScreen> {
  late final EditorSession _session = EditorSession(
    media: widget.media,
    profile: widget.profile,
    initial: widget.project?.edit ?? EditState.initial,
  );
  late final PreviewController _preview = PreviewController(
    preview: widget.media.preview,
    sourceSize: _session.sourceSize,
    engineFactory: widget.engineFactory,
  );
  bool _fullScreen = false;
  bool _confirming = false;

  /// Saves committed edits to Projects. Null when the library is unavailable,
  /// in which case leaving with edits asks to discard them.
  ProjectAutosaver? _autosaver;
  AppLifecycleListener? _lifecycle;
  bool _leaving = false;
  bool _exporting = false;

  /// Original shown while the compare button is held.
  bool _holding = false;

  /// Original shown until toggled off, for assistive technology.
  bool _stickyOriginal = false;

  /// Before and after divider position, or null when the split is off.
  double? _split;

  @override
  void initState() {
    super.initState();
    _session.addListener(_requestRender);
    _requestRender();
    _preview.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _copy = AppLocalizations.of(context)!;
    final library = ProjectServices.read(context)?.notifier;
    if (library == null || library == _library) return;
    _library?.removeListener(_attachAutosaver);
    _library = library..addListener(_attachAutosaver);
    _attachAutosaver();
  }

  ProjectLibrary? _library;
  late AppLocalizations _copy;

  /// Starts autosave once the library has loaded, which may happen after the
  /// editor opens on a slow first launch.
  void _attachAutosaver() {
    final library = _library;
    if (_autosaver != null || library == null) return;
    if (!library.loaded || library.failed) return;
    library.removeListener(_attachAutosaver);
    final copy = _copy;
    _autosaver = ProjectAutosaver(
      session: _session,
      library: library,
      title: widget.project?.title ?? _titleFor(_session.name, copy),
      project: widget.project,
      thumbnail: _renderThumbnail,
    );
    _preview.addListener(_refreshThumbnail);
    // Android may stop a backgrounded process without warning.
    _lifecycle = AppLifecycleListener(
      onHide: () => _autosaver?.flush().ignore(),
      onPause: () => _autosaver?.flush().ignore(),
    );
    // Edits made before the library loaded are saved like any other.
    if (_session.committed != _session.baseline) {
      _autosaver!.flush().ignore();
    }
    if (mounted) setState(() {});
  }

  static String _titleFor(String? name, AppLocalizations copy) {
    final base = (name ?? '').replaceFirst(RegExp(r'\.[A-Za-z0-9]{1,5}$'), '');
    return base.trim().isEmpty ? copy.untitledPhoto : base;
  }

  /// Draws the saved state from the matching preview, or returns null so a
  /// later preview can provide it.
  Future<Uint8List?> _renderThumbnail(EditState state) async {
    final image = state.recipe.isNeutral
        ? widget.media.preview
        : _preview.processedRecipe == state.recipe
        ? _preview.processed
        : null;
    if (image == null || !mounted) return null;
    return encodeThumbnail(image, state.geometry);
  }

  void _refreshThumbnail() {
    final saved = _autosaver?.savedState;
    if (saved == null) return;
    if (saved.recipe.isNeutral || _preview.processedRecipe == saved.recipe) {
      _autosaver!.refreshThumbnail();
    }
  }

  void _requestRender() =>
      _preview.update(_session.state, interactive: _session.isDragging);

  @override
  void dispose() {
    _library?.removeListener(_attachAutosaver);
    _lifecycle?.dispose();
    _preview.removeListener(_refreshThumbnail);
    final autosaver = _autosaver;
    if (autosaver != null) {
      // Normally already finished by the pop handler. This covers routes
      // removed without a pop: an existing project gets its last edits, but a
      // new import never starts a project while its media is being released.
      if (autosaver.project != null) autosaver.end().ignore();
      autosaver.dispose();
    }
    _session.removeListener(_requestRender);
    _preview.dispose();
    _session.dispose();
    super.dispose();
  }

  /// True when leaving needs a save or a confirmation first.
  bool get _guardsPop {
    final autosaver = _autosaver;
    if (autosaver == null) return _session.hasUnsavedChanges;
    return autosaver.project != null || autosaver.needsSave;
  }

  Future<void> _export() async {
    final autosaver = _autosaver;
    if (autosaver == null || _exporting) return;
    final copy = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    setState(() => _exporting = true);
    final saved = await autosaver.flush(createIfNeeded: true);
    if (!mounted) return;
    setState(() => _exporting = false);
    final project = autosaver.project;
    if (!saved || project == null) {
      LumoraSnackbar.show(context, message: copy.exportNeedsSave);
      return;
    }
    await navigator.push(
      exportRoute(
        context,
        (_) => ExportScreen(projectId: project.id, fromWorkspace: true),
      ),
    );
  }

  /// Saves and leaves. A failed save asks before leaving.
  Future<void> _leave() async {
    final autosaver = _autosaver!;
    if (_leaving) return;
    final copy = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _leaving = true);
    final saved = await autosaver.end();
    if (!mounted) return;
    setState(() => _leaving = false);
    if (saved) {
      final created = autosaver.project != null;
      navigator.pop();
      if (created) {
        messenger.showSnackBar(SnackBar(content: Text(copy.savedToProjects)));
      }
      return;
    }
    _confirming = true;
    final leave = await LumoraDialog.show<bool>(
      context,
      title: copy.leaveUnsavedTitle,
      content: Text(
        autosaver.project == null
            ? copy.leaveUnsavedNewBody
            : copy.leaveUnsavedBody,
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(
              LumoraSpacing.touchTarget,
              LumoraSpacing.touchTarget,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(copy.leaveWithoutSaving),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(copy.keepEditing),
        ),
      ],
    );
    _confirming = false;
    if (leave == true && mounted) navigator.pop();
  }

  Future<void> _handlePop() async {
    if (_fullScreen) {
      setState(() => _fullScreen = false);
      return;
    }
    if (_confirming) return;
    if (_autosaver != null) return _leave();
    final copy = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    _confirming = true;
    final discard = await LumoraDialog.show<bool>(
      context,
      title: copy.discardTitle,
      content: Text(copy.discardBody),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(
              LumoraSpacing.touchTarget,
              LumoraSpacing.touchTarget,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(copy.keepEditing),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(copy.discardAction),
        ),
      ],
    );
    _confirming = false;
    if (discard != true || !mounted) return;
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(copy.sessionDiscarded)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_session, _preview, ?_autosaver]),
    builder: (context, _) {
      final session = _session;
      return PopScope(
        canPop: !_fullScreen && !_guardsPop,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handlePop();
        },
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side =
                    constraints.maxWidth >= 840 ||
                    (constraints.maxWidth >= 600 &&
                        constraints.maxWidth > constraints.maxHeight);
                final canvas = _buildCanvas(context, session);
                if (_fullScreen) {
                  return Stack(
                    children: [
                      Positioned.fill(child: canvas),
                      PositionedDirectional(
                        top: LumoraSpacing.xs,
                        end: LumoraSpacing.xs,
                        child: IconButton.filledTonal(
                          tooltip: AppLocalizations.of(context)!.exitFullScreen,
                          onPressed: () => setState(() => _fullScreen = false),
                          icon: const Icon(Icons.fullscreen_exit),
                        ),
                      ),
                    ],
                  );
                }
                final toolbar = _WorkspaceToolbar(
                  session: session,
                  autosaver: _autosaver,
                  busy: _leaving || _exporting,
                  onExport: _autosaver != null && session.profile.canExport
                      ? _export
                      : null,
                  onBack: () => Navigator.of(context).maybePop(),
                  onFullScreen: () => setState(() => _fullScreen = true),
                );
                if (side) {
                  return Column(
                    children: [
                      toolbar,
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: canvas),
                            SizedBox(
                              width: constraints.maxWidth >= 840 ? 360 : 300,
                              child: _SidePanel(
                                session: session,
                                preview: _preview,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    toolbar,
                    Expanded(child: canvas),
                    if (session.activeTool != null)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight * 0.42,
                        ),
                        child: _ToolPanel(session: session, preview: _preview),
                      ),
                    _ToolStrip(session: session),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
  Widget _buildCanvas(BuildContext context, EditorSession session) {
    final copy = AppLocalizations.of(context)!;
    final cropMode = session.activeTool == EditorTool.crop;
    final edited = !session.recipe.isNeutral;
    final processed = edited ? _preview.processed : null;
    // Compare against the unprocessed image at the processed resolution.
    final before = processed != null
        ? (_preview.workingSource ?? session.media.preview)
        : session.media.preview;
    final after = processed ?? session.media.preview;
    final showOriginal = edited && (_holding || _stickyOriginal);
    final canCompare = edited && !cropMode;
    final split = canCompare && !showOriginal ? _split : null;
    return Stack(
      children: [
        Positioned.fill(
          child: MediaCanvas(
            image: showOriginal ? before : after,
            sourceSize: session.sourceSize,
            geometry: session.geometry,
            cropMode: cropMode,
            onCropCommitted: session.commitCrop,
            before: split == null ? null : before,
            split: split,
            onSplitChanged: (v) => setState(() => _split = v),
            semanticLabel: showOriginal
                ? '${copy.showingOriginal}. ${copy.canvasLabel}'
                : null,
          ),
        ),
        if (edited && _preview.pending && !session.isDragging)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Semantics(
              label: copy.previewUpdating,
              child: const LinearProgressIndicator(minHeight: 2),
            ),
          ),
        if (canCompare)
          PositionedDirectional(
            start: LumoraSpacing.sm,
            bottom: LumoraSpacing.sm,
            child: _CompareControls(
              holding: showOriginal,
              split: _split != null,
              onHold: (value) => setState(() => _holding = value),
              onToggleOriginal: () =>
                  setState(() => _stickyOriginal = !_stickyOriginal),
              onToggleSplit: () =>
                  setState(() => _split = _split == null ? 0.5 : null),
            ),
          ),
        if (_preview.failed)
          PositionedDirectional(
            start: LumoraSpacing.sm,
            end: LumoraSpacing.sm,
            top: LumoraSpacing.sm,
            child: Material(
              color: LumoraEditorColors.cropScrim,
              borderRadius: BorderRadius.circular(LumoraRadius.small),
              child: Padding(
                padding: const EdgeInsets.all(LumoraSpacing.sm),
                child: Text(
                  copy.previewEngineFailed,
                  style: const TextStyle(color: LumoraColors.frostWhite),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Hold to see the original, with a toggle for assistive technology, and the
/// before and after split.
class _CompareControls extends StatelessWidget {
  const _CompareControls({
    required this.holding,
    required this.split,
    required this.onHold,
    required this.onToggleOriginal,
    required this.onToggleSplit,
  });

  final bool holding;
  final bool split;
  final ValueChanged<bool> onHold;
  final VoidCallback onToggleOriginal;
  final VoidCallback onToggleSplit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    const foreground = LumoraColors.frostWhite;
    final tokens = LumoraThemeTokens.of(context);
    return Material(
      color: LumoraEditorColors.cropScrim,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            toggled: holding,
            label: copy.compareHold,
            onTap: onToggleOriginal,
            excludeSemantics: true,
            child: Tooltip(
              message: copy.compareHold,
              child: Listener(
                onPointerDown: (_) => onHold(true),
                onPointerUp: (_) => onHold(false),
                onPointerCancel: (_) => onHold(false),
                child: SizedBox.square(
                  dimension: LumoraSpacing.touchTarget,
                  child: Icon(
                    holding ? Icons.visibility : Icons.visibility_outlined,
                    color: holding ? tokens.focus : foreground,
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            toggled: split,
            child: IconButton(
              tooltip: copy.splitView,
              color: split ? tokens.focus : foreground,
              onPressed: onToggleSplit,
              icon: Icon(
                split ? Icons.vertical_split : Icons.vertical_split_outlined,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _operationName(Enum? operation, AppLocalizations copy) =>
    switch (operation) {
      GeometryOperation.rotate => copy.rotateAction,
      GeometryOperation.flipHorizontal => copy.flipHorizontalAction,
      GeometryOperation.flipVertical => copy.flipVerticalAction,
      GeometryOperation.crop => copy.cropAction,
      GeometryOperation.aspect => copy.aspectRatioAction,
      GeometryOperation.reset => copy.resetGeometry,
      AdjustOperation.look => copy.opLook,
      AdjustOperation.lookIntensity => copy.opLookIntensity,
      AdjustOperation.lookRemoved => copy.opLookRemoved,
      AdjustOperation.light => copy.opLight,
      AdjustOperation.curve => copy.opCurve,
      AdjustOperation.color => copy.opColor,
      AdjustOperation.colorMix => copy.opColorMix,
      AdjustOperation.effects => copy.opEffects,
      AdjustOperation.autoEnhance => copy.opAutoEnhance,
      AdjustOperation.resetGroup ||
      AdjustOperation.resetAdjustments => copy.opReset,
      _ => '',
    };

class _WorkspaceToolbar extends StatelessWidget {
  const _WorkspaceToolbar({
    required this.session,
    required this.autosaver,
    required this.busy,
    required this.onExport,
    required this.onBack,
    required this.onFullScreen,
  });

  final EditorSession session;
  final ProjectAutosaver? autosaver;

  /// Saving before leaving or exporting.
  final bool busy;
  final VoidCallback? onExport;
  final VoidCallback onBack;
  final VoidCallback onFullScreen;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xxs),
          child: Row(
            children: [
              LumoraIconButton(
                icon: Icons.arrow_back,
                label: copy.backAction,
                onPressed: onBack,
              ),
              const SizedBox(width: LumoraSpacing.xxs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        autosaver?.project?.title ??
                            session.name ??
                            copy.untitledPhoto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (autosaver != null)
                      SaveStatusLabel(autosaver: autosaver!),
                  ],
                ),
              ),
              if (autosaver?.status == SaveStatus.failed)
                LumoraIconButton(
                  icon: Icons.refresh,
                  label: copy.retrySaveAction,
                  onPressed: () => autosaver!.flush().ignore(),
                ),
              LumoraIconButton(
                icon: Icons.undo,
                label: session.canUndo
                    ? copy.undoNamed(
                        _operationName(session.undoOperation, copy),
                      )
                    : copy.nothingToUndo,
                onPressed: session.canUndo ? session.undo : null,
              ),
              LumoraIconButton(
                icon: Icons.redo,
                label: session.canRedo
                    ? copy.redoNamed(
                        _operationName(session.redoOperation, copy),
                      )
                    : copy.nothingToRedo,
                onPressed: session.canRedo ? session.redo : null,
              ),
              LumoraIconButton(
                icon: Icons.fullscreen,
                label: copy.fullScreenPreview,
                onPressed: onFullScreen,
              ),
              if (busy)
                SizedBox.square(
                  dimension: LumoraSpacing.touchTarget,
                  child: Center(
                    child: Semantics(
                      label: copy.saveStatusSaving,
                      child: const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                )
              else
                LumoraIconButton(
                  icon: Icons.ios_share,
                  label: onExport == null
                      ? copy.exportUnavailable
                      : copy.exportAction,
                  onPressed: onExport,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Autosave state in words, with a retry after a failed save.
class SaveStatusLabel extends StatelessWidget {
  SaveStatusLabel({super.key, required ProjectAutosaver autosaver})
    : status = autosaver.status;

  /// For editors with their own autosaver, such as Product Studio.
  const SaveStatusLabel.status({super.key, required this.status});

  final SaveStatus status;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final (text, icon, color) = switch (status) {
      SaveStatus.idle => (copy.saveStatusIdle, null, tokens.secondaryText),
      SaveStatus.unsaved => (
        copy.saveStatusUnsaved,
        Icons.circle_outlined,
        tokens.secondaryText,
      ),
      SaveStatus.saving => (
        copy.saveStatusSaving,
        Icons.sync,
        tokens.secondaryText,
      ),
      SaveStatus.saved => (
        copy.saveStatusSaved,
        Icons.check,
        tokens.secondaryText,
      ),
      SaveStatus.failed => (
        copy.saveStatusFailed,
        Icons.error_outline,
        theme.colorScheme.error,
      ),
    };
    final style = theme.textTheme.labelMedium?.copyWith(color: color);
    final label = Semantics(
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: LumoraSpacing.xxs),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      ),
    );
    return label;
  }
}

IconData _toolIcon(EditorTool tool) => switch (tool) {
  EditorTool.presets => Icons.auto_awesome_outlined,
  EditorTool.light => Icons.wb_sunny_outlined,
  EditorTool.color => Icons.palette_outlined,
  EditorTool.effects => Icons.blur_on,
  EditorTool.detail => Icons.grain,
  EditorTool.crop => Icons.crop_rotate,
};

String _toolName(EditorTool tool, AppLocalizations copy) => switch (tool) {
  EditorTool.presets => copy.toolPresets,
  EditorTool.light => copy.toolLight,
  EditorTool.color => copy.toolColor,
  EditorTool.effects => copy.toolEffects,
  EditorTool.detail => copy.toolDetail,
  EditorTool.crop => copy.toolCrop,
};

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.session, required this.tool});

  final EditorSession session;
  final EditorTool tool;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final available = session.profile.isAvailable(tool);
    final selected = session.activeTool == tool;
    final name = _toolName(tool, copy);
    final color = !available
        ? theme.colorScheme.onSurface.withValues(alpha: 0.38)
        : selected
        ? tokens.action
        : theme.colorScheme.onSurface;
    final button = Semantics(
      button: true,
      selected: selected,
      enabled: available,
      label: name,
      hint: available ? null : copy.toolUnavailable,
      excludeSemantics: true,
      onTap: available ? () => session.selectTool(tool) : null,
      child: InkWell(
        onTap: available ? () => session.selectTool(tool) : null,
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: LumoraSpacing.xs,
              vertical: LumoraSpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_toolIcon(tool), color: color),
                const SizedBox(height: LumoraSpacing.xxs),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
                const SizedBox(height: LumoraSpacing.xxs),
                AnimatedContainer(
                  duration: LumoraMotion.resolve(context, LumoraMotion.fast),
                  height: 2,
                  width: selected ? 20 : 0,
                  color: tokens.action,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return available
        ? button
        : Tooltip(message: copy.toolUnavailable, child: button);
  }
}

class _ToolStrip extends StatelessWidget {
  const _ToolStrip({required this.session});
  final EditorSession session;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final tools = session.profile.tools;
    return Semantics(
      container: true,
      label: copy.editorTools,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fits =
                constraints.maxWidth >= tools.length * 72 &&
                MediaQuery.textScalerOf(context).scale(12) <= 16;
            final buttons = [
              for (final tool in tools)
                _ToolButton(session: session, tool: tool),
            ];
            if (fits) {
              return Row(
                children: [
                  for (final button in buttons) Expanded(child: button),
                ],
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: buttons,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.session, required this.preview});
  final EditorSession session;
  final PreviewController preview;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tools = Semantics(
            container: true,
            label: copy.editorTools,
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final tool in session.profile.tools)
                  SizedBox(
                    width: 96,
                    child: _ToolButton(session: session, tool: tool),
                  ),
              ],
            ),
          );
          final panel = session.activeTool == null
              ? null
              : _ToolPanel(
                  session: session,
                  preview: preview,
                  scrollable: false,
                );
          // Tall panels pin the tool tabs so long panels never hide them;
          // short landscape windows scroll everything together.
          if (constraints.maxHeight < _pinnedToolsMinHeight) {
            return ListView(
              padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xs),
              children: [
                tools,
                if (panel != null) ...[const Divider(), panel],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: LumoraSpacing.xs),
              tools,
              if (panel != null) ...[
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    // Each tool opens at its top.
                    key: ValueKey(session.activeTool),
                    padding: const EdgeInsets.only(bottom: LumoraSpacing.xs),
                    children: [panel],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Below this side-panel height the tool tabs scroll with the panel.
const double _pinnedToolsMinHeight = 560;

class _ToolPanel extends StatelessWidget {
  const _ToolPanel({
    required this.session,
    required this.preview,
    this.scrollable = true,
  });
  final EditorSession session;
  final PreviewController preview;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(
        LumoraSpacing.md,
        LumoraSpacing.sm,
        LumoraSpacing.md,
        LumoraSpacing.xs,
      ),
      child: switch (session.activeTool) {
        EditorTool.crop => _CropPanel(session: session, wrap: !scrollable),
        EditorTool.presets => PresetPanel(
          session: session,
          preview: preview,
          grid: !scrollable,
        ),
        EditorTool.light => LightPanel(session: session, preview: preview),
        EditorTool.color => ColorPanel(session: session, preview: preview),
        EditorTool.effects => EffectsPanel(session: session, preview: preview),
        _ => const SizedBox.shrink(),
      },
    );
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: scrollable ? SingleChildScrollView(child: content) : content,
    );
  }
}

String _aspectLabel(CropAspect aspect, AppLocalizations copy) =>
    switch (aspect) {
      CropAspect.original => copy.aspectOriginal,
      CropAspect.free => copy.aspectFree,
      _ => '${aspect.width}:${aspect.height}',
    };

class _CropPanel extends StatelessWidget {
  const _CropPanel({required this.session, this.wrap = false});
  final EditorSession session;

  /// Side panels wrap ratio options; the phone panel scrolls them.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final geometry = session.geometry;
    final output = geometry.outputSize(session.sourceSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: copy.aspectRatioAction,
          child: Builder(
            builder: (context) {
              final chips = [
                for (final aspect in CropAspect.values)
                  ChoiceChip(
                    label: Text(_aspectLabel(aspect, copy)),
                    selectedColor: tokens.action,
                    labelStyle: TextStyle(
                      color: geometry.aspect == aspect
                          ? tokens.onAction
                          : theme.colorScheme.onSurface,
                    ),
                    selected: geometry.aspect == aspect,
                    showCheckmark: false,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => session.setAspect(aspect),
                  ),
              ];
              if (wrap) {
                return Wrap(spacing: LumoraSpacing.xs, children: chips);
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final chip in chips)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: LumoraSpacing.xs,
                        ),
                        child: chip,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          runSpacing: LumoraSpacing.xxs,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LumoraIconButton(
                  icon: Icons.rotate_90_degrees_cw_outlined,
                  label: copy.rotateAction,
                  onPressed: session.rotate,
                ),
                LumoraIconButton(
                  icon: Icons.flip,
                  label: copy.flipHorizontalAction,
                  onPressed: session.flipHorizontal,
                ),
                RotatedBox(
                  quarterTurns: 1,
                  child: LumoraIconButton(
                    icon: Icons.flip,
                    label: copy.flipVerticalAction,
                    onPressed: session.flipVertical,
                  ),
                ),
                LumoraIconButton(
                  icon: Icons.restart_alt,
                  label: copy.resetGeometryHint,
                  onPressed: session.canReset ? session.reset : null,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xs),
              child: Text(
                copy.cropOutput(
                  formatCount(output.width, locale),
                  formatCount(output.height, locale),
                ),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tokens.secondaryText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
