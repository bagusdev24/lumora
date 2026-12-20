/// Contextual tools of the video editor and their panels.
library;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_media.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../multimedia/timeline.dart';
import 'timeline_player.dart';
import 'video_canvas_math.dart';
import 'video_copy.dart';
import 'video_editor.dart';
import 'video_project.dart';

/// Tools that open a panel.
enum VideoTool { trim, frame, volume, canvas }

class VideoToolbar extends StatelessWidget {
  const VideoToolbar({
    super.key,
    required this.editor,
    required this.player,
    required this.tool,
    required this.onTool,
    required this.onAdd,
    this.wrap = false,
  });

  final VideoEditor editor;
  final TimelinePlayer player;
  final VideoTool? tool;
  final ValueChanged<VideoTool?> onTool;
  final VoidCallback? onAdd;

  /// Lines of buttons for side panels, instead of one scrolling row.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    return ListenableBuilder(
      // The playhead decides whether Split is possible.
      listenable: Listenable.merge([editor, player.position]),
      builder: (context, _) {
        Widget action(IconData icon, String label, VoidCallback? onTap) =>
            _ToolButton(icon: icon, label: label, onTap: onTap);
        Widget panel(VideoTool value, IconData icon, String label) =>
            _ToolButton(
              icon: icon,
              label: label,
              selected: tool == value,
              onTap: () => onTool(tool == value ? null : value),
            );
        final at = player.position.value;
        final index = editor.selectedIndex;
        final buttons = [
          action(
            Icons.content_cut,
            c.vidToolSplit,
            editor.canSplit(at) ? () => _split(at) : null,
          ),
          if (index >= 0) ...[
            panel(VideoTool.trim, Icons.compare_arrows, c.vidToolTrim),
            panel(VideoTool.frame, Icons.crop_rotate, c.vidToolFrame),
            panel(VideoTool.volume, Icons.volume_up_outlined, c.vidToolVolume),
            action(
              Icons.copy_outlined,
              c.vidToolDuplicate,
              editor.canDuplicate ? editor.duplicate : null,
            ),
            action(
              Icons.arrow_back,
              c.vidToolEarlier,
              index > 0 ? () => editor.moveBy(-1) : null,
            ),
            action(
              Icons.arrow_forward,
              c.vidToolLater,
              index < editor.clips.length - 1 ? () => editor.moveBy(1) : null,
            ),
            action(
              Icons.delete_outline,
              c.vidToolDelete,
              editor.canRemove ? editor.remove : null,
            ),
          ],
          panel(VideoTool.canvas, Icons.aspect_ratio, c.vidToolCanvas),
          action(Icons.add, c.vidToolAdd, onAdd),
        ];
        if (wrap) return Wrap(children: buttons);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: buttons,
          ),
        );
      },
    );
  }

  void _split(int at) {
    player.pause();
    editor.split(at);
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final color = onTap == null
        ? theme.disabledColor
        : selected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LumoraRadius.medium),
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primaryContainer : null,
            borderRadius: BorderRadius.circular(LumoraRadius.medium),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(LumoraSpacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: onTap == null || selected
                        ? color
                        : tokens.activeIcon,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VideoToolPanel extends StatelessWidget {
  const VideoToolPanel({
    super.key,
    required this.tool,
    required this.editor,
    required this.player,
    required this.onClose,
  });

  final VideoTool tool;
  final VideoEditor editor;
  final TimelinePlayer player;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final title = switch (tool) {
      VideoTool.trim => c.vidToolTrim,
      VideoTool.frame => c.vidToolFrame,
      VideoTool.volume => c.vidToolVolume,
      VideoTool.canvas => c.vidToolCanvas,
    };
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final clip = editor.selected;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                LumoraIconButton(
                  icon: Icons.close,
                  label: c.closeAction,
                  onPressed: onClose,
                ),
              ],
            ),
            if (tool == VideoTool.canvas)
              _CanvasPanel(editor)
            else if (clip == null)
              Text(c.vidSelectClip)
            else
              switch (tool) {
                VideoTool.trim => _TrimPanel(editor, player, clip),
                VideoTool.frame => _FramePanel(editor, clip),
                _ => _VolumePanel(editor, clip),
              },
          ],
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: LumoraSpacing.xs),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: LumoraThemeTokens.of(context).secondaryText),
    ),
  );
}

class _TrimPanel extends StatelessWidget {
  const _TrimPanel(this.editor, this.player, this.clip);
  final VideoEditor editor;
  final TimelinePlayer player;
  final TimelineClip clip;

  void _set({int? start, int? end}) {
    player.pause();
    editor
      ..trim(startUs: start, endUs: end)
      ..commit();
  }

  /// Source time under the playhead, when it is inside this clip.
  int? get _under {
    final start = editor.track.startOf(editor.selectedIndex);
    final offset = player.position.value - start;
    return offset <= 0 || offset >= clip.durationUs
        ? null
        : clip.sourceAt(offset);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    Widget row(String label, int value, ValueChanged<int> onChanged) => Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              Text(
                formatTimecode(value),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        LumoraIconButton(
          icon: Icons.remove,
          label: c.vidEarlierStep(label),
          onPressed: () => onChanged(value - 100000),
        ),
        LumoraIconButton(
          icon: Icons.add,
          label: c.vidLaterStep(label),
          onPressed: () => onChanged(value + 100000),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(c.vidTrimStart, clip.startUs, (v) => _set(start: v)),
        row(c.vidTrimEnd, clip.endUs, (v) => _set(end: v)),
        ValueListenableBuilder(
          valueListenable: player.position,
          builder: (_, _, _) {
            final at = _under;
            return Wrap(
              spacing: LumoraSpacing.xs,
              runSpacing: LumoraSpacing.xs,
              children: [
                LumoraButton(
                  label: c.vidStartHere,
                  outlined: true,
                  onPressed: at == null ? null : () => _set(start: at),
                ),
                LumoraButton(
                  label: c.vidEndHere,
                  outlined: true,
                  onPressed: at == null ? null : () => _set(end: at),
                ),
              ],
            );
          },
        ),
        _Note(
          '${c.vidTrimLength(formatTimecode(clip.durationUs))}. '
          '${c.vidTrimNote}',
        ),
      ],
    );
  }
}

class _FramePanel extends StatelessWidget {
  const _FramePanel(this.editor, this.clip);
  final VideoEditor editor;
  final TimelineClip clip;

  void _commit(ClipLook look) => editor
    ..setLook(look)
    ..commit();

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final look = clip.look, crop = look.crop;
    final info = editor.assetOf(clip.assetId)!.info;
    const min = ClipLook.minCrop;
    // A shape the recording already has is the whole frame, shown once.
    final shapes = [
      for (final a in VideoAspect.values)
        (a, cropForAspect(info, a.ratio, quarterTurns: look.quarterTurns)),
    ];
    // Edges of the clip as it was recorded, before it is turned.
    Widget edge(
      String label,
      double value,
      double low,
      double high,
      Rect Function(double v) apply,
    ) => _CommitSlider(
      label: label,
      value: value,
      min: low,
      max: high,
      onChanged: (v) => editor.setLook(look.copyWith(crop: apply(v))),
      onEnd: editor.commit,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(c.vidCropShape),
        Wrap(
          spacing: LumoraSpacing.xs,
          children: [
            for (final (a, rect) in shapes)
              if (a.ratio == null || !_near(rect, ClipLook.whole))
                LumoraCategoryChip(
                  label: a.ratio == null ? c.vidCropWhole : aspectLabel(a, c),
                  selected: _near(rect, crop),
                  onSelected: (_) => _commit(look.copyWith(crop: rect)),
                ),
          ],
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Wrap(
          spacing: LumoraSpacing.xs,
          runSpacing: LumoraSpacing.xs,
          children: [
            LumoraButton(
              label: c.vidRotate,
              icon: Icons.rotate_90_degrees_cw_outlined,
              outlined: true,
              onPressed: () => _commit(
                look.copyWith(quarterTurns: (look.quarterTurns + 1) % 4),
              ),
            ),
            LumoraButton(
              label: c.vidReset,
              outlined: true,
              onPressed: crop == ClipLook.whole && look.quarterTurns == 0
                  ? null
                  : () => _commit(
                      look.copyWith(crop: ClipLook.whole, quarterTurns: 0),
                    ),
            ),
          ],
        ),
        _Note(c.vidCropHint),
        edge(
          c.vidCropLeft,
          crop.left,
          0,
          crop.right - min,
          (v) => Rect.fromLTRB(v, crop.top, crop.right, crop.bottom),
        ),
        edge(
          c.vidCropRight,
          crop.right,
          crop.left + min,
          1,
          (v) => Rect.fromLTRB(crop.left, crop.top, v, crop.bottom),
        ),
        edge(
          c.vidCropTop,
          crop.top,
          0,
          crop.bottom - min,
          (v) => Rect.fromLTRB(crop.left, v, crop.right, crop.bottom),
        ),
        edge(
          c.vidCropBottom,
          crop.bottom,
          crop.top + min,
          1,
          (v) => Rect.fromLTRB(crop.left, crop.top, crop.right, v),
        ),
      ],
    );
  }

  static bool _near(Rect a, Rect b) =>
      (a.left - b.left).abs() < .002 &&
      (a.top - b.top).abs() < .002 &&
      (a.right - b.right).abs() < .002 &&
      (a.bottom - b.bottom).abs() < .002;
}

/// A slider over a changing range that ends a drag with one undo step.
class _CommitSlider extends StatelessWidget {
  const _CommitSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.onEnd,
    this.min = 0,
    this.max = 1,
  });
  final String label;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  final VoidCallback onEnd;

  String _percent(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    // Rounding can put both ends of a tiny range in the wrong order.
    final high = max > min + .001 ? max : min + .001;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(label)),
              Text(_percent(value)),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: LumoraSpacing.touchTarget,
          ),
          child: Slider(
            min: min,
            max: high,
            value: value.clamp(min, high),
            semanticFormatterCallback: (v) =>
                AppLocalizations.of(context)!.sliderValue(label, _percent(v)),
            onChanged: onChanged,
            onChangeEnd: (_) => onEnd(),
          ),
        ),
      ],
    );
  }
}

class _VolumePanel extends StatelessWidget {
  const _VolumePanel(this.editor, this.clip);
  final VideoEditor editor;
  final TimelineClip clip;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final look = clip.look;
    if (!editor.assetOf(clip.assetId)!.info.hasAudio) {
      return Text(c.vidNoAudioNote);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c.vidMute),
          value: look.muted,
          onChanged: (v) => editor
            ..setLook(look.copyWith(muted: v))
            ..commit(),
        ),
        _CommitSlider(
          label: c.vidVolumeLabel,
          value: look.volume / 100,
          onChanged: (v) => editor.setLook(
            look.copyWith(volume: (v * 100).round(), muted: false),
          ),
          onEnd: editor.commit,
        ),
        _Note(c.vidVolumeNote),
      ],
    );
  }
}

String aspectLabel(VideoAspect aspect, AppLocalizations c) => switch (aspect) {
  VideoAspect.original => c.vidAspectOriginal,
  VideoAspect.wide => '16:9',
  VideoAspect.tall => '9:16',
  VideoAspect.square => '1:1',
  VideoAspect.feed => '4:5',
};

class _CanvasPanel extends StatelessWidget {
  const _CanvasPanel(this.editor);
  final VideoEditor editor;

  void _set(VideoCanvas canvas) => editor
    ..setCanvas(canvas)
    ..commit();

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final canvas = editor.canvas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(c.vidAspect),
        Wrap(
          spacing: LumoraSpacing.xs,
          children: [
            for (final a in VideoAspect.values)
              LumoraCategoryChip(
                label: aspectLabel(a, c),
                selected: canvas.aspect == a,
                onSelected: (_) => _set(canvas.copyWith(aspect: a)),
              ),
          ],
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Wrap(
          spacing: LumoraSpacing.xs,
          children: [
            for (final (fill, label) in [(false, c.vidFit), (true, c.vidFill)])
              LumoraCategoryChip(
                label: label,
                selected: canvas.fill == fill,
                onSelected: (_) => _set(canvas.copyWith(fill: fill)),
              ),
          ],
        ),
        _Note(canvas.fill ? c.vidFillNote : c.vidFitNote),
        _Note(c.vidPreviewNote),
      ],
    );
  }
}
