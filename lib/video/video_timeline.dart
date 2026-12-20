/// The timeline strip. The playhead stays in the middle and the clips scroll
/// under it. Only clips, frames and ticks near the screen are built.
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../multimedia/timeline.dart';
import 'frame_cache.dart';
import 'timeline_player.dart';
import 'video_copy.dart';
import 'video_editor.dart';
import 'video_stage.dart';

class VideoTimeline extends StatefulWidget {
  const VideoTimeline({
    super.key,
    required this.editor,
    required this.player,
    required this.frames,
    this.clipHeight = 56,
  });

  final VideoEditor editor;
  final TimelinePlayer player;
  final FrameCache frames;
  final double clipHeight;

  @override
  State<VideoTimeline> createState() => _VideoTimelineState();
}

class _VideoTimelineState extends State<VideoTimeline> {
  static const _minZoom = 4.0, _maxZoom = 240.0;
  final _scroll = ScrollController();

  /// Pixels per second.
  double _zoom = 48;
  bool _userScrolling = false;
  int? _dropAt;

  VideoEditor get editor => widget.editor;
  TimelinePlayer get player => widget.player;

  double _px(int us) => us * _zoom / 1000000;
  int _us(double px) => (px * 1000000 / _zoom).round();

  @override
  void initState() {
    super.initState();
    player.position.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  void dispose() {
    player.position.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  void _follow() {
    if (!mounted || _userScrolling || !_scroll.hasClients) return;
    final at = _px(player.position.value)
        .clamp(0.0, _scroll.position.maxScrollExtent);
    if ((at - _scroll.offset).abs() > .5) _scroll.jumpTo(at);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is UserScrollNotification) {
      final moving = n.direction != ScrollDirection.idle;
      if (moving && !_userScrolling && player.playing) player.pause();
      _userScrolling = moving;
    } else if (n is ScrollUpdateNotification && _userScrolling) {
      player.seek(_us(_scroll.offset));
    }
    return false;
  }

  void _setZoom(double zoom) {
    setState(() => _zoom = zoom.clamp(_minZoom, _maxZoom));
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  void _step(int us) {
    player.pause();
    player.seek(player.position.value + us);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final label = theme.textTheme.labelSmall!.copyWith(
      color: tokens.secondaryText,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final ruler = MediaQuery.textScalerOf(context).scale(label.fontSize!) + 12;
    final height = ruler + widget.clipHeight + LumoraSpacing.sm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, box) {
              final half = box.maxWidth / 2;
              return Stack(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      scrollDirection: Axis.horizontal,
                      child: ListenableBuilder(
                        listenable: Listenable.merge([editor, _scroll]),
                        builder: (context, _) => SizedBox(
                          width: _px(editor.durationUs) + box.maxWidth,
                          height: height,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: _visible(
                              c,
                              label,
                              ruler,
                              half,
                              box.maxWidth,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: half - 1,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: theme.colorScheme.error,
                        child: const SizedBox(width: 2),
                      ),
                    ),
                  ),
                  // Keyboard and TalkBack control of the playhead.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: ruler,
                    child: ValueListenableBuilder(
                      valueListenable: player.position,
                      builder: (_, at, _) => Semantics(
                        slider: true,
                        label: c.vidPlayhead,
                        value: c.vidTimeOf(
                          formatTimecode(at),
                          formatTimecode(editor.durationUs),
                        ),
                        increasedValue: formatTimecode(at + 1000000),
                        decreasedValue: formatTimecode(
                          math.max(0, at - 1000000),
                        ),
                        onIncrease: () => _step(1000000),
                        onDecrease: () => _step(-1000000),
                        // Draws nothing and lets touches through.
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            LumoraIconButton(
              icon: Icons.zoom_out,
              label: c.vidZoomOut,
              onPressed: _zoom <= _minZoom ? null : () => _setZoom(_zoom / 1.6),
            ),
            LumoraIconButton(
              icon: Icons.zoom_in,
              label: c.vidZoomIn,
              onPressed: _zoom >= _maxZoom ? null : () => _setZoom(_zoom * 1.6),
            ),
          ],
        ),
      ],
    );
  }

  /// Ticks, clips and handles between the screen edges.
  List<Widget> _visible(
    AppLocalizations c,
    TextStyle label,
    double ruler,
    double half,
    double width,
  ) {
    final offset = _scroll.hasClients ? _scroll.offset : 0.0;
    final from = offset - half - 100, to = offset + half + 100;
    final children = <Widget>[];

    // Ruler labels at least 64 px apart.
    const steps = [1, 2, 5, 10, 15, 30, 60, 120, 300, 600];
    final step = steps.firstWhere(
      (s) => s * _zoom >= 64 * math.max(1, label.fontSize! / 11),
      orElse: () => steps.last,
    );
    final total = editor.durationUs / 1000000;
    for (
      var s = math.max(0, from / _zoom ~/ step) * step;
      s <= total && s * _zoom <= to;
      s += step
    ) {
      children.add(
        Positioned(
          left: half + s * _zoom + 3,
          top: 0,
          child: ExcludeSemantics(
            child: Text(
              formatTimecode(s * 1000000, tenths: false),
              style: label,
            ),
          ),
        ),
      );
      children.add(
        Positioned(
          left: half + s * _zoom,
          top: 0,
          height: ruler - 4,
          child: ColoredBox(
            color: label.color!.withValues(alpha: .5),
            child: const SizedBox(width: 1),
          ),
        ),
      );
    }

    var start = 0;
    final clips = editor.clips;
    for (final (i, clip) in clips.indexed) {
      final left = _px(start), w = _px(clip.durationUs);
      if (left + w >= from && left <= to) {
        children.add(
          Positioned(
            left: half + left,
            top: ruler,
            width: math.max(2, w - 2),
            height: widget.clipHeight,
            child: _clip(c, i, clip, start, from - left, to - left),
          ),
        );
      }
      start += clip.durationUs;
    }

    final selected = editor.selectedIndex;
    if (selected >= 0) {
      final clip = clips[selected];
      final left = _px(editor.track.startOf(selected));
      for (final end in [false, true]) {
        children.add(
          Positioned(
            // Handles sit outside the clip, so short clips stay tappable.
            left: half + left + (end ? _px(clip.durationUs) - 2 : -48),
            top: ruler,
            width: 48,
            height: widget.clipHeight,
            child: _TrimHandle(
              key: ValueKey(end ? 'trim-end' : 'trim-start'),
              label: end ? c.vidEndHandle : c.vidStartHandle,
              atEnd: end,
              valueUs: end ? clip.endUs : clip.startUs,
              toUs: _us,
              onStart: player.pause,
              onChanged: (us) =>
                  end ? editor.trim(endUs: us) : editor.trim(startUs: us),
              onEnd: editor.commit,
            ),
          ),
        );
      }
    }
    if (_dropAt case final drop?) {
      children.add(
        Positioned(
          left: half + _px(editor.track.startOf(drop)) - 3,
          top: ruler - 4,
          height: widget.clipHeight + 8,
          child: ColoredBox(
            color: Theme.of(context).colorScheme.primary,
            child: const SizedBox(width: 4),
          ),
        ),
      );
    }
    return children;
  }

  Widget _clip(
    AppLocalizations c,
    int index,
    TimelineClip clip,
    int startUs,
    double from,
    double to,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final asset = editor.assetOf(clip.assetId)!;
    final selected = clip.id == editor.selectedId;
    final aspect = asset.info.width / asset.info.height;
    final tile = (widget.clipHeight * aspect).clamp(28.0, 120.0);
    final width = _px(clip.durationUs);
    final first = math.max(0, from ~/ tile), last = to ~/ tile;
    final silent = clip.look.gain == 0 || !asset.info.hasAudio;
    return Semantics(
      button: true,
      selected: selected,
      label: [
        c.vidClipLabel(
          index + 1,
          editor.clips.length,
          asset.name,
          formatTimecode(clip.durationUs),
        ),
        if (silent) c.vidMutedLabel,
      ].join(', '),
      onTap: () => editor.select(selected ? null : clip.id),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => editor.select(selected ? null : clip.id),
        onLongPressStart: (_) {
          player.pause();
          editor.select(clip.id);
          setState(() => _dropAt = index);
        },
        onLongPressMoveUpdate: (d) {
          final at = startUs + _us(d.localPosition.dx);
          setState(() => _dropAt = _slot(at));
        },
        onLongPressEnd: (_) {
          final drop = _dropAt;
          setState(() => _dropAt = null);
          if (drop != null) {
            editor.moveBy((drop > index ? drop - 1 : drop) - index);
          }
        },
        onLongPressCancel: () {
          if (_dropAt != null) setState(() => _dropAt = null);
        },
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LumoraRadius.small),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 3 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LumoraRadius.small),
            child: Stack(
              children: [
                for (var i = first; i <= last && i * tile < width; i++)
                  Positioned(
                    left: i * tile,
                    top: 0,
                    bottom: 0,
                    width: tile,
                    child: VideoFrame(
                      key: ValueKey((clip.id, i)),
                      cache: widget.frames,
                      asset: asset,
                      timeUs: math.min(
                        clip.startUs + _us(i * tile),
                        clip.endUs,
                      ),
                    ),
                  ),
                if (silent && width > 40)
                  const Positioned(
                    left: LumoraSpacing.xs,
                    bottom: LumoraSpacing.xxs,
                    child: _Badge(child: Icon(Icons.volume_off, size: 14)),
                  ),
                if (selected && width > 96)
                  Positioned(
                    right: LumoraSpacing.xs,
                    bottom: LumoraSpacing.xxs,
                    child: _Badge(
                      child: Text(
                        formatTimecode(clip.durationUs),
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 11, height: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The gap between clips nearest to a timeline position.
  int _slot(int us) {
    for (var i = 0; i < editor.clips.length; i++) {
      final start = editor.track.startOf(i);
      if (us < start + editor.clips[i].durationUs ~/ 2) return i;
    }
    return editor.clips.length;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xCC15181D),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: IconTheme(
        data: const IconThemeData(color: LumoraColors.frostWhite),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: LumoraColors.frostWhite),
          child: child,
        ),
      ),
    ),
  );
}

class _TrimHandle extends StatefulWidget {
  const _TrimHandle({
    super.key,
    required this.label,
    required this.atEnd,
    required this.valueUs,
    required this.toUs,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
  });

  final String label;
  final bool atEnd;

  /// Source time of this edge.
  final int valueUs;
  final int Function(double px) toUs;
  final VoidCallback onStart;
  final ValueChanged<int> onChanged;
  final VoidCallback onEnd;

  @override
  State<_TrimHandle> createState() => _TrimHandleState();
}

class _TrimHandleState extends State<_TrimHandle> {
  int _from = 0;
  double _moved = 0;

  void _nudge(int us) {
    widget.onStart();
    widget.onChanged(widget.valueUs + us);
    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      slider: true,
      label: widget.label,
      value: formatTimecode(widget.valueUs),
      increasedValue: formatTimecode(widget.valueUs + 100000),
      decreasedValue: formatTimecode(math.max(0, widget.valueUs - 100000)),
      onIncrease: () => _nudge(100000),
      onDecrease: () => _nudge(-100000),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) {
          widget.onStart();
          _from = widget.valueUs;
          _moved = 0;
        },
        onHorizontalDragUpdate: (d) {
          _moved += d.delta.dx;
          widget.onChanged(_from + widget.toUs(_moved));
        },
        onHorizontalDragEnd: (_) => widget.onEnd(),
        onHorizontalDragCancel: widget.onEnd,
        child: Align(
          alignment: widget.atEnd
              ? Alignment.centerLeft
              : Alignment.centerRight,
          child: Container(
            width: 18,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(widget.atEnd ? 0 : LumoraRadius.small),
                right: Radius.circular(widget.atEnd ? LumoraRadius.small : 0),
              ),
            ),
            child: Icon(
              widget.atEnd ? Icons.chevron_right : Icons.chevron_left,
              size: 18,
              color: scheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
