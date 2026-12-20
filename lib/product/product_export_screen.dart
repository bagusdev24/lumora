/// Product Studio export configuration. Rendering, encoding, the result
/// screen, gallery saving, and sharing reuse the Phase 06 export path.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_media.dart';
import '../design_system/lumora_theme.dart';
import '../export/export_format.dart';
import '../export/export_job.dart';
import '../export/export_pipeline.dart' show cleanExportName;
import '../export/export_platform.dart';
import '../export/export_result_screen.dart';
import '../export/export_screen.dart'
    show ExportActionPanel, ExportChipGroup, ExportSection, exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart' show formatBytes, formatCount;
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import 'product_canvas.dart' show paintCheckerboard;
import 'product_edit.dart';
import 'product_mask.dart';
import 'product_mask_store.dart';
import 'product_preview.dart';
import 'product_render.dart';

enum ProductExportSize { canvas, doubled, custom }

class ProductExportScreen extends StatefulWidget {
  const ProductExportScreen({
    super.key,
    required this.projectId,
    this.fromWorkspace = false,
  });

  final String projectId;
  final bool fromWorkspace;

  @override
  State<ProductExportScreen> createState() => _ProductExportScreenState();
}

class _ProductExportScreenState extends State<ProductExportScreen> {
  ExportFormat _format = ExportFormat.png;
  double _quality = 90;
  ProductExportSize _size = ProductExportSize.canvas;
  int _flattenArgb = 0xFFFFFFFF;
  late final TextEditingController _name;
  final _customEdge = TextEditingController();
  int? _customLongEdge;
  String? _customError;
  MaskDocument? _mask;
  bool _maskFailed = false;
  ExportJob? _job;
  bool _checking = false;

  /// Renders the export preview from the saved state, with the same contract
  /// as the export itself. Null until the source is decoded.
  ProductPreviewController? _preview;

  /// True while the source is decoded for the preview.
  bool _previewLoading = true;

  /// Upper bound of the export preview's long edge, in pixels.
  static const _previewLongEdge = 1280;

  @override
  void initState() {
    super.initState();
    final library = ProjectServices.read(context)?.notifier;
    final project = library?.byId(widget.projectId);
    _name = TextEditingController(text: project?.title ?? '');
    _loadMask(library, project);
  }

  Future<void> _loadMask(ProjectLibrary? library, Project? project) async {
    final store = library?.store;
    final data = project?.product;
    if (store == null || data == null) return;
    try {
      final mask = await ProductMaskStore(store.root)
          .readDocument(project!.id, data.maskFile);
      if (mounted) setState(() => _mask = mask);
    } on Object catch (error) {
      debugPrint('Lumora: product mask read failed: ${error.runtimeType}');
      if (mounted) {
        setState(() {
          _maskFailed = true;
          _previewLoading = false;
        });
      }
      return;
    }
    await _startPreview(library!, project);
  }

  Future<void> _startPreview(ProjectLibrary library, Project project) async {
    final store = library.store;
    final mask = _mask;
    if (store == null || mask == null || library.hasMissingSource(project.id)) {
      if (mounted) setState(() => _previewLoading = false);
      return;
    }
    try {
      final foreground = await decodeFile(
        library.sourceFile(project.id),
        longEdge: workingLongEdge,
      );
      if (!mounted) return;
      final dir = store.projectDir(project.id).path;
      final preview = ProductPreviewController(
        foreground: foreground,
        canvasLongEdge: _previewLongEdge,
        backgroundFile: (name) {
          if (!isBackgroundFileName(name)) return null;
          final file = File('$dir/$name');
          return file.existsSync() ? file : null;
        },
      )..request(project.product!.edit, mask, cutout: false);
      setState(() {
        _preview = preview;
        _previewLoading = false;
      });
    } on Object catch (error) {
      // The saved thumbnail stays as the preview.
      debugPrint('Lumora: export preview failed: ${error.runtimeType}');
      if (mounted) setState(() => _previewLoading = false);
    }
  }

  @override
  void dispose() {
    _job?.cancel();
    _preview?.dispose();
    _name.dispose();
    _customEdge.dispose();
    super.dispose();
  }

  int? _longEdge(ProductEdit edit) {
    final long = math.max(edit.canvasWidth, edit.canvasHeight);
    return switch (_size) {
      ProductExportSize.canvas => null,
      ProductExportSize.doubled => math.min(long * 2, maxProductCanvasEdge),
      ProductExportSize.custom => _customLongEdge ?? long,
    };
  }

  ProductExportPlan _plan(Project project) => planProductExport(
    project.product!.edit,
    sourceWidth: project.source.width,
    sourceHeight: project.source.height,
    longEdge: _longEdge(project.product!.edit),
  );

  void _onCustomEdge(String text) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final value = int.tryParse(text);
    setState(() {
      if (value == null ||
          value < minProductCanvasEdge ||
          value > maxProductCanvasEdge) {
        _customError = copy.exportCustomSizeError(
          formatCount(minProductCanvasEdge, locale),
          formatCount(maxProductCanvasEdge, locale),
        );
      } else {
        _customError = null;
        _customLongEdge = value;
      }
    });
  }

  String _fileName(AppLocalizations copy) {
    final cleaned = cleanExportName(_name.text, _format);
    return cleaned.isEmpty
        ? cleanExportName(copy.productUntitled, _format)
        : cleaned;
  }

  Future<void> _export(Project project, ProjectLibrary library) async {
    final services = ProjectServices.read(context)!;
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final mask = _mask;
    final environment = library.environment;
    if (_checking || _job != null || mask == null || environment == null) {
      return;
    }
    final edit = project.product!.edit;
    File? background;
    final imageFile = edit.background.imageFile;
    if (imageFile != null) {
      background = File(
        '${library.store!.projectDir(project.id).path}/$imageFile',
      );
      if (!await background.exists()) {
        messenger.showSnackBar(
          SnackBar(content: Text(copy.productBackgroundMissing)),
        );
        return;
      }
    }
    setState(() => _checking = true);
    DeviceResources resources;
    try {
      resources = await services.platform.resources();
    } on Object {
      resources = const DeviceResources(
        availableMemory: null,
        freeStorage: null,
      );
    }
    if (!mounted) return;
    setState(() => _checking = false);
    final plan = _plan(project);
    if (plan.estimatedPeakBytes > resources.memoryBudget) {
      // Never reduce the size silently: explain and let the person choose.
      await LumoraDialog.show<void>(
        context,
        title: copy.exportMemoryTitle,
        content: Text(
          copy.exportMemoryNoOptionBody(
            formatCount(plan.canvasWidth, locale),
            formatCount(plan.canvasHeight, locale),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(copy.closeAction),
          ),
        ],
      );
      return;
    }
    final job = ExportJob.product(
      source: library.sourceFile(project.id),
      sourceSize: project.source.size,
      product: ProductRenderSpec(
        edit: edit,
        mask: mask,
        backgroundFile: background,
        longEdge: _longEdge(edit),
        flattenArgb: _flattenArgb,
      ),
      format: _format,
      quality: _quality.round(),
      fileName: _fileName(copy),
      exportsDir: environment.exportsDir,
      platform: services.platform,
    );
    setState(() => _job = job);
    await job.run();
    if (!mounted) return;
    final result = job.result;
    if (job.stage == ExportStage.completed && result != null) {
      final record = ExportRecord(
        at: DateTime.now().toUtc(),
        format: result.format,
        width: result.width,
        height: result.height,
        byteSize: result.byteSize,
      );
      try {
        final fresh = library.byId(project.id) ?? project;
        await library.save(fresh.withExport(record));
      } on Object catch (error) {
        debugPrint('Lumora: export record failed: ${error.runtimeType}');
      }
      if (!mounted) return;
      await navigator.pushReplacement(
        exportRoute(
          context,
          (_) => ExportResultScreen(
            result: result,
            projectId: project.id,
            recordAt: record.at,
            fromWorkspace: widget.fromWorkspace,
            elapsed: job.elapsed.elapsed,
          ),
        ),
      );
      return;
    }
    if (job.stage == ExportStage.cancelled) {
      setState(() => _job = null);
      LumoraSnackbar.show(context, message: copy.exportCancelled);
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final library = ProjectServices.of(context);
    final project = library.byId(widget.projectId);
    if (project == null || project.product == null) {
      return Scaffold(
        appBar: LumoraAppBar(title: Text(copy.exportTitle)),
        body: Center(
          child: LumoraErrorState(
            title: copy.projectMissingTitle,
            message: copy.projectMissingBody,
          ),
        ),
      );
    }
    final job = _job;
    return ListenableBuilder(
      listenable: job ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) {
        final running = job?.isRunning ?? false;
        final plan = _plan(project);
        final preview = _Preview(
          rendered: _preview,
          loading: _previewLoading,
          thumbnail: library.thumbnailFile(project.id),
          version: library.thumbnailVersion(project.id),
          aspect: plan.canvasWidth / plan.canvasHeight,
        );
        final settings = AbsorbPointer(
          absorbing: running || _checking,
          child: _settings(context, project, plan),
        );
        final missing = library.hasMissingSource(project.id);
        final action = ExportActionPanel(
          job: job,
          checking: _checking || (_mask == null && !_maskFailed),
          missingSource: missing,
          canExport:
              !missing &&
              _mask != null &&
              (_size != ProductExportSize.custom || _customError == null),
          onExport: () => _export(project, library),
          onCancel: () => job?.cancel(),
          onDismissFailure: () => setState(() => _job = null),
        );
        return PopScope(
          canPop: !running,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) job?.cancel();
          },
          child: Scaffold(
            appBar: LumoraAppBar(title: Text(copy.exportTitle)),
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
                          child: Column(
                            children: [
                              Expanded(
                                child: ListView(
                                  padding: const EdgeInsets.all(
                                    LumoraSpacing.md,
                                  ),
                                  children: [settings],
                                ),
                              ),
                              action,
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(
                        child: ListView(
                          children: [
                            SizedBox(
                              height: math.max(
                                200,
                                constraints.maxHeight * 0.38,
                              ),
                              child: preview,
                            ),
                            Padding(
                              padding: const EdgeInsets.all(LumoraSpacing.md),
                              child: settings,
                            ),
                          ],
                        ),
                      ),
                      action,
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _settings(
    BuildContext context,
    Project project,
    ProductExportPlan plan,
  ) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: tokens.secondaryText,
    );
    final edit = project.product!.edit;
    final long = math.max(edit.canvasWidth, edit.canvasHeight);
    String px(int w, int h) =>
        copy.pixelSize(formatCount(w, locale), formatCount(h, locale));
    final (cw, ch) = productCanvasSize(edit);
    final (dw, dh) = productCanvasSize(
      edit,
      longEdge: math.min(long * 2, maxProductCanvasEdge),
    );
    final transparent = !edit.background.isOpaque;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_maskFailed)
          Text(
            copy.productMaskUnreadable,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        TextField(
          controller: _name,
          decoration: InputDecoration(
            labelText: copy.exportFileName,
            helperText: copy.exportFileNameHelp(_fileName(copy)),
          ),
          onChanged: (_) => setState(() {}),
        ),
        ExportSection(copy.exportFormat),
        ExportChipGroup<ExportFormat>(
          values: ExportFormat.images,
          selected: _format,
          label: (f) => f.label,
          onSelected: (f) => setState(() => _format = f),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(
          _format == ExportFormat.png
              ? (transparent
                    ? copy.productPngTransparentNote
                    : copy.productPngNote)
              : copy.productJpegNote,
          style: secondary,
        ),
        if (_format == ExportFormat.jpeg) ...[
          if (transparent) ...[
            ExportSection(copy.productFlattenColor),
            ExportChipGroup<int>(
              values: const [0xFFFFFFFF, 0xFF000000],
              selected: _flattenArgb,
              label: (c) =>
                  c == 0xFFFFFFFF ? copy.backgroundWhite : copy.backgroundBlack,
              onSelected: (c) => setState(() => _flattenArgb = c),
            ),
          ],
          LumoraSlider(
            label: copy.exportQuality,
            value: _quality,
            min: 50,
            max: 100,
            divisions: 50,
            formatValue: (v) => copy.exportQualityValue(v.round()),
            onChanged: (v) => setState(() => _quality = v),
          ),
        ],
        ExportSection(copy.exportResolution),
        ExportChipGroup<ProductExportSize>(
          values: [
            ProductExportSize.canvas,
            if (dw != cw) ProductExportSize.doubled,
            ProductExportSize.custom,
          ],
          selected: _size,
          label: (s) => switch (s) {
            ProductExportSize.canvas => copy.productExportCanvasSize(
              px(cw, ch),
            ),
            ProductExportSize.doubled => copy.productExportDoubleSize(
              px(dw, dh),
            ),
            ProductExportSize.custom => copy.resolutionCustom,
          },
          onSelected: (s) => setState(() => _size = s),
        ),
        if (_size == ProductExportSize.custom)
          Padding(
            padding: const EdgeInsets.only(top: LumoraSpacing.sm),
            child: TextField(
              controller: _customEdge,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: copy.resolutionCustomLabel,
                errorText: _customError,
                suffixText: 'px',
              ),
              onChanged: _onCustomEdge,
            ),
          ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(
          copy.productExportOutput(
            px(plan.canvasWidth, plan.canvasHeight),
            formatBytes(plan.estimatedPeakBytes, locale),
          ),
          style: secondary,
        ),
        if (plan.upscaled) ...[
          const SizedBox(height: LumoraSpacing.xxs),
          Text(copy.productExportUpscaled, style: secondary),
        ],
        ExportSection(copy.exportPrivacyTitle),
        Text(copy.productExportPrivacy, style: secondary),
      ],
    );
  }
}

/// The saved project thumbnail on a transparency pattern, at the export's
/// aspect ratio.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.rendered,
    required this.loading,
    required this.thumbnail,
    required this.version,
    required this.aspect,
  });

  /// The rendered composition; the saved thumbnail shows until it is ready.
  final ProductPreviewController? rendered;

  /// True while the source is decoded, before [rendered] exists.
  final bool loading;
  final File thumbnail;
  final int version;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final brightness = Theme.of(context).brightness;
    return ColoredBox(
      color: LumoraEditorColors.canvas(brightness),
      child: Padding(
        padding: const EdgeInsets.all(LumoraSpacing.md),
        child: Center(
          child: AspectRatio(
            aspectRatio: aspect,
            child: Semantics(
              image: true,
              label: copy.productExportPreviewLabel,
              child: CustomPaint(
                painter: _CheckerPainter(brightness),
                child: ListenableBuilder(
                  listenable: rendered ?? const AlwaysStoppedAnimation(0),
                  builder: (context, _) {
                    final image = rendered?.composition;
                    if (image != null) {
                      return SizedBox.expand(
                        child: RawImage(image: image, fit: BoxFit.contain),
                      );
                    }
                    final busy =
                        loading ||
                        (rendered != null &&
                            rendered!.pending &&
                            !rendered!.failed);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumbnail.existsSync())
                          Image.file(
                            thumbnail,
                            key: ValueKey(version),
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                        if (busy)
                          Center(
                            child: LumoraProgressIndicator(
                              label: copy.previewUpdating,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter(this.brightness);
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) =>
      paintCheckerboard(canvas, Offset.zero & size, brightness);

  @override
  bool shouldRepaint(_CheckerPainter old) => old.brightness != brightness;
}
