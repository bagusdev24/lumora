import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../export/export_result_screen.dart';
import '../export/export_screen.dart' show exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/media_import.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import '../text_cleaning.dart';
import 'brand_panel.dart';
import 'design_assets.dart';
import 'design_autosave.dart';
import 'design_canvas.dart';
import 'design_document.dart';
import 'design_editor.dart';
import 'design_export.dart';
import 'design_export_sheet.dart';
import 'design_renderer.dart';
import 'design_template_screen.dart';
import 'design_tools.dart';

/// Long side of the decoded layer images held by the editor.
class SocialWorkspace extends StatefulWidget {
  const SocialWorkspace({
    super.key,
    required this.media,
    this.project,
    this.initial,
    this.exportOnOpen = false,
    this.vault,
  });
  final ImportedMedia media;
  final Project? project;

  /// Where images of [initial] were stored before the editor opened.
  final AssetVault? vault;

  /// Starting page for a new design.
  final DesignDocument? initial;
  final bool exportOnOpen;
  @override
  State<SocialWorkspace> createState() => _SocialWorkspaceState();
}

class _SocialWorkspaceState extends State<SocialWorkspace> {
  final view = TransformationController();
  final images = <String, ui.Image>{};
  late final DesignEditor editor = DesignEditor(
    widget.project?.design ?? widget.initial ?? DesignDocument.post(),
  );
  DesignAutosaver? saver;
  late final AssetVault vault;
  DesignDocument get page => editor.page;

  /// Images whose file is missing or damaged. They paint as gray boxes and
  /// block saving and export until replaced or deleted.
  final missing = <String>{};
  bool get incomplete => page.assets.any(missing.contains);
  DesignRenderer get renderer => DesignRenderer(page, widget.media.preview, {
    ...images,
  }, placeholders: incomplete);
  AppLocalizations get copy => AppLocalizations.of(context)!;
  bool pan = false, snapping = true, busy = true, broken = false;

  @override
  void initState() {
    super.initState();
    // A composed layout opens unselected so it can be seen whole.
    if (page.template != null) editor.clearSelection();
    final library = ProjectServices.read(context)?.notifier;
    final ready = library?.environment != null && library?.store != null;
    vault =
        widget.vault ??
        AssetVault(
          !ready
              ? Directory.systemTemp.createTempSync('lumora_design')
              : widget.project != null
              ? library!.projectDir(widget.project!.id)
              : library!.pendingAssets(),
        );
    if (ready) {
      saver = DesignAutosaver(
        library: library!,
        media: widget.media,
        vault: vault,
        initial: page,
        project: widget.project,
        thumbnail: _thumbnail,
      )..addListener(_onSaved);
    }
    _load(opening: true);
  }

  void _onSaved() {
    if (!mounted) return;
    setState(() {});
    if (saver!.failed) message(copy.designFailure);
  }

  Future<Uint8List> _thumbnail(DesignDocument saved) async {
    await _decodeAll(saved);
    return designThumbnail(
      DesignRenderer(
        saved,
        widget.media.preview,
        images,
        placeholders: saved.assets.any(missing.contains),
      ),
    );
  }

  /// Decodes what [document] paints. False when an embedded image is damaged.
  Future<void> _decodeAll(DesignDocument document) async {
    for (final data in document.assets) {
      if (images.containsKey(data) || missing.contains(data)) continue;
      final ui.Image image;
      try {
        image = await vault.preview(data);
      } on AssetRejected {
        missing.add(data);
        continue;
      } on FormatException {
        missing.add(data);
        continue;
      }
      if (!mounted || images.containsKey(data)) {
        image.dispose();
      } else {
        images[data] = image;
      }
    }
  }

  Future<void> _load({bool opening = false}) async {
    try {
      await _decodeAll(page);
      if (!mounted) return;
      setState(() => busy = false);
      if (opening && widget.exportOnOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _export();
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

  @override
  void dispose() {
    for (final image in images.values) {
      image.dispose();
    }
    saver?.dispose();
    view.dispose();
    widget.media.release();
    super.dispose();
  }

  void message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));

  /// Runs an editor operation, loads any image it brought back and schedules
  /// the autosave.
  void apply(VoidCallback operation) {
    final before = editor.history.current;
    setState(() {
      operation();
      pan = false;
    });
    final after = editor.history.current;
    if (identical(before, after)) return;
    // History owns encoded images; keep decoded pixels for this page only.
    final keep = page.assets.toSet();
    for (final key
        in images.keys.where((key) => !keep.contains(key)).toList()) {
      images.remove(key)?.dispose();
    }
    if (keep.any((key) => !images.containsKey(key) && !missing.contains(key))) {
      setState(() => busy = true);
      _load();
    }
    // A page naming a missing image cannot be saved; the banner says why.
    if (!incomplete) saver?.schedule(after);
  }

  /// Applies a whole-page change, reporting limits instead of throwing.
  void commit(DesignDocument Function() next) {
    try {
      final document = next();
      apply(() => editor.commit(document));
    } on FormatException {
      message(copy.designMax);
    }
  }

  void add(DesignLayer layer) => apply(() {
    if (!editor.add(layer)) message(copy.designMax);
  });

  Future<void> _save() async {
    if (incomplete) {
      message(copy.designImagesMissing);
      return;
    }
    final current = saver;
    if (current == null) {
      message(copy.designFailure);
      return;
    }
    final ok = await current.flush(
      editor.history.current,
      createIfNeeded: true,
    );
    if (mounted && ok) message(copy.savedToProjects);
  }

  Future<void> _export() async {
    if (busy || broken) return;
    if (incomplete) {
      message(copy.designImagesMissing);
      return;
    }
    final services = ProjectServices.read(context)!;
    final library = services.notifier!;
    final env = library.environment;
    final current = saver;
    if (env == null || current == null) {
      message(copy.designFailure);
      return;
    }
    final timer = Stopwatch()..start();
    if (!await current.flush(editor.history.current, createIfNeeded: true) ||
        !mounted) {
      return;
    }
    final id = current.project!.id;
    final source = widget.media.source;
    final result = await showDesignExport(
      context,
      renderer,
      ui.Size(source.pixelWidth.toDouble(), source.pixelHeight.toDouble()),
      (spec, cancel, progress) => exportDesign(
        renderer,
        library.sourceFile(id),
        env.exportsDir,
        services.platform,
        spec: spec,
        cancel: cancel,
        onProgress: progress,
        vault: vault,
      ),
    );
    if (result == null || !mounted) return;
    final record = ExportRecord(
      at: DateTime.now().toUtc(),
      format: result.format,
      width: result.width,
      height: result.height,
      byteSize: result.byteSize,
    );
    try {
      await library.save(library.byId(id)!.withExport(record));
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
  }

  Future<void> _text({DesignLayer? old}) async {
    var input = old?.text ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(old != null ? copy.designEdit : copy.designText),
        content: TextFormField(
          initialValue: input,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: DesignLayer.maxText,
          onChanged: (v) => input = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(copy.cancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, stripUnsafeText(input).trim()),
            child: Text(copy.presetSaveAction),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty || !mounted) return;
    if (result.length > DesignLayer.maxText) {
      message(copy.designFailure);
      return;
    }
    if (old != null) {
      apply(() => editor.update(old.id, (l) => l.copyWith(text: result)));
      return;
    }
    // A single short line scales with its box; longer text wraps.
    final wraps = result.length > 24 || result.contains('\n');
    add(
      DesignLayer(
        kind: LayerKind.text,
        text: result,
        width: .78,
        height: wraps ? .3 : .13,
        color: 0xffffffff,
        style: wraps ? const TextSpec(size: 64) : null,
      ),
    );
  }

  Future<String?> _pickImage() => pickLayerImage(context, vault);

  Future<void> _addImage() async {
    final data = await _pickImage();
    if (data == null || !mounted) return;
    await _insert(data);
  }

  Future<void> _insert(String data) async {
    add(
      DesignLayer(kind: LayerKind.asset, asset: data, width: .45, height: .4),
    );
  }

  Future<void> _templates() async {
    final template = await chooseTemplate(context);
    if (template == null || !mounted) return;
    final next = template.build(Localizations.localeOf(context).languageCode);
    view.value = Matrix4.identity();
    commit(() => next);
    if (next.layers.isNotEmpty) {
      apply(() => editor.select(next.layers.last.id));
    }
  }

  Future<void> _brand() async {
    final root = ProjectServices.of(context).environment?.projectsRoot.parent;
    if (root == null) {
      message(copy.designFailure);
      return;
    }
    await showBrands(
      context,
      Directory('${root.path}/brands'),
      (kit) async {
        // The page gets its own copy, so deleting the brand never breaks it.
        final logo = kit.primary ?? kit.mark;
        final String? file;
        try {
          file = logo == null ? null : await vault.adopt(logo);
        } on Object {
          if (mounted) message(copy.designFailure);
          return;
        }
        if (mounted) commit(() => kit.apply(page, logo: file));
      },
      (image) async {
        try {
          await _insert(await vault.adopt(image));
        } on Object {
          if (mounted) message(copy.designFailure);
        }
      },
    );
  }

  Future<void> _fullscreen() => showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: AspectRatio(
                  aspectRatio: page.size.aspectRatio,
                  child: CustomPaint(painter: renderer),
                ),
              ),
            ),
          ),
          SafeArea(
            child: IconButton.filledTonal(
              tooltip: copy.closeAction,
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    ),
  );

  bool closing = false;

  Future<void> _close() async {
    // A second Back while saving must not pop the screen below as well.
    if (closing) return;
    closing = true;
    final current = saver;
    final committed = editor.history.current;
    if (current != null) {
      // Nothing to keep for an untouched design that was never saved.
      if (!identical(committed, current.saved) &&
          !await current.flush(committed)) {
        if (!mounted || !await _discard()) {
          closing = false;
          return;
        }
      }
      await current.end();
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<bool> _discard() async =>
      await showDialog<bool>(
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
      ) ??
      false;

  List<DesignTool> get _main => [
    (
      copy.designSize,
      Icons.aspect_ratio,
      () async {
        final choice = await chooseFormat(context, page);
        if (!mounted || choice == null) return;
        view.value = Matrix4.identity();
        commit(() => page.copyWith(format: choice.$1, customSize: choice.$2));
      },
    ),
    (copy.designText, Icons.title, () => _text()),
    (copy.designImage, Icons.add_photo_alternate_outlined, _addImage),
    (copy.designTemplates, Icons.dashboard_customize_outlined, _templates),
    (
      copy.designElements,
      Icons.category_outlined,
      () async {
        final shape = await chooseShape(context);
        if (mounted && shape != null) add(newShape(shape, page.size));
      },
    ),
    (
      copy.productToolBackground,
      Icons.format_color_fill,
      () async {
        final next = await editBackground(context, page, pickImage: _pickImage);
        if (mounted && next != null) commit(() => next);
      },
    ),
    (
      copy.designLayers,
      Icons.layers_outlined,
      () => showLayers(context, editor, apply),
    ),
    (copy.designBrand, Icons.palette_outlined, _brand),
    (
      pan ? copy.designMove : copy.designPan,
      pan ? Icons.open_with : Icons.pan_tool_outlined,
      () => setState(() => pan = !pan),
    ),
    (copy.zoomFit, Icons.fit_screen, () => view.value = Matrix4.identity()),
    (
      snapping ? copy.designSnapOff : copy.designSnapOn,
      snapping ? Icons.grid_off : Icons.grid_on,
      () => setState(() => snapping = !snapping),
    ),
    (copy.designPreview, Icons.fullscreen, _fullscreen),
  ];

  List<DesignTool> _context(List<DesignLayer> selected) {
    final one = selected.length == 1 ? selected.single : null;
    final editable = one != null && !one.locked ? one : null;
    Future<void> sheet(Future<DesignLayer?> result) async {
      final next = await result;
      if (!mounted || next == null) return;
      apply(() {
        if (!editor.update(next.id, (_) => next)) message(copy.designMax);
      });
    }

    return [
      if (editable?.kind == LayerKind.text) ...[
        (copy.designEdit, Icons.edit_outlined, () => _text(old: editable)),
        (
          copy.designTypography,
          Icons.text_format,
          () => sheet(editTypography(context, editable!)),
        ),
      ],
      if (editable != null)
        (
          copy.designStyle,
          Icons.color_lens_outlined,
          () => sheet(
            editAppearance(context, editable, replaceImage: _pickImage),
          ),
        ),
      (
        copy.designArrange,
        Icons.align_horizontal_center,
        () => showArrange(context, editor, apply),
      ),
      if (editable != null)
        (
          copy.productToolTransform,
          Icons.tune,
          () => sheet(editTransform(context, editable, page.size)),
        ),
      (
        copy.duplicateAction,
        Icons.copy,
        () => apply(() {
          if (!editor.duplicate()) message(copy.designMax);
        }),
      ),
      (
        copy.deleteAction,
        Icons.delete_outline,
        selected.every((l) => l.locked) ? null : () => apply(editor.delete),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final size = page.size;
    final current = editor.history.current;
    final dirty = saver != null && !identical(current, saver!.saved);
    final selected = editor.selected;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final canvas = DesignCanvas(
      renderer: renderer,
      selection: editor.selection,
      pan: pan,
      snapping: snapping,
      view: view,
      onSelect: (id, {required more}) => setState(() {
        if (id == null) {
          if (!more) editor.clearSelection();
        } else if (more) {
          editor.toggle(id);
        } else {
          editor.select(id);
        }
      }),
      onDraft: (next) => setState(() => editor.draft = next),
      onEnd: () {
        final draft = editor.draft;
        if (draft != null) apply(() => editor.commit(draft));
      },
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${size.width.toInt()} × ${size.height.toInt()}',
              maxLines: 1,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          actions: [
            IconButton(
              tooltip: copy.undoAction,
              onPressed: !busy && editor.history.canUndo
                  ? () => apply(editor.undo)
                  : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: copy.redoAction,
              onPressed: !busy && editor.history.canRedo
                  ? () => apply(editor.redo)
                  : null,
              icon: const Icon(Icons.redo),
            ),
            IconButton(
              tooltip: copy.presetSaveAction,
              onPressed: busy || broken ? null : _save,
              icon: Icon(dirty ? Icons.save : Icons.save_outlined),
            ),
            IconButton(
              tooltip: copy.exportAction,
              onPressed: busy || broken ? null : _export,
              icon: const Icon(Icons.ios_share),
            ),
          ],
        ),
        body: SafeArea(
          child: busy
              ? const Center(child: CircularProgressIndicator())
              : broken
              ? Center(child: Text(copy.designFailure))
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          if (incomplete)
                            Material(
                              color: Theme.of(context)
                                  .colorScheme
                                  .errorContainer,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        copy.designImagesMissing,
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onErrorContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Expanded(child: canvas),
                          if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                            if (selected.isNotEmpty) ...[
                              DesignToolRow(items: _context(selected)),
                              const Divider(height: 1),
                            ],
                            DesignToolRow(items: _main),
                          ],
                        ],
                      ),
                    ),
                    if (wide) ...[
                      const VerticalDivider(width: 1),
                      SizedBox(
                        width: 320,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                copy.designLayers,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Expanded(
                              child: LayerList(editor: editor, apply: apply),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
