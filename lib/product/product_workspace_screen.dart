/// The Product Studio editor: a dominant canvas, contextual tools in a bottom
/// panel on phones and a side panel on tablets, autosave, and export.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../export/export_screen.dart' show exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/media_import.dart';
import '../media/media_model.dart';
import '../media/media_services.dart';
import '../projects/project_autosave.dart' show SaveStatus;
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import '../workspace/workspace_screen.dart' show SaveStatusLabel;
import 'product_autosave.dart';
import 'product_canvas.dart';
import 'product_edit.dart';
import 'product_export_screen.dart';
import 'product_mask.dart';
import 'product_panels.dart';
import 'product_preview.dart';
import 'product_segmentation.dart';
import 'product_session.dart';

/// Mask working resolution for flattening old strokes: the source, at most
/// 2048 pixels on the long edge.
(int, int) maskWorkingSize(int width, int height) {
  final scale = math.min(1.0, 2048 / math.max(width, height));
  return (
    math.max(1, (width * scale).round()),
    math.max(1, (height * scale).round()),
  );
}

class ProductWorkspaceScreen extends StatefulWidget {
  const ProductWorkspaceScreen({
    super.key,
    required this.media,
    this.project,
    this.mask,
  });

  /// The import, or the project's source opened for editing.
  final ImportedMedia media;
  final Project? project;

  /// The project's saved mask, read by the opener.
  final MaskDocument? mask;

  @override
  State<ProductWorkspaceScreen> createState() => _ProductWorkspaceScreenState();
}

class _ProductWorkspaceScreenState extends State<ProductWorkspaceScreen> {
  ProductSession? _session;
  ProductPreviewController? _preview;
  ProductTemplatePreviews? _templates;
  ProductAutosaver? _autosaver;
  late MaskInitialization _initialization;
  ProjectLibrary? _library;
  AppLifecycleListener? _lifecycle;
  final _maskCanvas = GlobalKey<ProductMaskCanvasState>();
  bool _failed = false;
  bool _consolidating = false;
  bool _leaving = false;
  bool _exporting = false;
  bool _choosingBackground = false;
  bool _confirming = false;
  bool _stickyOriginal = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      final foreground = await rgbaOf(widget.media.preview);
      if (!mounted) return;
      final source = widget.media.source;
      final (ww, wh) = maskWorkingSize(source.pixelWidth, source.pixelHeight);
      final product = widget.project?.product;
      _initialization =
          product?.initialization ?? maskInitializationFor(foreground);
      final mask =
          widget.mask ??
          MaskDocument(initialCoverage(), workingWidth: ww, workingHeight: wh);
      final session = ProductSession(
        initial: ProductState(
          edit: product?.edit ?? ProductEdit.initial,
          mask: mask,
        ),
      )..addListener(_onSession);
      setState(() {
        _session = session;
        _preview = ProductPreviewController(
          foreground: foreground,
          backgroundFile: _backgroundFile,
        );
        _templates = ProductTemplatePreviews(foreground: foreground);
      });
      _attachAutosaver();
      _onSession();
    } on Object catch (error) {
      debugPrint('Lumora: product workspace failed: ${error.runtimeType}');
      if (mounted) setState(() => _failed = true);
    }
  }

  File? _backgroundFile(String name) {
    final id = _autosaver?.project?.id ?? widget.project?.id;
    final store = _library?.store;
    if (id == null || store == null || !isBackgroundFileName(name)) return null;
    final file = File('${store.projectDir(id).path}/$name');
    return file.existsSync() ? file : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final library = ProjectServices.read(context)?.notifier;
    if (library == null || library == _library) return;
    _library?.removeListener(_attachAutosaver);
    _library = library..addListener(_attachAutosaver);
    _attachAutosaver();
  }

  void _attachAutosaver() {
    final library = _library;
    final session = _session;
    if (_autosaver != null || library == null || session == null) return;
    if (!library.loaded || library.failed) return;
    library.removeListener(_attachAutosaver);
    final copy = AppLocalizations.of(context)!;
    _autosaver = ProductAutosaver(
      session: session,
      library: library,
      media: widget.project == null ? widget.media : null,
      title:
          widget.project?.title ??
          widget.media.source.displayName?.replaceAll(RegExp(r'\.\w+$'), '') ??
          copy.productUntitled,
      initialization: _initialization,
      project: widget.project,
      thumbnail: (state) =>
          _preview?.thumbnail(state.edit, state.mask) ?? Future.value(),
    )..addListener(_onAutosaver);
    _lifecycle = AppLifecycleListener(
      onHide: () => _autosaver?.flush().ignore(),
      onPause: () => _autosaver?.flush().ignore(),
    );
    if (mounted) setState(() {});
  }

  void _onAutosaver() {
    if (mounted) setState(() {});
  }

  void _onSession() {
    final session = _session;
    if (session == null) return;
    final masking = session.activeTool == ProductTool.mask;
    _preview?.request(session.edit, session.mask, cutout: masking);
    if (session.activeTool == ProductTool.templates && !session.isDragging) {
      _templates?.update(session.edit, session.mask);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _library?.removeListener(_attachAutosaver);
    _autosaver?.removeListener(_onAutosaver);
    _autosaver?.dispose();
    _session?.removeListener(_onSession);
    _session?.dispose();
    _preview?.dispose();
    _templates?.dispose();
    widget.media.release();
    super.dispose();
  }

  bool get _guardsPop =>
      _consolidating || _autosaver != null || _session?.canUndo == true;

  Future<void> _handlePop() async {
    if (_consolidating || _confirming || _leaving) return;
    final copy = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final autosaver = _autosaver;
    if (autosaver != null) {
      setState(() => _leaving = true);
      final saved = await autosaver.end();
      if (!mounted) return;
      setState(() => _leaving = false);
      if (saved) {
        navigator.pop();
        if (autosaver.project != null) {
          messenger.showSnackBar(SnackBar(content: Text(copy.savedToProjects)));
        }
        return;
      }
    }
    _confirming = true;
    final leave = await LumoraDialog.show<bool>(
      context,
      title: autosaver == null ? copy.discardTitle : copy.leaveUnsavedTitle,
      content: Text(
        autosaver == null
            ? copy.productDiscardBody
            : autosaver.project == null
            ? copy.productLeaveUnsavedNewBody
            : copy.leaveUnsavedBody,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            autosaver == null ? copy.discardAction : copy.leaveWithoutSaving,
          ),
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

  Future<void> _export() async {
    final autosaver = _autosaver;
    if (autosaver == null || _exporting) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final copy = AppLocalizations.of(context)!;
    setState(() => _exporting = true);
    final saved = await autosaver.flush(createIfNeeded: true);
    if (!mounted) return;
    setState(() => _exporting = false);
    final project = autosaver.project;
    if (!saved || project == null) {
      messenger.showSnackBar(SnackBar(content: Text(copy.saveStatusFailed)));
      return;
    }
    await navigator.push(
      exportRoute<void>(
        context,
        (_) => ProductExportScreen(projectId: project.id, fromWorkspace: true),
      ),
    );
  }

  Future<void> _chooseBackground() async {
    final autosaver = _autosaver;
    final session = _session;
    final copy = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    if (autosaver == null || session == null) {
      messenger.showSnackBar(SnackBar(content: Text(copy.exportUnavailable)));
      return;
    }
    final importer = MediaServices.of(context);
    setState(() => _choosingBackground = true);
    ImportedMedia? media;
    try {
      media = await importer.importImage(MediaSource.photoPicker);
      final name = await autosaver.adoptBackground(media);
      session.commit(
        session.committed.edit.copyWith(
          background: ProductBackgroundSpec.image(name),
        ),
        ProductOperation.background,
      );
    } on MediaImportException catch (error) {
      if (error.error != MediaImportError.cancelled) {
        messenger.showSnackBar(
          SnackBar(content: Text(copy.productBackgroundImportFailed)),
        );
      }
    } on Object catch (error) {
      debugPrint('Lumora: background import failed: ${error.runtimeType}');
      messenger.showSnackBar(
        SnackBar(content: Text(copy.productBackgroundImportFailed)),
      );
    } finally {
      await media?.release();
      if (mounted) setState(() => _choosingBackground = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final session = _session;
    if (session == null) {
      return Scaffold(
        appBar: LumoraAppBar(title: Text(copy.productStudioTitle)),
        body: Center(
          child: _failed
              ? LumoraErrorState(
                  title: copy.productOpenFailedTitle,
                  message: copy.productOpenFailedBody,
                )
              : LumoraProgressIndicator(label: copy.productPreparing),
        ),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([_preview, _templates]),
      builder: (context, _) => PopScope(
        canPop: !_guardsPop,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handlePop();
        },
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final side =
                        constraints.maxWidth >= 840 ||
                        (constraints.maxWidth >= 600 &&
                            constraints.maxWidth > constraints.maxHeight);
                    final toolbar = _Toolbar(
                      session: session,
                      title:
                          _autosaver?.project?.title ??
                          widget.project?.title ??
                          widget.media.source.displayName ??
                          copy.productUntitled,
                      status: _autosaver?.status,
                      busy: _leaving || _exporting,
                      onRetry: () => _autosaver?.flush().ignore(),
                      onExport: _autosaver == null ? null : _export,
                      onBack: () => Navigator.of(context).maybePop(),
                    );
                    final canvas = _buildCanvas(context, session);
                    final panel = session.activeTool == null
                        ? null
                        : productToolPanel(
                            tool: session.activeTool!,
                            session: session,
                            initialization: _initialization,
                            templatePreviews: _templates?.images ?? const {},
                            onChooseBackground: _choosingBackground
                                ? null
                                : _chooseBackground,
                            choosingBackground: _choosingBackground,
                            missingBackground:
                                _preview?.missingBackground ?? false,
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
                                  width: constraints.maxWidth >= 840
                                      ? 380
                                      : 320,
                                  child: _SidePanel(
                                    session: session,
                                    panel: panel,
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
                        if (panel != null)
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * 0.42,
                            ),
                            child: Material(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              child: ListView(
                                key: ValueKey(session.activeTool),
                                shrinkWrap: true,
                                children: [panel],
                              ),
                            ),
                          ),
                        _ToolStrip(session: session),
                      ],
                    );
                  },
                ),
              ),
              if (_consolidating) ...[
                const ModalBarrier(
                  dismissible: false,
                  color: LumoraEditorColors.cropScrim,
                ),
                Center(
                  child: LumoraProgressIndicator(label: copy.previewUpdating),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCanvas(BuildContext context, ProductSession session) {
    final copy = AppLocalizations.of(context)!;
    final preview = _preview!;
    final masking = session.activeTool == ProductTool.mask;
    final source = widget.media.source;
    final showOriginal = masking && _stickyOriginal;
    final Widget surface;
    if (masking) {
      surface = ProductMaskCanvas(
        key: _maskCanvas,
        image: showOriginal ? widget.media.preview : preview.cutout,
        contentSize: Size(
          source.pixelWidth.toDouble(),
          source.pixelHeight.toDouble(),
        ),
        mode: session.brushMode,
        radius: session.brushSize,
        hardness: session.brushHardness,
        showingOriginal: showOriginal,
        onStroke: (stroke) async {
          if (_consolidating) return;
          final bool applied;
          if (session.mask.activeStrokes.length == MaskDocument.maxStrokes) {
            setState(() => _consolidating = true);
            applied = await session.consolidateStroke(stroke);
            if (!context.mounted) return;
            setState(() => _consolidating = false);
          } else {
            applied = session.addStroke(stroke);
          }
          if (!applied) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(copy.productMaskHistoryFull)),
            );
          }
        },
      );
    } else {
      final edit = session.edit;
      final transforming = session.activeTool == ProductTool.transform;
      surface = ProductCompositionCanvas(
        image: preview.composition,
        canvasSize: Size(
          edit.canvasWidth.toDouble(),
          edit.canvasHeight.toDouble(),
        ),
        transform: edit.transform,
        onTransform: transforming
            ? (t) =>
                  session.draft(session.committed.edit.copyWith(transform: t))
            : null,
        onTransformEnd: transforming
            ? () => session.commitDraft(ProductOperation.transform)
            : null,
      );
    }
    final overlay = LumoraEditorColors.cropScrim;
    return LayoutBuilder(
      builder: (context, box) {
        final rail =
            box.maxWidth > box.maxHeight &&
            box.maxHeight >= 4 * LumoraSpacing.touchTarget;
        return Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: masking && rail ? LumoraSpacing.touchTarget : 0,
                  bottom: masking && !rail ? LumoraSpacing.touchTarget : 0,
                ),
                child: surface,
              ),
            ),
            if (preview.pending)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Semantics(
                  label: copy.previewUpdating,
                  child: const LinearProgressIndicator(minHeight: 2),
                ),
              ),
            if (!masking && preview.missingBackground)
              PositionedDirectional(
                start: LumoraSpacing.sm,
                end: LumoraSpacing.sm,
                top: LumoraSpacing.sm,
                child: _Banner(text: copy.productBackgroundMissing),
              ),
            if (preview.failed)
              PositionedDirectional(
                start: LumoraSpacing.sm,
                end: LumoraSpacing.sm,
                top: LumoraSpacing.sm,
                child: _Banner(text: copy.productPreviewFailed),
              ),
            if (masking)
              PositionedDirectional(
                start: 0,
                bottom: 0,
                child: Material(
                  color: overlay,
                  borderRadius: BorderRadius.circular(LumoraRadius.pill),
                  child: Flex(
                    direction: rail ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _OverlayButton(
                        icon: Icons.compare,
                        label: copy.productCompare,
                        selected: showOriginal,
                        onPressed: () =>
                            setState(() => _stickyOriginal = !_stickyOriginal),
                      ),
                      _OverlayButton(
                        icon: Icons.zoom_in,
                        label: copy.productZoomIn,
                        onPressed: () => _maskCanvas.currentState?.zoomBy(1.5),
                      ),
                      _OverlayButton(
                        icon: Icons.zoom_out,
                        label: copy.productZoomOut,
                        onPressed: () =>
                            _maskCanvas.currentState?.zoomBy(1 / 1.5),
                      ),
                      _OverlayButton(
                        icon: Icons.fit_screen,
                        label: copy.zoomFit,
                        onPressed: () => _maskCanvas.currentState?.resetView(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: LumoraEditorColors.cropScrim,
      borderRadius: BorderRadius.circular(LumoraRadius.small),
      child: Padding(
        padding: const EdgeInsets.all(LumoraSpacing.sm),
        child: Text(
          text,
          style: const TextStyle(color: LumoraColors.frostWhite),
        ),
      ),
    ),
  );
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    isSelected: selected,
    color: LumoraColors.frostWhite,
    selectedIcon: Icon(icon, color: LumoraColors.skyBlue),
    constraints: const BoxConstraints.tightFor(
      width: LumoraSpacing.touchTarget,
      height: LumoraSpacing.touchTarget,
    ),
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.session,
    required this.title,
    required this.status,
    required this.busy,
    required this.onRetry,
    required this.onExport,
    required this.onBack,
  });

  final ProductSession session;
  final String title;
  final SaveStatus? status;
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback? onExport;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final status = this.status;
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
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (status != null) SaveStatusLabel.status(status: status),
                  ],
                ),
              ),
              if (status == SaveStatus.failed)
                LumoraIconButton(
                  icon: Icons.refresh,
                  label: copy.retrySaveAction,
                  onPressed: onRetry,
                ),
              LumoraIconButton(
                icon: Icons.undo,
                label: session.canUndo
                    ? copy.undoNamed(
                        productOperationName(session.undoOperation!, copy),
                      )
                    : copy.nothingToUndo,
                onPressed: session.canUndo ? session.undo : null,
              ),
              LumoraIconButton(
                icon: Icons.redo,
                label: session.canRedo
                    ? copy.redoNamed(
                        productOperationName(session.redoOperation!, copy),
                      )
                    : copy.nothingToRedo,
                onPressed: session.canRedo ? session.redo : null,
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

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.session, required this.tool});
  final ProductSession session;
  final ProductTool tool;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final selected = session.activeTool == tool;
    final color = selected ? tokens.action : theme.colorScheme.onSurface;
    final name = productToolName(tool, copy);
    void toggle() => session.selectTool(selected ? null : tool);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      onTap: toggle,
      child: InkWell(
        onTap: toggle,
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.all(LumoraSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(productToolIcon(tool), color: color),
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
  }
}

class _ToolStrip extends StatelessWidget {
  const _ToolStrip({required this.session});
  final ProductSession session;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final buttons = [
      for (final tool in ProductTool.values)
        _ToolButton(session: session, tool: tool),
    ];
    return Semantics(
      container: true,
      label: copy.editorTools,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fits =
                constraints.maxWidth >= buttons.length * 72 &&
                MediaQuery.textScalerOf(context).scale(12) <= 16;
            if (fits) {
              return Row(
                children: [for (final b in buttons) Expanded(child: b)],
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
  const _SidePanel({required this.session, required this.panel});
  final ProductSession session;
  final Widget? panel;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final tools = Semantics(
      container: true,
      label: copy.editorTools,
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final tool in ProductTool.values)
            SizedBox(
              width: 96,
              child: _ToolButton(session: session, tool: tool),
            ),
        ],
      ),
    );
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ListView(
        key: ValueKey(session.activeTool),
        padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xs),
        children: [
          tools,
          if (panel != null) ...[const Divider(height: 1), panel!],
        ],
      ),
    );
  }
}
