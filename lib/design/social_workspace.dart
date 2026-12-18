import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../export/export_platform.dart';
import '../export/export_result_screen.dart';
import '../export/export_screen.dart' show exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/media_import.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import '../text_cleaning.dart';
import 'brand_panel.dart';
import 'design_asset.dart';
import 'design_canvas.dart';
import 'design_document.dart';
import 'design_export.dart';
import 'design_project.dart';
import 'design_renderer.dart';
import 'design_tools.dart';

class SocialWorkspace extends StatefulWidget {
  const SocialWorkspace({
    super.key,
    required this.media,
    this.project,
    this.exportOnOpen = false,
  });
  final ImportedMedia media;
  final Project? project;
  final bool exportOnOpen;
  @override
  State<SocialWorkspace> createState() => _SocialWorkspaceState();
}

class _SocialWorkspaceState extends State<SocialWorkspace> {
  final view = TransformationController();
  final images = <String, ui.Image>{};
  late Project? project = widget.project;
  late DesignDocument saved = widget.project?.design ?? DesignDocument.post();
  late final history = DesignHistory(saved);
  DesignDocument? draft;
  DesignDocument get page => draft ?? history.current;
  DesignRenderer get renderer =>
      DesignRenderer(page, widget.media.preview, images);
  AppLocalizations get copy => AppLocalizations.of(context)!;
  int selected = 0;
  bool pan = false, busy = true, broken = false;
  @override
  void initState() {
    super.initState();
    _load(opening: true);
  }

  Future<void> _load({bool opening = false}) async {
    try {
      for (final layer in page.layers) {
        if (layer.asset case final data?) await _decode(data);
      }
      if (!mounted) return;
      setState(() => busy = false);
      if (opening && widget.exportOnOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _save(true);
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          broken = true;
          busy = false;
        });
      }
    }
  }

  Future<void> _decode(String data) async {
    if (images.containsKey(data)) return;
    final image = await DesignAsset.decode(data);
    if (!mounted) {
      image.dispose();
      return;
    }
    images[data] = image;
  }

  @override
  void dispose() {
    for (final image in images.values) {
      image.dispose();
    }
    view.dispose();
    widget.media.release();
    super.dispose();
  }

  void message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
  // History owns encoded snapshots. Retain decoded pixels only for the page
  // on screen, and reload missing assets on undo or redo.
  void _releaseUnused() {
    final keep = page.layers.map((l) => l.asset).toSet();
    for (final key
        in images.keys.where((key) => !keep.contains(key)).toList()) {
      images.remove(key)?.dispose();
    }
  }

  void commit(DesignDocument next, {int? index}) {
    setState(() {
      history.commit(next);
      draft = null;
      _releaseUnused();
      selected = (index ?? selected).clamp(
        0,
        next.layers.isEmpty ? 0 : next.layers.length - 1,
      );
      pan = false;
    });
  }

  void step(bool undo) {
    setState(() {
      draft = null;
      if (undo) {
        history.undo();
      } else {
        history.redo();
      }
      _releaseUnused();
      if (page.layers.any(
        (l) => l.asset != null && !images.containsKey(l.asset),
      )) {
        busy = true;
        _load();
      }
      selected = selected.clamp(
        0,
        page.layers.isEmpty ? 0 : page.layers.length - 1,
      );
    });
  }

  void add(DesignLayer layer) {
    if (page.layers.length >= DesignDocument.limit ||
        (layer.asset != null &&
            page.layers.where((l) => l.asset != null).length >= 6)) {
      message(copy.designMax);
      return;
    }
    commit(page.add(layer), index: page.layers.length);
  }

  Future<void> _save(bool export) async {
    if (busy || broken) return;
    final services = ProjectServices.read(context)!;
    final library = services.notifier!;
    final env = library.environment;
    if (env == null) {
      message(copy.designFailure);
      return;
    }
    setState(() => busy = true);
    final timer = Stopwatch()..start();
    try {
      project = await saveDesign(library, widget.media, project, page);
      saved = page;
      if (!mounted) return;
      final id = project!.id;
      try {
        await library.writeThumbnail(id, await designThumbnail(renderer));
      } on Object catch (error) {
        debugPrint('Lumora design thumbnail: ${error.runtimeType}');
      }
      if (!mounted) return;
      if (!export) {
        message(copy.savedToProjects);
        return;
      }
      final result = await exportDesign(
        renderer,
        library.sourceFile(id),
        env.exportsDir,
        services.platform,
      );
      final record = ExportRecord(
        at: DateTime.now().toUtc(),
        format: result.format,
        width: result.width,
        height: result.height,
        byteSize: result.byteSize,
      );
      try {
        project = await library.save(
          (library.byId(id) ?? project!).withExport(record),
        );
      } on Object catch (error) {
        debugPrint('Lumora design history: ${error.runtimeType}');
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        exportRoute(
          context,
          (_) => ExportResultScreen(
            result: result,
            projectId: id,
            recordAt: record.at,
            fromWorkspace: true,
            elapsed: timer.elapsed,
          ),
        ),
      );
    } on Object catch (e) {
      debugPrint('Lumora design save/export: ${e.runtimeType}');
      if (mounted) {
        message(
          e is ExportPlatformException && e.code == "insufficientMemory"
              ? copy.exportMemoryTitle
              : copy.designFailure,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _text({bool edit = false}) async {
    final old = edit ? page.layers[selected] : null;
    var input = old?.text ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(edit ? copy.designEdit : copy.designText),
        content: TextFormField(
          initialValue: input,
          autofocus: true,
          maxLength: 160,
          onChanged: (v) => input = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(copy.cancelAction),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, stripUnsafeCharacters(input).trim()),
            child: Text(copy.presetSaveAction),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty || !mounted) return;
    if (result.length > 160) {
      message(copy.designFailure);
      return;
    }
    if (old == null) {
      add(
        DesignLayer(
          kind: LayerKind.text,
          text: result,
          width: .78,
          height: .13,
          color: 0xffffffff,
        ),
      );
    } else {
      commit(page.replace(selected, old.copyWith(text: result)));
    }
  }

  Future<void> _image(String data) async {
    if (page.layers.length >= DesignDocument.limit ||
        page.layers.where((l) => l.asset != null).length >= 6) {
      message(copy.designMax);
      return;
    }
    setState(() => busy = true);
    try {
      await _decode(data);
      if (mounted) {
        add(
          DesignLayer(
            kind: LayerKind.asset,
            asset: data,
            width: .45,
            height: .4,
          ),
        );
      }
    } on Object {
      if (mounted) message(copy.designFailure);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _leave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(copy.designLeave),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(copy.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(copy.discardAction),
          ),
        ],
      ),
    );
    if (mounted && leave == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final layer = page.layers.elementAtOrNull(selected);
    final dirty = !identical(page, saved);
    final kitRoot = ProjectServices.of(context)
        .environment
        ?.projectsRoot
        .parent;
    final size = page.format.size;
    return PopScope(
      canPop: !busy && !dirty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${size.width.toInt()} × ${size.height.toInt()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          actions: [
            IconButton(
              tooltip: copy.undoAction,
              onPressed: !busy && history.canUndo ? () => step(true) : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: copy.redoAction,
              onPressed: !busy && history.canRedo ? () => step(false) : null,
              icon: const Icon(Icons.redo),
            ),
            IconButton(
              tooltip: copy.presetSaveAction,
              onPressed: busy || broken ? null : () => _save(false),
              icon: Icon(dirty ? Icons.save : Icons.save_outlined),
            ),
            IconButton(
              tooltip: copy.exportAction,
              onPressed: busy || broken ? null : () => _save(true),
              icon: const Icon(Icons.ios_share),
            ),
          ],
        ),
        body: SafeArea(
          child: busy
              ? const Center(child: CircularProgressIndicator())
              : broken
              ? Center(child: Text(copy.designFailure))
              : Column(
                  children: [
                    Expanded(
                      child: DesignCanvas(
                        renderer: renderer,
                        selected: selected,
                        pan: pan,
                        view: view,
                        onSelect: (i) => setState(() => selected = i),
                        onDraft: (layer) => setState(
                          () =>
                              draft = history.current.replace(selected, layer),
                        ),
                        onEnd: () {
                          if (draft != null) commit(page);
                        },
                      ),
                    ),
                    if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                      DesignToolRow(
                        items: [
                          (
                            copy.designSize,
                            Icons.aspect_ratio,
                            () async {
                              final format = await chooseFormat(
                                context,
                                page.format,
                              );
                              if (mounted && format != null) {
                                view.value = Matrix4.identity();
                                commit(page.copyWith(format: format));
                              }
                            },
                          ),
                          (copy.designText, Icons.title, () => _text()),
                          (
                            copy.designBrand,
                            Icons.palette_outlined,
                            () async {
                              if (kitRoot == null) {
                                message(copy.designFailure);
                                return;
                              }
                              await showBrands(
                                context,
                                Directory('${kitRoot.path}/brands'),
                                (kit) => commit(kit.apply(page)),
                                _image,
                              );
                            },
                          ),
                          (
                            copy.designShape,
                            Icons.crop_square,
                            () => add(
                              DesignLayer(
                                kind: LayerKind.shape,
                                width: .52,
                                height: .22,
                                color: LumoraColors.glacierPrimary.toARGB32(),
                              ),
                            ),
                          ),
                          (
                            copy.designImage,
                            Icons.add_photo_alternate_outlined,
                            () async {
                              final data = await pickDesignAsset(context);
                              if (mounted && data != null) await _image(data);
                            },
                          ),
                          (
                            copy.productToolBackground,
                            Icons.format_color_fill,
                            () async {
                              final color = await chooseColor(
                                context,
                                page.background,
                              );
                              if (mounted && color != null) {
                                commit(page.copyWith(background: color));
                              }
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 1),
                      DesignToolRow(
                        items: [
                          (
                            copy.designLayers,
                            Icons.layers_outlined,
                            () async {
                              final i = await chooseLayer(
                                context,
                                page,
                                selected,
                              );
                              if (mounted && i != null) {
                                setState(() {
                                  selected = i;
                                  pan = false;
                                });
                              }
                            },
                          ),
                          (
                            pan ? copy.designMove : copy.designPan,
                            pan ? Icons.open_with : Icons.pan_tool_outlined,
                            () => setState(() => pan = !pan),
                          ),
                          (
                            copy.zoomFit,
                            Icons.fit_screen,
                            () => view.value = Matrix4.identity(),
                          ),
                          if (layer != null) ...[
                            if (layer.kind == LayerKind.text)
                              (
                                copy.designEdit,
                                Icons.edit_outlined,
                                () => _text(edit: true),
                              ),
                            if (layer.kind == LayerKind.text ||
                                layer.kind == LayerKind.shape)
                              (
                                copy.productBackgroundColor,
                                Icons.color_lens_outlined,
                                () async {
                                  final color = await chooseColor(
                                    context,
                                    layer.color,
                                  );
                                  if (mounted && color != null) {
                                    commit(
                                      page.replace(
                                        selected,
                                        layer.copyWith(color: color),
                                      ),
                                    );
                                  }
                                },
                              ),
                            (
                              copy.productToolTransform,
                              Icons.tune,
                              () async {
                                final result = await transformLayer(
                                  context,
                                  layer,
                                );
                                if (mounted && result != null) {
                                  commit(page.replace(selected, result));
                                }
                              },
                            ),
                            if (selected + 1 < page.layers.length)
                              (
                                copy.designUp,
                                Icons.flip_to_front,
                                () => _reorder(1),
                              ),
                            if (selected > 0)
                              (
                                copy.designDown,
                                Icons.flip_to_back,
                                () => _reorder(-1),
                              ),
                            (
                              copy.duplicateAction,
                              Icons.copy,
                              () => add(layer),
                            ),
                            (
                              copy.deleteAction,
                              Icons.delete_outline,
                              () => commit(
                                page.copyWith(
                                  layers: [...page.layers]..removeAt(selected),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  void _reorder(int delta) {
    final layers = [...page.layers];
    final layer = layers.removeAt(selected);
    layers.insert(selected + delta, layer);
    commit(page.copyWith(layers: layers), index: selected + delta);
  }
}
