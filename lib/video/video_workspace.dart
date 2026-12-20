/// The video editor: preview, transport, timeline and contextual tools.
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
import '../media/media_services.dart' show formatBytes;
import '../projects/project_autosave.dart' show SaveStatus;
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../projects/project_services.dart';
import 'frame_cache.dart';
import 'timeline_player.dart';
import 'video_asset.dart';
import 'video_autosave.dart';
import 'video_copy.dart';
import 'video_editor.dart';
import 'video_export_screen.dart';
import 'video_import_screen.dart';
import 'video_platform.dart';
import 'video_project.dart';
import 'video_stage.dart';
import 'video_thumbnail.dart';
import 'video_timeline.dart';
import 'video_tools.dart';

class VideoWorkspace extends StatefulWidget {
  const VideoWorkspace({super.key, required this.project});

  /// Read from disk just before opening.
  final Project project;

  @override
  State<VideoWorkspace> createState() => _VideoWorkspaceState();
}

class _VideoWorkspaceState extends State<VideoWorkspace> {
  late final ProjectLibrary _library;
  late final VideoPlatform _platform;
  late final VideoEditor _editor;
  late final TimelinePlayer _player;
  late final VideoAutosaver _autosaver;
  late final AppLifecycleListener _lifecycle;
  late FrameCache _frames;
  VideoTool? _tool;

  /// [_busy] from the tap until the other screen is gone.
  bool _leaving = false, _busy = false, _away = false, _hidden = false;
  String _loaded = '';

  @override
  void initState() {
    super.initState();
    final services = ProjectServices.read(context)!;
    _library = services.notifier!;
    _platform = services.video;
    _editor = VideoEditor(widget.project.video!);
    _player = TimelinePlayer(_platform, pathOf: _path);
    _frames = _newFrames();
    _autosaver = VideoAutosaver(
      editor: _editor,
      library: _library,
      project: widget.project,
      onSaved: (p) => _writeThumbnail(p.video!).ignore(),
    );
    _editor.addListener(_onEdit);
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _autosaver.flush().ignore();
        if (_busy || _leaving) return;
        // Another app may need the decoders now.
        _hidden = true;
        _frames.pause();
        _player.close().ignore();
      },
      onShow: () {
        if (!_hidden) return;
        _hidden = false;
        _frames.resume();
        _resume();
      },
    );
    _loaded = _playlist();
    _player.load(_editor.committed, atUs: 0).ignore();
    _writeThumbnail(_editor.committed).ignore();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _editor.removeListener(_onEdit);
    _autosaver.dispose();
    _player.dispose();
    _frames.dispose();
    _editor.dispose();
    super.dispose();
  }

  String get _dir => _library.projectDir(widget.project.id).path;
  String _path(VideoAsset asset) => '$_dir/assets/${asset.fileName}';
  FrameCache _newFrames() => FrameCache(
    _platform,
    directory: Directory('$_dir/previews'),
    pathOf: _path,
  );

  /// What the engine needs to know. Framing is drawn by Flutter.
  String _playlist() => [
    for (final c in _editor.clips)
      '${c.id}:${c.assetId}:${c.startUs}:${c.endUs}:${c.look.gain}',
  ].join('|');

  void _onEdit() {
    if (_tool != null &&
        _tool != VideoTool.canvas &&
        _editor.selected == null) {
      setState(() => _tool = null);
    }
    if (_editor.isDragging || _away || _hidden) return;
    final next = _playlist();
    if (next == _loaded) return;
    _loaded = next;
    _player.load(_editor.committed).ignore();
  }

  Future<void> _writeThumbnail(VideoProjectData data) async {
    final clip = data.clips.first;
    final frame = await _frames.request(data.assetOf(clip), clip.startUs).file;
    if (frame == null || !mounted) return;
    try {
      final png = await renderVideoThumbnail(frame, data);
      if (png != null) await _library.writeThumbnail(widget.project.id, png);
    } on Object catch (error) {
      debugPrint('Lumora: video thumbnail failed: ${error.runtimeType}');
    }
  }

  Future<void> _leave() async {
    if (_leaving || _busy) return;
    setState(() => _leaving = true);
    final navigator = Navigator.of(context);
    final c = AppLocalizations.of(context)!;
    _editor.commit();
    await _player.close();
    if (await _autosaver.end()) {
      if (mounted) navigator.pop();
      return;
    }
    if (!mounted) return;
    final leave = await LumoraDialog.show<bool>(
      context,
      title: c.leaveUnsavedTitle,
      content: Text(c.leaveUnsavedBody),
      actions: [
        TextButton(
          onPressed: () => navigator.pop(true),
          child: Text(c.leaveWithoutSaving),
        ),
        FilledButton(
          onPressed: () => navigator.pop(false),
          child: Text(c.keepEditing),
        ),
      ],
    );
    if (!mounted) return;
    if (leave == true) {
      navigator.pop();
    } else {
      setState(() => _leaving = false);
      _player.load(_editor.committed).ignore();
    }
  }

  /// One other screen at a time, however fast the taps come.
  Future<void> _once(Future<void> Function() visit) async {
    if (_busy || _leaving) return;
    setState(() => _busy = true);
    try {
      await visit();
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  /// Gives decoders back while another screen is open.
  Future<T?> _visit<T>(WidgetBuilder builder) async {
    _editor.commit();
    _away = true;
    _frames.pause();
    await _player.close();
    if (!mounted) return null;
    final result = await Navigator.of(context)
        .push<T>(exportRoute<T>(context, builder));
    _away = false;
    if (mounted) _frames.resume();
    return result;
  }

  void _resume({int? atUs}) {
    if (!mounted) return;
    _loaded = _playlist();
    _player.load(_editor.committed, atUs: atUs).ignore();
  }

  Future<void> _export() async {
    final c = AppLocalizations.of(context)!;
    _editor.commit();
    if (!await _autosaver.flush()) {
      if (mounted) LumoraSnackbar.show(context, message: c.saveStatusFailed);
      return;
    }
    await _visit<void>(
      (_) =>
          VideoExportScreen(projectId: widget.project.id, fromWorkspace: true),
    );
    _resume();
  }

  Future<void> _add() async {
    final c = AppLocalizations.of(context)!;
    // Said now, not after gigabytes were copied.
    if (!_editor.canAdd(VideoLimits.minDurationUs)) return _tell(_limit(c));
    if (!_editor.canStore(1)) return _tell(_full(c));
    final video = await _visit<ImportedVideo>(
      (_) => const VideoImportScreen(forClip: true),
    );
    if (video == null) return _resume();
    int? at;
    try {
      if (!_editor.canAdd(video.asset.info.durationUs)) {
        await _platform.discard(video.file.path);
        if (mounted) _tell(_limit(c));
      } else if (!_editor.canStore(video.asset.info.byteSize)) {
        await _platform.discard(video.file.path);
        if (mounted) _tell(_full(c));
      } else {
        await _library.adoptVideo(
          widget.project.id,
          video.asset.id,
          video.file,
        );
        _platform.discard(video.file.path).ignore(); // Its review frame.
        if (!mounted) return;
        _away = true; // Loaded once, below.
        _editor.addClip(video.asset);
        _away = false;
        at = _editor.track.startOf(_editor.selectedIndex);
      }
    } on Object catch (error) {
      debugPrint('Lumora: adding a clip failed: ${error.runtimeType}');
      _platform.discard(video.file.path).ignore();
      if (mounted) _tell(c.vidAddFailed);
    }
    _resume(atUs: at);
  }

  String _limit(AppLocalizations c) => c.vidLimitClips(
    VideoLimits.maxClips,
    VideoLimits.maxDurationUs ~/ 60000000,
  );

  String _full(AppLocalizations c) => c.vidLimitProject(
    VideoLimits.maxAssets,
    formatBytes(
      VideoLimits.maxProjectBytes,
      Localizations.localeOf(context).toLanguageTag(),
    ),
  );

  void _tell(String message) => LumoraSnackbar.show(context, message: message);

  void _setTool(VideoTool? tool) {
    _editor.commit();
    if (tool == VideoTool.frame) _player.pause();
    setState(() => _tool = tool);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final stage = VideoStage(
                editor: _editor,
                player: _player,
                frames: _frames,
                cropping: _tool == VideoTool.frame,
                onRetry: _resume,
              );
              final wide = box.maxWidth >= 840;
              final short =
                  box.maxWidth >= 560 && box.maxWidth > box.maxHeight * 1.3;
              final timeline = VideoTimeline(
                editor: _editor,
                player: _player,
                frames: _frames,
                clipHeight: wide && box.maxHeight >= 600 ? 72 : 56,
              );
              final transport = _Transport(editor: _editor, player: _player);
              Widget toolbar({bool wrap = false}) => VideoToolbar(
                editor: _editor,
                player: _player,
                tool: _tool,
                onTool: _setTool,
                wrap: wrap,
                onAdd: _leaving || _busy ? null : () => _once(_add),
              );
              final panel = switch (_tool) {
                null => null,
                final tool => Padding(
                  padding: const EdgeInsets.fromLTRB(
                    LumoraSpacing.md,
                    LumoraSpacing.xs,
                    LumoraSpacing.md,
                    LumoraSpacing.md,
                  ),
                  child: VideoToolPanel(
                    tool: tool,
                    editor: _editor,
                    player: _player,
                    onClose: () => _setTool(null),
                  ),
                ),
              };
              final bar = _TopBar(
                editor: _editor,
                autosaver: _autosaver,
                title: widget.project.title,
                onBack: _leaving || _busy ? null : _leave,
                onExport: _leaving || _busy ? null : () => _once(_export),
              );

              if (wide && box.maxHeight >= 600) {
                return Column(
                  children: [
                    bar,
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: stage),
                          SizedBox(
                            width: 336,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(LumoraSpacing.xs),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  toolbar(wrap: true),
                                  if (panel != null) ...[
                                    const Divider(),
                                    panel,
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    transport,
                    timeline,
                  ],
                );
              }
              if (short) {
                // Phone in landscape: the preview keeps its height, the
                // timeline gets most of the width.
                return Column(
                  children: [
                    bar,
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: math.min(box.maxWidth * .4, 420),
                            child: stage,
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  transport,
                                  if (panel == null || _tool == VideoTool.trim)
                                    timeline,
                                  panel ?? toolbar(),
                                ],
                              ),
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
                  bar,
                  Expanded(child: stage),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(160, box.maxHeight * .58),
                    ),
                    child: Material(
                      color: theme.scaffoldBackgroundColor,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          transport,
                          // An open tool takes the place of the timeline, so
                          // the preview stays visible on a phone.
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  if (panel == null || _tool == VideoTool.trim)
                                    timeline,
                                  panel ?? toolbar(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        bottomNavigationBar: _leaving
            ? LumoraProgressIndicator(label: c.saveStatusSaving)
            : null,
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.editor,
    required this.autosaver,
    required this.title,
    required this.onBack,
    required this.onExport,
  });
  final VideoEditor editor;
  final VideoAutosaver autosaver;
  final String title;
  final VoidCallback? onBack, onExport;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([editor, autosaver]),
      builder: (context, _) {
        final status = autosaver.status;
        final failed = status == SaveStatus.failed;
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LumoraSpacing.xxs,
            vertical: LumoraSpacing.xxs,
          ),
          child: Row(
            children: [
              LumoraIconButton(
                icon: Icons.arrow_back,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: onBack,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    Semantics(
                      liveRegion: failed,
                      child: Text(
                        switch (status) {
                          SaveStatus.idle => c.saveStatusIdle,
                          SaveStatus.unsaved => c.saveStatusUnsaved,
                          SaveStatus.saving => c.saveStatusSaving,
                          SaveStatus.saved => c.saveStatusSaved,
                          SaveStatus.failed => c.saveStatusFailed,
                        },
                        // A failure gets room for a longer message.
                        maxLines: failed ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: failed
                              ? theme.colorScheme.error
                              : LumoraThemeTokens.of(context).secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (failed)
                LumoraIconButton(
                  icon: Icons.refresh,
                  label: c.retrySaveAction,
                  onPressed: () => autosaver.flush().ignore(),
                ),
              LumoraIconButton(
                icon: Icons.undo,
                label: c.undoAction,
                onPressed: editor.canUndo ? editor.undo : null,
              ),
              LumoraIconButton(
                icon: Icons.redo,
                label: c.redoAction,
                onPressed: editor.canRedo ? editor.redo : null,
              ),
              LumoraIconButton(
                icon: Icons.ios_share,
                label: c.exportAction,
                onPressed: onExport,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({required this.editor, required this.player});
  final VideoEditor editor;
  final TimelinePlayer player;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xs),
      child: Row(
        children: [
          ListenableBuilder(
            listenable: player,
            builder: (_, _) => LumoraIconButton(
              icon: player.playing ? Icons.pause : Icons.play_arrow,
              label: player.playing ? c.vidPause : c.vidPlay,
              onPressed: player.error == null ? player.toggle : null,
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([player.position, editor]),
              // The playhead itself is announced by the timeline.
              builder: (_, _) => ExcludeSemantics(
                child: Text(
                  '${formatTimecode(player.position.value)} / '
                  '${formatTimecode(editor.durationUs)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
