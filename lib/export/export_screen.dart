/// Export settings, composition preview, memory preflight, and progress.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_media.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/media_model.dart';
import '../media/media_services.dart';
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import 'export_format.dart';
import 'export_job.dart';
import 'export_pipeline.dart';
import 'export_platform.dart';
import 'export_result_screen.dart';

/// Shared fade route for the export flow.
Route<T> exportRoute<T>(BuildContext context, WidgetBuilder builder) {
  final duration = LumoraMotion.resolve(context, LumoraMotion.normal);
  return PageRouteBuilder<T>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// Smallest custom long edge, in pixels.
const minCustomLongEdge = 64;

class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.projectId,
    this.fromWorkspace = false,
  });

  final String projectId;

  /// True when the editor is below this screen, so Continue editing pops.
  final bool fromWorkspace;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  ExportSettings _settings = const ExportSettings();
  late final TextEditingController _name;
  final _customEdge = TextEditingController();
  String? _customError;
  ExportJob? _job;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    final project = ProjectServices.read(context)?.notifier
        ?.byId(widget.projectId);
    _name = TextEditingController(text: project?.title ?? '');
  }

  @override
  void dispose() {
    _job?.cancel();
    _name.dispose();
    _customEdge.dispose();
    super.dispose();
  }

  void _update(ExportSettings settings) => setState(() => _settings = settings);

  String _fileName(AppLocalizations copy) {
    final cleaned = cleanExportName(_name.text, _settings.format);
    return cleaned.isEmpty
        ? cleanExportName(copy.untitledPhoto, _settings.format)
        : cleaned;
  }

  /// Checks memory first: a plan over the budget is explained and only a
  /// smaller size the person confirms is used. Nothing is reduced silently.
  Future<void> _export(Project project, ProjectLibrary library) async {
    final services = ProjectServices.read(context)!;
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (_checking || _job != null) return;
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
    var settings = _settings;
    final size = project.source.size;
    final geometry = project.edit.geometry;
    final plan = planExport(size, geometry, settings);
    final budget = resources.memoryBudget;
    if (plan.estimatedPeakBytes > budget) {
      final safe = settings.social == null
          ? largestSafeLongEdge(size, geometry, settings, budgetBytes: budget)
          : null;
      final accept = await LumoraDialog.show<bool>(
        context,
        title: copy.exportMemoryTitle,
        content: Text(
          safe == null
              ? copy.exportMemoryNoOptionBody(
                  formatCount(plan.canvasWidth, locale),
                  formatCount(plan.canvasHeight, locale),
                )
              : copy.exportMemoryBody(
                  formatCount(plan.canvasWidth, locale),
                  formatCount(plan.canvasHeight, locale),
                  formatBytes(plan.estimatedPeakBytes, locale),
                  formatBytes(budget, locale),
                  formatCount(safe, locale),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(safe == null ? copy.closeAction : copy.cancelAction),
          ),
          if (safe != null)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(copy.exportAtSize(formatCount(safe, locale))),
            ),
        ],
      );
      if (accept != true || safe == null || !mounted) return;
      settings = settings.copyWith(
        resolution: ResolutionChoice.custom,
        customLongEdge: safe,
      );
      _customEdge.text = '$safe';
      setState(() {
        _settings = settings;
        _customError = null;
      });
    }
    await _run(project, library, settings, copy);
  }

  Future<void> _run(
    Project project,
    ProjectLibrary library,
    ExportSettings settings,
    AppLocalizations copy,
  ) async {
    final services = ProjectServices.read(context)!;
    final navigator = Navigator.of(context);
    final environment = library.environment;
    if (environment == null) return;
    final job = ExportJob(
      source: library.sourceFile(project.id),
      sourceSize: project.source.size,
      geometry: project.edit.geometry,
      recipe: project.edit.recipe,
      settings: settings,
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
        // The file exists either way; only the history entry is missing.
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
    if (project == null) {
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
    final missing = library.hasMissingSource(project.id);
    final job = _job;
    return ListenableBuilder(
      listenable: job ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) {
        final running = job?.isRunning ?? false;
        final plan = planExport(
          project.source.size,
          project.edit.geometry,
          _settings,
        );
        final preview = _CompositionPreview(
          plan: plan,
          background: _settings.effectiveBackground,
          thumbnail: library.thumbnailFile(project.id),
          version: library.thumbnailVersion(project.id),
        );
        final settings = AbsorbPointer(
          absorbing: running || _checking,
          child: _SettingsForm(
            project: project,
            plan: plan,
            settings: _settings,
            name: _name,
            customEdge: _customEdge,
            customError: _customError,
            onChanged: _update,
            onCustomEdge: (text) => _onCustomEdge(text, project),
          ),
        );
        final action = ExportActionPanel(
          job: job,
          checking: _checking,
          missingSource: missing,
          canExport: !missing && _customError == null,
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
                                constraints.maxHeight * 0.42,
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

  void _onCustomEdge(String text, Project project) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final original = _originalLongEdge(project);
    final value = int.tryParse(text);
    if (value == null || value < minCustomLongEdge || value > original) {
      setState(
        () => _customError = copy.exportCustomSizeError(
          formatCount(minCustomLongEdge, locale),
          formatCount(original, locale),
        ),
      );
      return;
    }
    setState(() {
      _customError = null;
      _settings = _settings.copyWith(customLongEdge: value);
    });
  }
}

/// Long edge of the edit crop at source resolution.
int _originalLongEdge(Project project) {
  final plan = planExport(
    project.source.size,
    project.edit.geometry,
    const ExportSettings(),
  );
  return math.max(plan.cropWidth, plan.cropHeight);
}

class _SettingsForm extends StatelessWidget {
  const _SettingsForm({
    required this.project,
    required this.plan,
    required this.settings,
    required this.name,
    required this.customEdge,
    required this.customError,
    required this.onChanged,
    required this.onCustomEdge,
  });

  final Project project;
  final ExportPlan plan;
  final ExportSettings settings;
  final TextEditingController name;
  final TextEditingController customEdge;
  final String? customError;
  final ValueChanged<ExportSettings> onChanged;
  final ValueChanged<String> onCustomEdge;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: tokens.secondaryText,
    );
    final original = _originalLongEdge(project);
    final social = settings.social;
    final format = settings.format;
    String px(int w, int h) =>
        copy.pixelSize(formatCount(w, locale), formatCount(h, locale));

    // The axis along which a filled photo extends past the canvas.
    final overflowX = plan.contentWidth > plan.canvasWidth;
    final overflowY = plan.contentHeight > plan.canvasHeight;
    final showPosition =
        social != null &&
        settings.fit == CompositionFit.fill &&
        (overflowX || overflowY);
    final showBackground =
        (social != null && settings.fit == CompositionFit.pad) ||
        project.source.format != ImageFormat.jpeg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LumoraSpacing.xs),
        ValueListenableBuilder(
          valueListenable: name,
          builder: (context, value, _) => TextField(
            controller: name,
            maxLength: 60,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            decoration: InputDecoration(
              labelText: copy.exportFileName,
              helperText: copy.exportFileNameHelp(
                cleanExportName(value.text, format).isEmpty
                    ? cleanExportName(copy.untitledPhoto, format)
                    : cleanExportName(value.text, format),
              ),
              helperMaxLines: 3,
            ),
          ),
        ),
        ExportSection(copy.exportFormat),
        SegmentedButton<ExportFormat>(
          showSelectedIcon: false,
          segments: [
            for (final f in ExportFormat.images)
              ButtonSegment(value: f, label: Text(f.label)),
          ],
          selected: {format},
          onSelectionChanged: (value) =>
              onChanged(settings.copyWith(format: value.single)),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(
          format == ExportFormat.jpeg
              ? copy.formatJpegHelp
              : copy.formatPngHelp,
          style: secondary,
        ),
        if (format == ExportFormat.jpeg) ...[
          const SizedBox(height: LumoraSpacing.sm),
          LumoraSlider(
            label: copy.exportQuality,
            value: settings.quality.toDouble(),
            min: 60,
            max: 100,
            divisions: 8,
            formatValue: (v) => '${v.round()}',
            onChanged: (v) => onChanged(settings.copyWith(quality: v.round())),
          ),
          Text(copy.exportQualityValue(settings.quality), style: secondary),
        ],
        ExportSection(copy.exportSocialSize),
        ExportChipGroup<SocialPreset?>(
          values: [null, ...SocialPreset.values],
          selected: social,
          label: (preset) => preset == null
              ? copy.socialNone
              : '${_socialName(preset, copy)}\n${px(preset.width, preset.height)}',
          onSelected: (preset) => onChanged(
            preset == null
                ? settings.copyWith(clearSocial: true)
                : settings.copyWith(social: preset, alignX: 0, alignY: 0),
          ),
        ),
        if (social != null) ...[
          const SizedBox(height: LumoraSpacing.sm),
          SegmentedButton<CompositionFit>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: CompositionFit.fill,
                label: Text(copy.fitFill),
              ),
              ButtonSegment(
                value: CompositionFit.pad,
                label: Text(copy.fitPad),
              ),
            ],
            selected: {settings.fit},
            onSelectionChanged: (value) => onChanged(
              settings.copyWith(fit: value.single, alignX: 0, alignY: 0),
            ),
          ),
          const SizedBox(height: LumoraSpacing.xs),
          Text(
            settings.fit == CompositionFit.fill
                ? copy.fitFillHelp
                : copy.fitPadHelp,
            style: secondary,
          ),
          if (showPosition) ...[
            const SizedBox(height: LumoraSpacing.sm),
            LumoraSlider(
              label: overflowX
                  ? copy.positionHorizontal
                  : copy.positionVertical,
              value: overflowX ? settings.alignX : settings.alignY,
              min: -1,
              max: 1,
              divisions: 20,
              formatValue: (v) => '${((v + 1) * 50).round()}%',
              onChanged: (v) => onChanged(
                overflowX
                    ? settings.copyWith(alignX: v)
                    : settings.copyWith(alignY: v),
              ),
            ),
          ],
        ] else ...[
          ExportSection(copy.exportResolution),
          ExportChipGroup<ResolutionChoice>(
            values: ResolutionChoice.values,
            selected: settings.resolution,
            enabled: (choice) {
              final edge = choice.longEdge;
              return edge == null || edge < original;
            },
            label: (choice) => switch (choice) {
              ResolutionChoice.original => copy.resolutionOriginal(
                formatCount(original, locale),
              ),
              ResolutionChoice.custom => copy.resolutionCustom,
              _ => copy.resolutionLongEdge(
                formatCount(choice.longEdge!, locale),
              ),
            },
            onSelected: (choice) {
              var next = settings.copyWith(resolution: choice);
              if (choice == ResolutionChoice.custom &&
                  settings.customLongEdge == null) {
                final start = math.min(original, 2048);
                customEdge.text = '$start';
                next = next.copyWith(customLongEdge: start);
              }
              onChanged(next);
            },
          ),
          if (settings.resolution == ResolutionChoice.custom) ...[
            const SizedBox(height: LumoraSpacing.sm),
            TextField(
              controller: customEdge,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              onChanged: onCustomEdge,
              decoration: InputDecoration(
                labelText: copy.resolutionCustomLabel,
                suffixText: 'px',
                errorText: customError,
                errorMaxLines: 3,
              ),
            ),
          ],
        ],
        if (showBackground) ...[
          ExportSection(copy.exportBackground),
          ExportChipGroup<ExportBackground>(
            values: ExportBackground.values,
            selected: settings.effectiveBackground,
            enabled: (b) =>
                b != ExportBackground.transparent || format.supportsAlpha,
            label: (b) => switch (b) {
              ExportBackground.white => copy.backgroundWhite,
              ExportBackground.black => copy.backgroundBlack,
              ExportBackground.transparent => copy.backgroundTransparent,
            },
            onSelected: (b) => onChanged(settings.copyWith(background: b)),
          ),
          if (!format.supportsAlpha) ...[
            const SizedBox(height: LumoraSpacing.xs),
            Text(copy.backgroundJpegNote, style: secondary),
          ],
        ],
        ExportSection(copy.exportPrivacyTitle),
        Text(copy.exportPrivacyBody, style: secondary),
        const SizedBox(height: LumoraSpacing.md),
      ],
    );
  }
}

String _socialName(SocialPreset preset, AppLocalizations copy) =>
    switch (preset) {
      SocialPreset.square => copy.socialSquare,
      SocialPreset.portrait => copy.socialPortrait,
      SocialPreset.story => copy.socialStory,
      SocialPreset.landscape => copy.socialLandscape,
      SocialPreset.portraitPhoto => copy.socialPortraitPhoto,
      SocialPreset.marketplace => copy.socialMarketplace,
    };

class ExportSection extends StatelessWidget {
  const ExportSection(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: LumoraSpacing.lg,
      bottom: LumoraSpacing.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

class ExportChipGroup<T> extends StatelessWidget {
  const ExportChipGroup({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.enabled,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;
  final bool Function(T value)? enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Wrap(
      spacing: LumoraSpacing.xs,
      runSpacing: LumoraSpacing.xxs,
      children: [
        for (final value in values)
          ChoiceChip(
            label: Text(label(value)),
            selected: value == selected,
            showCheckmark: false,
            selectedColor: tokens.action,
            labelStyle: TextStyle(
              color: value == selected
                  ? tokens.onAction
                  : theme.colorScheme.onSurface,
            ),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (enabled?.call(value) ?? true)
                ? (_) => onSelected(value)
                : null,
          ),
      ],
    );
  }
}

/// The export canvas drawn to scale from the saved thumbnail, using the same
/// plan the renderer uses: content size, offsets, and background.
class _CompositionPreview extends StatelessWidget {
  const _CompositionPreview({
    required this.plan,
    required this.background,
    required this.thumbnail,
    required this.version,
  });

  final ExportPlan plan;
  final ExportBackground background;
  final File thumbnail;
  final int version;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final size = copy.pixelSize(
      formatCount(plan.canvasWidth, locale),
      formatCount(plan.canvasHeight, locale),
    );
    return ColoredBox(
      color: LumoraEditorColors.canvas(theme.brightness),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(LumoraSpacing.md),
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = math.min(
                    box.maxWidth / plan.canvasWidth,
                    box.maxHeight / plan.canvasHeight,
                  );
                  final w = plan.canvasWidth * scale;
                  final h = plan.canvasHeight * scale;
                  return Center(
                    child: Semantics(
                      image: true,
                      label: copy.compositionPreview(size),
                      child: SizedBox(
                        width: w,
                        height: h,
                        child: ClipRect(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child:
                                    background == ExportBackground.transparent
                                    ? const CustomPaint(
                                        painter: _CheckerPainter(),
                                      )
                                    : ColoredBox(
                                        color:
                                            background == ExportBackground.white
                                            ? const Color(0xFFFFFFFF)
                                            : const Color(0xFF000000),
                                      ),
                              ),
                              Positioned(
                                left: plan.offsetX * scale,
                                top: plan.offsetY * scale,
                                width: plan.contentWidth * scale,
                                height: plan.contentHeight * scale,
                                child: Image.file(
                                  thumbnail,
                                  key: ValueKey(version),
                                  fit: BoxFit.fill,
                                  gaplessPlayback: true,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: LumoraEditorColors.cropGuide,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              LumoraSpacing.md,
              0,
              LumoraSpacing.md,
              LumoraSpacing.sm,
            ),
            child: Column(
              children: [
                Text(
                  size,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge,
                ),
                if (plan.upscaled)
                  Text(
                    copy.exportUpscaledNote,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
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

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 8.0;
    final light = Paint()..color = const Color(0xFFF2F3F5);
    final dark = Paint()..color = const Color(0xFFD5D8DD);
    canvas.drawRect(Offset.zero & size, light);
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        if (((x + y) / cell).round().isOdd) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), dark);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter oldDelegate) => false;
}

String exportStageLabel(ExportStage stage, AppLocalizations copy) =>
    switch (stage) {
      ExportStage.preparing => copy.stagePreparing,
      ExportStage.decoding => copy.stageDecoding,
      ExportStage.rendering => copy.stageRendering,
      ExportStage.encoding => copy.stageEncoding,
      ExportStage.finalizing => copy.stageFinalizing,
      ExportStage.completed => copy.stageCompleted,
      ExportStage.cancelled => copy.exportCancelled,
      ExportStage.failed => copy.stageFailed,
    };

String exportFailureMessage(ExportFailure? failure, AppLocalizations copy) =>
    switch (failure) {
      ExportFailure.missingSource => copy.exportErrorMissingSource,
      ExportFailure.insufficientStorage => copy.exportErrorStorage,
      ExportFailure.insufficientMemory => copy.exportErrorMemory,
      ExportFailure.decodeFailed => copy.exportErrorDecode,
      ExportFailure.encodeFailed => copy.exportErrorEncode,
      ExportFailure.unsupportedFormat => copy.exportErrorUnsupported,
      ExportFailure.failed || null => copy.exportErrorGeneric,
    };

class ExportActionPanel extends StatelessWidget {
  const ExportActionPanel({
    super.key,
    required this.job,
    required this.checking,
    required this.missingSource,
    required this.canExport,
    required this.onExport,
    required this.onCancel,
    required this.onDismissFailure,
  });

  final ExportJob? job;
  final bool checking;
  final bool missingSource;
  final bool canExport;
  final VoidCallback onExport;
  final VoidCallback onCancel;
  final VoidCallback onDismissFailure;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final job = this.job;
    final Widget child;
    if (job != null && job.isRunning) {
      final stage = exportStageLabel(job.stage, copy);
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              job.cancelRequested ? copy.exportCancelling : stage,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: LumoraSpacing.xs),
          LumoraProgressIndicator(label: stage, value: job.progress),
          const SizedBox(height: LumoraSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: LumoraButton(
              label: copy.cancelAction,
              outlined: true,
              onPressed: job.cancelRequested ? null : onCancel,
            ),
          ),
        ],
      );
    } else if (job != null && job.stage == ExportStage.failed) {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              exportFailureMessage(job.failure, copy),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          const SizedBox(height: LumoraSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: LumoraButton(
              label: copy.retryAction,
              onPressed: onDismissFailure,
            ),
          ),
        ],
      );
    } else {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (missingSource) ...[
            Text(
              copy.exportErrorMissingSource,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: LumoraSpacing.xs),
          ],
          LumoraButton(
            label: checking ? copy.exportChecking : copy.exportAction,
            icon: Icons.ios_share,
            onPressed: canExport && !checking ? onExport : null,
          ),
        ],
      );
    }
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(LumoraSpacing.md),
        child: child,
      ),
    );
  }
}
