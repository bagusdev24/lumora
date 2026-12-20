/// Choosing, copying and checking one video, for a new project or a new clip.
library;

import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../export/export_screen.dart' show exportRoute;
import '../l10n/generated/app_localizations.dart';
import '../media/import_screens.dart' show ImportPrivacyNote, ImportSourceRow;
import '../media/media_import.dart' show MediaSource;
import '../media/media_services.dart' show formatBytes, formatCount;
import '../multimedia/timeline.dart';
import '../projects/project_services.dart';
import '../projects/project_store.dart' show ProjectStore;
import '../text_cleaning.dart';
import 'video_asset.dart';
import 'video_copy.dart';
import 'video_platform.dart';
import 'video_project.dart';
import 'video_workspace.dart';

/// A checked working copy. The receiver owns the file.
typedef ImportedVideo = ({VideoAsset asset, File file});

class VideoImportScreen extends StatefulWidget {
  const VideoImportScreen({super.key, this.forClip = false});

  /// Returns the video to the editor instead of creating a project.
  final bool forClip;

  @override
  State<VideoImportScreen> createState() => _VideoImportScreenState();
}

class _VideoImportScreenState extends State<VideoImportScreen> {
  late final VideoPlatform _platform;
  bool _busy = false, _inspecting = false, _creating = false, _handed = false;
  (int, int?)? _progress;
  VideoProblem? _problem;
  MediaSource _source = MediaSource.photoPicker;
  PickedVideo? _picked;
  VideoAsset? _asset;
  File? _frame;

  @override
  void initState() {
    super.initState();
    _platform = ProjectServices.read(context)!.video;
  }

  @override
  void dispose() {
    if (_busy) _platform.cancelPick().ignore();
    _discard();
    super.dispose();
  }

  void _discard() {
    final picked = _picked;
    _picked = null;
    if (picked != null && !_handed) _platform.discard(picked.path).ignore();
  }

  Future<void> _choose(MediaSource source) async {
    if (_busy) return;
    _discard();
    setState(() {
      _busy = true;
      _inspecting = false;
      _source = source;
      _progress = null;
      _problem = null;
      _asset = null;
      _frame = null;
    });
    try {
      final picked = await _platform.pick(
        source,
        onProgress: (copied, total) {
          if (mounted) setState(() => _progress = (copied, total));
        },
      );
      if (picked == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (!mounted) {
        _platform.discard(picked.path).ignore();
        return;
      }
      _picked = picked;
      setState(() => _inspecting = true);
      final info = await _platform.inspect(picked.path);
      if (!mounted) return;
      if (info.problem() case final problem?) throw VideoException(problem);
      setState(() {
        _busy = false;
        _asset = VideoAsset(
          id: ProjectStore.newId(),
          name: _cleanName(picked.name),
          info: info,
        );
      });
      _loadFrame(picked.path).ignore();
    } on VideoException catch (error) {
      if (!mounted) return;
      _discard();
      setState(() {
        _busy = false;
        if (error.problem != VideoProblem.cancelled) _problem = error.problem;
      });
      if (error.problem == VideoProblem.cancelled) {
        LumoraSnackbar.show(
          context,
          message: AppLocalizations.of(context)!.importCancelled,
        );
      }
    }
  }

  static String _cleanName(String? name) {
    final clean = stripUnsafeCharacters(name ?? '').trim();
    return clean.length <= VideoAsset.maxNameLength
        ? clean
        : clean.substring(0, VideoAsset.maxNameLength);
  }

  Future<void> _loadFrame(String path) async {
    final output = '$path.part';
    try {
      await _platform.writeFrame(
        path: path,
        timeUs: 0,
        longEdge: 720,
        output: output,
      );
    } on VideoException {
      return; // The review works without a picture.
    } finally {
      _platform.closeFrames().ignore();
    }
    if (mounted && _picked?.path == path) {
      setState(() => _frame = File(output));
    }
  }

  Future<void> _accept() async {
    final picked = _picked, asset = _asset;
    if (picked == null || asset == null || _creating) return;
    final file = File(picked.path);
    final navigator = Navigator.of(context);
    if (widget.forClip) {
      _handed = true;
      navigator.pop<ImportedVideo>((asset: asset, file: file));
      return;
    }
    final c = AppLocalizations.of(context)!;
    final library = ProjectServices.read(context)!.notifier!;
    setState(() => _creating = true);
    try {
      final dot = asset.name.lastIndexOf('.');
      final title = dot > 0 ? asset.name.substring(0, dot) : asset.name;
      final project = await library.createVideo(
        files: {asset.id: file},
        title: title.trim().isEmpty ? c.vidExportUntitled : title,
        video: VideoProjectData(
          assets: [asset],
          track: TimelineTrack(
            id: ProjectStore.newId(),
            kind: TrackKind.video,
            items: [
              TimelineClip(
                id: ProjectStore.newId(),
                assetId: asset.id,
                assetDurationUs: asset.info.durationUs,
                startUs: 0,
                endUs: asset.info.durationUs,
              ),
            ],
          ),
        ),
      );
      _handed = true;
      _platform.discard(picked.path).ignore(); // Only its review frame is left.
      if (!mounted) return;
      navigator.pushReplacement(
        exportRoute<void>(context, (_) => VideoWorkspace(project: project)),
      );
    } on Object catch (error) {
      debugPrint('Lumora: video project failed: ${error.runtimeType}');
      if (!mounted) return;
      setState(() => _creating = false);
      LumoraSnackbar.show(context, message: c.vidCreateFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final asset = _asset;
    return PopScope(
      canPop: (!_busy || _inspecting) && !_creating,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _busy) _platform.cancelPick().ignore();
      },
      child: Scaffold(
        appBar: LumoraAppBar(title: Text(c.videoName)),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                // Each step starts at its top.
                key: ValueKey((asset?.id, _busy, _problem)),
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
                      asset == null ? c.vidImportTitle : c.vidReviewTitle,
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: LumoraSpacing.xs),
                  if (asset != null)
                    ..._review(c, asset, locale)
                  else ...[
                    Text(
                      c.vidImportIntro(
                        formatBytes(VideoLimits.maxBytes, locale),
                        VideoLimits.maxDurationUs ~/ 60000000,
                      ),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                    const SizedBox(height: LumoraSpacing.xl),
                    if (_problem case final problem?) ...[
                      _ProblemPanel(
                        problem: problem,
                        onRetry: () => _choose(_source),
                      ),
                      const SizedBox(height: LumoraSpacing.lg),
                    ],
                    if (_busy) _copying(c, locale) else ..._sources(c),
                    const SizedBox(height: LumoraSpacing.xxl),
                    ImportPrivacyNote(
                      title: c.importPrivacyTitle,
                      body: c.vidImportPrivacyBody,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _sources(AppLocalizations c) => [
    const Divider(height: 1),
    ImportSourceRow(
      icon: Icons.video_library_outlined,
      title: c.vidImportGallery,
      body: c.vidImportGalleryBody,
      onTap: () => _choose(MediaSource.photoPicker),
    ),
    const Divider(height: 1),
    ImportSourceRow(
      icon: Icons.folder_open_outlined,
      title: c.importFiles,
      body: c.importFilesBody,
      onTap: () => _choose(MediaSource.files),
    ),
    const Divider(height: 1),
  ];

  Widget _copying(AppLocalizations c, String locale) {
    final progress = _progress;
    final total = progress?.$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LumoraProgressIndicator(
          label: _inspecting ? c.vidInspecting : c.vidCopying,
          value: _inspecting || progress == null || total == null || total <= 0
              ? null
              : (progress.$1 / total).clamp(0, 1).toDouble(),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(
          _inspecting
              ? c.vidInspecting
              : progress == null
              ? c.vidCopying
              : total == null
              ? c.vidCopied(formatBytes(progress.$1, locale))
              : c.vidCopyingOf(
                  formatBytes(progress.$1, locale),
                  formatBytes(total, locale),
                ),
        ),
        const SizedBox(height: LumoraSpacing.sm),
        if (!_inspecting)
          LumoraButton(
            label: c.cancelAction,
            outlined: true,
            onPressed: () => _platform.cancelPick().ignore(),
          ),
      ],
    );
  }

  List<Widget> _review(AppLocalizations c, VideoAsset asset, String locale) {
    final info = asset.info;
    final number = NumberFormat.decimalPattern(locale)
      ..maximumFractionDigits = 2;
    final audio = info.audioMime;
    final rows = [
      (c.vidInfoDuration, formatTimecode(info.durationUs)),
      (
        c.vidInfoSize,
        c.pixelSize(
          formatCount(info.width, locale),
          formatCount(info.height, locale),
        ),
      ),
      (
        c.vidInfoFps,
        info.frameRate == null
            ? c.vidUnknown
            : c.vidInfoFpsValue(number.format(info.frameRate)),
      ),
      (c.vidInfoVideo, codecLabel(info.videoMime)),
      (
        c.vidInfoAudio,
        audio == null
            ? c.vidInfoNoAudio
            : !info.hasAudio
            ? c.vidInfoAudioUnsupported(codecLabel(audio))
            : c.vidInfoAudioValue(
                codecLabel(audio),
                info.channels?.toString() ?? '?',
                info.sampleRate == null
                    ? '?'
                    : number.format(info.sampleRate! / 1000),
              ),
      ),
      (
        c.vidInfoColor,
        switch (info.hdr) {
          true => c.vidInfoHdr,
          false => c.vidInfoSdr,
          null => c.vidUnknown,
        },
      ),
      (c.vidInfoFileSize, formatBytes(info.byteSize, locale)),
    ];
    final frame = _frame;
    return [
      Text(asset.name, style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: LumoraSpacing.md),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: Center(
          heightFactor: 1,
          child: AspectRatio(
            aspectRatio: info.width / info.height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(LumoraRadius.small),
              child: ColoredBox(
                color: LumoraEditorColors.chromeDark,
                child: frame == null
                    ? const Icon(
                        Icons.movie_outlined,
                        color: LumoraEditorColors.cropGuide,
                      )
                    : Image.file(
                        frame,
                        fit: BoxFit.cover,
                        semanticLabel: c.vidFrameLabel(asset.name),
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: LumoraSpacing.lg),
      for (final (label, value) in rows) VideoInfoRow(label, value),
      const SizedBox(height: LumoraSpacing.lg),
      LumoraButton(
        label: widget.forClip ? c.vidAddThisClip : c.vidCreateProject,
        onPressed: _creating ? null : _accept,
      ),
      const SizedBox(height: LumoraSpacing.xs),
      LumoraButton(
        label: c.vidChooseAnother,
        outlined: true,
        onPressed: _creating ? null : () => _choose(_source),
      ),
    ];
  }
}

/// A label and its value, side by side when both fit.
class VideoInfoRow extends StatelessWidget {
  const VideoInfoRow(this.label, this.value, {super.key});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xs),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: LumoraSpacing.md,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LumoraThemeTokens.of(context).secondaryText,
              ),
            ),
            Text(value, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _ProblemPanel extends StatelessWidget {
  const _ProblemPanel({required this.problem, required this.onRetry});
  final VideoProblem problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final (title, body) = videoProblemCopy(
      problem,
      c,
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: LumoraSpacing.xs),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: LumoraSpacing.xxs),
          Text(body),
          const SizedBox(height: LumoraSpacing.sm),
          LumoraButton(
            label: c.vidChooseAnother,
            outlined: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
