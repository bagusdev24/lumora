/// Export settings, progress and result of a video project.
library;

import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_media.dart';
import '../design_system/lumora_theme.dart';
import '../export/export_format.dart';
import '../export/export_pipeline.dart' show cleanExportName;
import '../export/export_platform.dart';
import '../export/export_screen.dart' show exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart' show formatBytes, formatCount;
import '../multimedia/media_job.dart';
import '../multimedia/video_export.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import 'video_copy.dart';
import 'video_export_job.dart';
import 'video_import_screen.dart' show VideoInfoRow;
import 'video_project.dart';

class VideoExportScreen extends StatefulWidget {
  const VideoExportScreen({
    super.key,
    required this.projectId,
    this.fromWorkspace = false,
  });
  final String projectId;
  final bool fromWorkspace;

  @override
  State<VideoExportScreen> createState() => _VideoExportScreenState();
}

class _VideoExportScreenState extends State<VideoExportScreen> {
  static const _audioBitrate = 128000;

  late final ProjectServices _services;
  late final VideoProjectData _data;
  late final List<ExportSize> _sizes;
  late final List<int> _rates;
  late final TextEditingController _name;
  late ExportSize _size;
  late int _fps;
  VideoQuality _quality = VideoQuality.standard;
  bool _audio = true;

  /// Null while the device is being asked.
  bool? _supported;
  VideoExportJob? _job;
  VideoExportFailure? _failure;

  @override
  void initState() {
    super.initState();
    _services = ProjectServices.read(context)!;
    final project = _services.notifier!.byId(widget.projectId)!;
    _data = project.video!;
    _sizes = exportSizes(_data);
    _rates = exportFrameRates(_data);
    _size = recommendedSize(_sizes);
    _fps = _rates.contains(30) ? 30 : _rates.last;
    _name = TextEditingController(text: project.title);
    _ask();
  }

  @override
  void dispose() {
    _job?.dispose();
    _name.dispose();
    super.dispose();
  }

  VideoExportSettings get _settings => VideoExportSettings(
    width: _size.size.width.round(),
    height: _size.size.height.round(),
    fps: _fps,
    videoBitrate: _quality.bitrate(_size.shortEdge, _fps),
    audioBitrate: _sound ? _audioBitrate : 0,
  );

  bool get _canHaveSound =>
      _data.clips.any((c) => _data.assetOf(c).info.hasAudio && c.look.gain > 0);
  bool get _sound => _audio && _canHaveSound;

  Future<void> _ask() async {
    final settings = _settings;
    bool? answer;
    try {
      answer = await _services.video.canEncode(settings);
    } on Object {
      answer = true; // The export itself asks again and reports a failure.
    }
    // Settings changed while the device was answering.
    if (!mounted || settings.videoBitrate != _settings.videoBitrate) return;
    if (settings.width != _settings.width || settings.fps != _settings.fps) {
      return;
    }
    setState(() => _supported = answer);
  }

  void _change(VoidCallback change) {
    setState(() {
      change();
      _supported = null;
      _failure = null;
    });
    _ask();
  }

  Future<void> _start() async {
    if (_job != null) return;
    final c = AppLocalizations.of(context)!;
    final library = _services.notifier!;
    final cleaned = cleanExportName(_name.text, ExportFormat.mp4);
    final dir = library.projectDir(widget.projectId).path;
    final job = VideoExportJob(
      platform: _services.video,
      resources: _services.platform.resources,
      data: _data,
      pathOf: (a) => '$dir/assets/${a.fileName}',
      settings: _settings,
      includeAudio: _audio,
      fileName: cleaned.isEmpty
          ? cleanExportName(c.vidExportUntitled, ExportFormat.mp4)
          : cleaned,
      exportsDir: library.environment!.exportsDir,
    );
    setState(() {
      _job = job;
      _failure = null;
    });
    await job.run();
    if (!mounted) return;
    final result = job.result;
    if (result == null) {
      setState(() {
        _job = null;
        _failure = job.failure;
      });
      job.dispose();
      if (job.failure == null) {
        LumoraSnackbar.show(context, message: c.vidExportCancelled);
      }
      return;
    }
    final record = ExportRecord(
      at: DateTime.now().toUtc(),
      format: ExportFormat.mp4,
      width: result.info.width,
      height: result.info.height,
      byteSize: result.info.byteSize,
    );
    try {
      await library.update(widget.projectId, (p) => p.withExport(record));
    } on Object catch (error) {
      // The file exists either way; only the history entry is missing.
      debugPrint('Lumora: export record failed: ${error.runtimeType}');
    }
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      exportRoute<void>(
        context,
        (_) => VideoResultScreen(
          result: result,
          projectId: widget.projectId,
          recordAt: record.at,
          fromWorkspace: widget.fromWorkspace,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final job = _job;
    return PopScope(
      canPop: job == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) job?.cancel();
      },
      child: Scaffold(
        appBar: LumoraAppBar(title: Text(c.vidExportTitle)),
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
                children: job == null ? _settingsView(c) : [_Progress(job)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _settingsView(AppLocalizations c) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final size = formatBytes(
      _settings.estimatedBytes(_data.durationUs),
      locale,
    );
    final length = formatTimecode(_data.durationUs);
    Widget group(String title, List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(top: LumoraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          Wrap(spacing: LumoraSpacing.xs, children: chips),
        ],
      ),
    );
    Widget note(String text) => Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: LumoraThemeTokens.of(context).secondaryText,
      ),
    );
    return [
      if (_failure case final failure?) ...[
        Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: LumoraSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.vidExportFailedTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(exportFailureCopy(failure, c)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: LumoraSpacing.lg),
      ],
      LumoraTextField(label: c.vidExportName, controller: _name),
      group(c.vidExportSize, [
        for (final s in _sizes)
          LumoraCategoryChip(
            label: c.vidExportSizeValue(
              s.shortEdge,
              s.size.width.round(),
              s.size.height.round(),
            ),
            selected: s.shortEdge == _size.shortEdge,
            onSelected: (_) => _change(() => _size = s),
          ),
      ]),
      if (_size.enlarges) note(c.vidExportEnlarges),
      group(c.vidExportFps, [
        for (final fps in _rates)
          LumoraCategoryChip(
            label: c.vidInfoFpsValue('$fps'),
            selected: fps == _fps,
            onSelected: (_) => _change(() => _fps = fps),
          ),
      ]),
      note(c.vidExportFpsNote),
      group(c.vidExportQuality, [
        for (final (q, label) in [
          (VideoQuality.small, c.vidQualitySmall),
          (VideoQuality.standard, c.vidQualityStandard),
          (VideoQuality.high, c.vidQualityHigh),
        ])
          LumoraCategoryChip(
            label: label,
            selected: q == _quality,
            onSelected: (_) => _change(() => _quality = q),
          ),
      ]),
      const SizedBox(height: LumoraSpacing.xs),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(c.vidExportAudio),
        subtitle: _canHaveSound ? null : Text(c.vidExportNoAudio),
        value: _sound,
        onChanged: _canHaveSound ? (v) => _change(() => _audio = v) : null,
      ),
      const SizedBox(height: LumoraSpacing.xs),
      Text(
        _sound
            ? c.vidExportEstimate(size, length)
            : c.vidExportEstimateSilent(size, length),
      ),
      if (_supported == false) ...[
        const SizedBox(height: LumoraSpacing.xs),
        Semantics(
          liveRegion: true,
          child: Text(
            c.vidExportUnsupported,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
      ],
      const SizedBox(height: LumoraSpacing.lg),
      LumoraButton(
        label: c.vidExportStart,
        onPressed: _supported ?? false ? _start : null,
      ),
      const SizedBox(height: LumoraSpacing.xs),
      note(c.vidExportKeepOpen),
    ];
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.job);
  final VideoExportJob job;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListenableBuilder(
      listenable: job,
      builder: (context, _) {
        final state = job.state;
        final stopping = state.state == MediaJobState.cancelling;
        final value = stopping || job.checking || state.progress == 0
            ? null
            : state.progress;
        final label = stopping
            ? c.vidExportCancelling
            : job.checking
            ? c.vidExportChecking
            : value == null
            ? c.vidExportStarting
            : c.vidExporting;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: LumoraSpacing.xl),
            Semantics(
              liveRegion: true,
              child: Text(label, style: theme.textTheme.headlineSmall),
            ),
            const SizedBox(height: LumoraSpacing.md),
            LumoraProgressIndicator(label: label, value: value),
            if (value != null) ...[
              const SizedBox(height: LumoraSpacing.xs),
              Text(NumberFormat.percentPattern(locale).format(value)),
            ],
            const SizedBox(height: LumoraSpacing.lg),
            Text(c.vidExportKeepOpen),
            const SizedBox(height: LumoraSpacing.lg),
            LumoraButton(
              label: c.cancelAction,
              outlined: true,
              onPressed: stopping ? null : job.cancel,
            ),
          ],
        );
      },
    );
  }
}

enum _Gallery { idle, saving, saved, failed }

class VideoResultScreen extends StatefulWidget {
  const VideoResultScreen({
    super.key,
    required this.result,
    required this.projectId,
    required this.recordAt,
    required this.fromWorkspace,
  });
  final VideoExportResult result;
  final String projectId;
  final DateTime recordAt;
  final bool fromWorkspace;

  @override
  State<VideoResultScreen> createState() => _VideoResultScreenState();
}

class _VideoResultScreenState extends State<VideoResultScreen> {
  DeviceResources? _resources;
  _Gallery _gallery = _Gallery.idle;
  bool _sharing = false, _shareFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    DeviceResources resources;
    try {
      resources = await ProjectServices.read(context)!.platform.resources();
    } on Object {
      resources = const DeviceResources(
        availableMemory: null,
        freeStorage: null,
      );
    }
    if (mounted) setState(() => _resources = resources);
  }

  Future<void> _save() async {
    final services = ProjectServices.read(context)!;
    setState(() => _gallery = _Gallery.saving);
    try {
      await services.platform.saveToGallery(
        path: widget.result.file.path,
        displayName: widget.result.fileName,
        format: ExportFormat.mp4,
      );
    } on Object catch (error) {
      debugPrint('Lumora: gallery save failed: ${error.runtimeType}');
      if (mounted) setState(() => _gallery = _Gallery.failed);
      return;
    }
    if (mounted) setState(() => _gallery = _Gallery.saved);
    final library = services.notifier!;
    try {
      // The project may have been edited while the gallery was copying.
      await library.update(
        widget.projectId,
        (p) => p.copyWith(
          exports: [
            for (final r in p.exports)
              r.at == widget.recordAt ? r.markSaved() : r,
          ],
        ),
      );
    } on Object catch (error) {
      debugPrint('Lumora: export record update failed: ${error.runtimeType}');
    }
  }

  Future<void> _share() async {
    final platform = ProjectServices.read(context)!.platform;
    setState(() {
      _sharing = true;
      _shareFailed = false;
    });
    try {
      await platform.share(
        path: widget.result.file.path,
        format: ExportFormat.mp4,
      );
    } on Object catch (error) {
      debugPrint('Lumora: share failed: ${error.runtimeType}');
      _shareFailed = true;
    }
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale)
      ..maximumFractionDigits = 1;
    final info = widget.result.info;
    final gallery = _resources?.gallerySupported;
    final share = _resources?.shareSupported;
    return Scaffold(
      appBar: LumoraAppBar(title: Text(c.vidExportTitle)),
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
                    c.vidExportDoneTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                const SizedBox(height: LumoraSpacing.xs),
                Text(
                  c.vidExportDoneBody(
                    number.format(widget.result.elapsed.inMilliseconds / 1000),
                  ),
                ),
                const SizedBox(height: LumoraSpacing.lg),
                VideoInfoRow(c.vidExportName, widget.result.fileName),
                VideoInfoRow(
                  c.vidInfoDuration,
                  formatTimecode(info.durationUs),
                ),
                VideoInfoRow(
                  c.vidInfoSize,
                  c.pixelSize(
                    formatCount(info.width, locale),
                    formatCount(info.height, locale),
                  ),
                ),
                VideoInfoRow(c.vidInfoVideo, codecLabel(info.videoMime)),
                VideoInfoRow(
                  c.vidInfoAudio,
                  info.audioMime == null
                      ? c.vidInfoNoAudio
                      : codecLabel(info.audioMime!),
                ),
                VideoInfoRow(
                  c.vidInfoFileSize,
                  formatBytes(info.byteSize, locale),
                ),
                const SizedBox(height: LumoraSpacing.lg),
                LumoraButton(
                  label: switch (_gallery) {
                    _Gallery.saving => c.gallerySaving,
                    _Gallery.saved => c.gallerySavedShort,
                    _ => c.saveToGallery,
                  },
                  icon: _gallery == _Gallery.saved
                      ? Icons.check
                      : Icons.download_outlined,
                  onPressed:
                      gallery == true &&
                          (_gallery == _Gallery.idle ||
                              _gallery == _Gallery.failed)
                      ? _save
                      : null,
                ),
                if (_gallery == _Gallery.saved || _gallery == _Gallery.failed)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _gallery == _Gallery.saved
                          ? c.vidGallerySaved
                          : c.galleryFailed,
                    ),
                  ),
                if (gallery == false) Text(c.galleryUnsupported),
                const SizedBox(height: LumoraSpacing.xs),
                LumoraButton(
                  label: c.shareAction,
                  icon: Icons.ios_share,
                  outlined: true,
                  onPressed: share == true && !_sharing ? _share : null,
                ),
                Text(
                  _shareFailed
                      ? c.vidShareFailed
                      : share == false
                      ? c.vidShareUnavailable
                      : c.vidShareNote,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: LumoraSpacing.lg),
                if (widget.fromWorkspace)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(c.continueEditing),
                  ),
                TextButton(
                  onPressed: () => ProjectServices.showProjects(context),
                  child: Text(c.backToProjects),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
