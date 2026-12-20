/// The preview: the clip under the playhead, framed like the export.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../multimedia/timeline.dart';
import 'frame_cache.dart';
import 'timeline_player.dart';
import 'video_asset.dart';
import 'video_canvas_math.dart';
import 'video_editor.dart';

/// One cached frame, or a neutral icon while it is missing.
class VideoFrame extends StatefulWidget {
  const VideoFrame({
    super.key,
    required this.cache,
    required this.asset,
    required this.timeUs,
    this.fit = BoxFit.cover,
  });

  final FrameCache cache;
  final VideoAsset asset;
  final int timeUs;
  final BoxFit fit;

  @override
  State<VideoFrame> createState() => _VideoFrameState();
}

class _VideoFrameState extends State<VideoFrame> {
  FrameRequest? _request;
  File? _file;
  late int _time;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(VideoFrame old) {
    super.didUpdateWidget(old);
    if (old.asset.id != widget.asset.id ||
        FrameCache.snap(widget.asset, widget.timeUs) != _time) {
      _load();
    }
  }

  Future<void> _load() async {
    _request?.cancel();
    _time = FrameCache.snap(widget.asset, widget.timeUs);
    final request = _request = widget.cache.request(widget.asset, _time);
    final file = await request.file;
    // A newer request is on its way; its answer wins.
    if (!mounted || !identical(request, _request) || file == null) return;
    setState(() => _file = file);
  }

  Future<void> _replace() async {
    final file = _file;
    if (file == null) return;
    _file = null;
    await FileImage(file).evict();
    await widget.cache.reportUnreadable(widget.asset, _time);
    if (mounted) await _load();
  }

  @override
  void dispose() {
    _request?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const empty = ColoredBox(
      color: LumoraEditorColors.chromeDark,
      child: Center(
        child: Icon(
          Icons.movie_outlined,
          size: 18,
          color: LumoraEditorColors.cropGuide,
        ),
      ),
    );
    final file = _file;
    if (file == null) return empty;
    return Image.file(
      file,
      fit: widget.fit,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) {
        scheduleMicrotask(_replace);
        return empty;
      },
    );
  }
}

class VideoStage extends StatelessWidget {
  const VideoStage({
    super.key,
    required this.editor,
    required this.player,
    required this.frames,
    required this.cropping,
    required this.onRetry,
  });

  final VideoEditor editor;
  final TimelinePlayer player;
  final FrameCache frames;

  /// Shows the whole selected clip with crop handles instead of the result.
  final bool cropping;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ColoredBox(
      color: LumoraEditorColors.canvas(theme.brightness),
      child: ListenableBuilder(
        listenable: Listenable.merge([editor, player]),
        builder: (context, _) {
          final data = editor.data;
          // While a removed clip is still playing, the last one is shown.
          final index = math.min(player.index, data.clips.length - 1);
          final selected = editor.selected;
          final crop = cropping && selected != null;
          final clip = crop ? selected : data.clips[index];
          final asset = data.assetOf(clip);
          final turns = clip.look.quarterTurns;
          final full = Size(
            asset.info.width.toDouble(),
            asset.info.height.toDouble(),
          );
          final visible = crop
              ? (turns.isOdd ? full.flipped : full)
              : data.visibleSize(clip);
          final error = player.error;
          return Semantics(
            label: copy.vidPreviewLabel,
            image: true,
            child: Padding(
              padding: EdgeInsets.all(crop ? LumoraSpacing.lg : 0),
              child: Center(
                child: AspectRatio(
                  aspectRatio: crop ? visible.aspectRatio : data.aspectRatio,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final canvas = box.biggest;
                      final rect = crop
                          ? Offset.zero & canvas
                          : placeClip(canvas, visible, fill: data.canvas.fill);
                      final window = crop ? ClipLook.whole : clip.look.crop;
                      return Stack(
                        clipBehavior: crop ? Clip.none : Clip.hardEdge,
                        children: [
                          // The matte of the export is black too.
                          const Positioned.fill(
                            child: ColoredBox(color: Color(0xFF000000)),
                          ),
                          Positioned.fromRect(
                            rect: rect,
                            child: RotatedBox(
                              quarterTurns: turns,
                              child: _Cropped(
                                window: window,
                                child: _picture(clip, asset),
                              ),
                            ),
                          ),
                          if (crop)
                            Positioned.fill(
                              child: RotatedBox(
                                quarterTurns: turns,
                                child: CropHandles(
                                  crop: clip.look.crop,
                                  onChanged: (crop) => editor.setLook(
                                    clip.look.copyWith(crop: crop),
                                  ),
                                  onEnd: editor.commit,
                                ),
                              ),
                            ),
                          if (error != null)
                            Positioned.fill(
                              child: _StageError(
                                message: switch (error) {
                                  'missing' => copy.vidPlayerMissing,
                                  'decode' => copy.vidPlayerDecode,
                                  _ => copy.vidPlayerFailed,
                                },
                                onRetry: onRetry,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _picture(TimelineClip clip, VideoAsset asset) {
    final texture = player.textureId;
    // The crop tool shows another clip than the player only briefly.
    final playing =
        player.index < editor.clips.length &&
        editor.clips[player.index].id == clip.id;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Seen until the first decoded frame arrives.
        VideoFrame(
          key: ValueKey(asset.id),
          cache: frames,
          asset: asset,
          timeUs: clip.startUs,
          fit: BoxFit.fill,
        ),
        if (texture != null && playing && player.error == null)
          RotatedBox(
            quarterTurns: player.correctsRotation
                ? 0
                : asset.info.rotation ~/ 90,
            child: Texture(textureId: texture),
          ),
      ],
    );
  }
}

/// Shows only [window] of [child], scaled to fill this box.
class _Cropped extends StatelessWidget {
  const _Cropped({required this.window, required this.child});
  final Rect window;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth / window.width, h = box.maxHeight / window.height;
      return ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: -window.left * w,
              top: -window.top * h,
              width: w,
              height: h,
              child: child,
            ),
          ],
        ),
      );
    },
  );
}

class _StageError extends StatelessWidget {
  const _StageError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xE615181D),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(LumoraSpacing.md),
        child: Column(
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: LumoraColors.frostWhite),
              ),
            ),
            const SizedBox(height: LumoraSpacing.xs),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: LumoraColors.frostWhite,
                side: const BorderSide(color: LumoraColors.frostWhite),
                minimumSize: const Size(48, 48),
              ),
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context)!.retryAction),
            ),
          ],
        ),
      ),
    ),
  );
}

enum _Grip { topLeft, topRight, bottomLeft, bottomRight, move }

/// Draggable crop frame in the clip's own, unturned coordinates. The sliders
/// in the panel do the same without a drag.
class CropHandles extends StatefulWidget {
  const CropHandles({
    super.key,
    required this.crop,
    required this.onChanged,
    required this.onEnd,
  });
  final Rect crop;
  final ValueChanged<Rect> onChanged;
  final VoidCallback onEnd;

  @override
  State<CropHandles> createState() => _CropHandlesState();
}

class _CropHandlesState extends State<CropHandles> {
  _Grip? _grip;
  Rect _start = ClipLook.whole;
  Offset _moved = Offset.zero;

  void _begin(DragStartDetails d, Size size) {
    _start = widget.crop;
    _moved = Offset.zero;
    final corners = {
      _Grip.topLeft: _start.topLeft,
      _Grip.topRight: _start.topRight,
      _Grip.bottomLeft: _start.bottomLeft,
      _Grip.bottomRight: _start.bottomRight,
    };
    var best = 36.0;
    var grip = _Grip.move;
    for (final MapEntry(:key, :value) in corners.entries) {
      final at = Offset(value.dx * size.width, value.dy * size.height);
      final distance = (at - d.localPosition).distance;
      if (distance < best) (best, grip) = (distance, key);
    }
    _grip = grip;
  }

  void _update(DragUpdateDetails d, Size size) {
    _moved += Offset(d.delta.dx / size.width, d.delta.dy / size.height);
    final s = _start, m = _moved;
    const min = ClipLook.minCrop;
    double low(double v, double limit) => v.clamp(0, limit - min).toDouble();
    double high(double v, double limit) => v.clamp(limit + min, 1).toDouble();
    widget.onChanged(switch (_grip!) {
      _Grip.move => s.translate(
        m.dx.clamp(-s.left, 1 - s.right),
        m.dy.clamp(-s.top, 1 - s.bottom),
      ),
      _Grip.topLeft => Rect.fromLTRB(
        low(s.left + m.dx, s.right),
        low(s.top + m.dy, s.bottom),
        s.right,
        s.bottom,
      ),
      _Grip.topRight => Rect.fromLTRB(
        s.left,
        low(s.top + m.dy, s.bottom),
        high(s.right + m.dx, s.left),
        s.bottom,
      ),
      _Grip.bottomLeft => Rect.fromLTRB(
        low(s.left + m.dx, s.right),
        s.top,
        s.right,
        high(s.bottom + m.dy, s.top),
      ),
      _Grip.bottomRight => Rect.fromLTRB(
        s.left,
        s.top,
        high(s.right + m.dx, s.left),
        high(s.bottom + m.dy, s.top),
      ),
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onPanStart: (d) => _begin(d, box.biggest),
      onPanUpdate: (d) => _update(d, box.biggest),
      onPanEnd: (_) => widget.onEnd(),
      onPanCancel: widget.onEnd,
      child: CustomPaint(painter: _CropPainter(widget.crop)),
    ),
  );
}

class _CropPainter extends CustomPainter {
  const _CropPainter(this.crop);
  final Rect crop;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(
      crop.left * size.width,
      crop.top * size.height,
      crop.right * size.width,
      crop.bottom * size.height,
    );
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRect(r),
        Paint()..color = LumoraEditorColors.cropScrim,
      )
      ..drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = LumoraEditorColors.cropLine,
      );
    final grip = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = LumoraEditorColors.cropLine;
    final arm = math.min(18.0, r.shortestSide / 3);
    for (final (corner, x, y) in [
      (r.topLeft, arm, arm),
      (r.topRight, -arm, arm),
      (r.bottomLeft, arm, -arm),
      (r.bottomRight, -arm, -arm),
    ]) {
      canvas
        ..drawLine(corner, corner.translate(x, 0), grip)
        ..drawLine(corner, corner.translate(0, y), grip);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.crop != crop;
}
