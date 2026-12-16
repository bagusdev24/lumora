import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart';
import 'image_geometry.dart';

const _unit = Rect.fromLTRB(0, 0, 1, 1);

/// Largest rectangle of [content]'s aspect centered inside [box].
Rect fitRect(Size box, Size content) {
  if (content.isEmpty || box.isEmpty) return Offset.zero & Size.zero;
  final scale = math.min(
    box.width / content.width,
    box.height / content.height,
  );
  final size = content * scale;
  return Offset((box.width - size.width) / 2, (box.height - size.height) / 2) &
      size;
}

/// Smallest rectangle of [content]'s aspect centered over [box] that covers it.
Rect coverRect(Size box, Size content) {
  if (content.isEmpty || box.isEmpty) return Offset.zero & Size.zero;
  final scale = math.max(
    box.width / content.width,
    box.height / content.height,
  );
  final size = content * scale;
  return Offset((box.width - size.width) / 2, (box.height - size.height) / 2) &
      size;
}

/// The normalized frame region the canvas shows.
Rect visibleRegion(ImageGeometry geometry, {required bool fullFrame}) =>
    fullFrame ? _unit : geometry.crop;

/// Region size in [image] pixels after rotation and crop.
Size regionSize(Size image, ImageGeometry geometry, {required bool fullFrame}) {
  final frame = geometry.frameSize(image);
  final region = visibleRegion(geometry, fullFrame: fullFrame);
  return Size(region.width * frame.width, region.height * frame.height);
}

/// Paints the preview with the geometry's rotation, flip, and crop applied.
///
/// The transform matches [ImageGeometry]: rotate, then mirror, then crop.
class GeometryPainter extends CustomPainter {
  const GeometryPainter({
    required this.image,
    required this.geometry,
    required this.fullFrame,
    this.cover = false,
  });

  final ui.Image image;
  final ImageGeometry geometry;
  final bool fullFrame;

  /// Fills the box and clips the overflow instead of letterboxing.
  final bool cover;

  @override
  void paint(Canvas canvas, Size size) {
    final preview = Size(image.width.toDouble(), image.height.toDouble());
    final frame = geometry.frameSize(preview);
    final region = visibleRegion(geometry, fullFrame: fullFrame);
    final content = regionSize(preview, geometry, fullFrame: fullFrame);
    final dest = cover ? coverRect(size, content) : fitRect(size, content);
    if (dest.isEmpty) return;
    final k = dest.width / content.width;
    canvas
      ..save()
      ..clipRect(cover ? Offset.zero & size : dest)
      ..translate(
        dest.left - region.left * frame.width * k,
        dest.top - region.top * frame.height * k,
      )
      ..scale(k)
      ..translate(frame.width / 2, frame.height / 2);
    if (geometry.flipHorizontal) canvas.scale(-1, 1);
    canvas
      ..rotate(geometry.quarterTurns * math.pi / 2)
      ..drawImageRect(
        image,
        Offset.zero & preview,
        Rect.fromCenter(
          center: Offset.zero,
          width: preview.width,
          height: preview.height,
        ),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(GeometryPainter old) =>
      old.image != image ||
      old.geometry != geometry ||
      old.fullFrame != fullFrame ||
      old.cover != cover;
}

/// Neutral, gesture-driven media canvas.
///
/// Zoom and pan are viewport state only. In crop mode the full frame is shown
/// and viewport gestures are disabled so crop handles never compete with them.
class MediaCanvas extends StatefulWidget {
  const MediaCanvas({
    super.key,
    required this.image,
    required this.sourceSize,
    required this.geometry,
    required this.cropMode,
    required this.onCropCommitted,
    this.before,
    this.split,
    this.onSplitChanged,
    this.semanticLabel,
  });

  final ui.Image image;
  final Size sourceSize;
  final ImageGeometry geometry;
  final bool cropMode;
  final ValueChanged<Rect> onCropCommitted;

  /// Unprocessed image for the before and after split, aligned with [image].
  final ui.Image? before;

  /// Divider position as a fraction of the canvas width. Null hides the split.
  final double? split;
  final ValueChanged<double>? onSplitChanged;

  /// Overrides the canvas description, for example while showing the original.
  final String? semanticLabel;

  @override
  State<MediaCanvas> createState() => _MediaCanvasState();
}

class _MediaCanvasState extends State<MediaCanvas> {
  static const _inset = LumoraSpacing.xl;
  final _transform = TransformationController();
  Offset? _doubleTap;
  Size _viewport = Size.zero;

  @override
  void didUpdateWidget(MediaCanvas old) {
    super.didUpdateWidget(old);
    // Processed renders replace the image without moving the viewport.
    if (old.cropMode != widget.cropMode || old.geometry != widget.geometry) {
      _transform.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Size get _imageSize =>
      Size(widget.image.width.toDouble(), widget.image.height.toDouble());

  /// Viewport scale at which one source pixel covers one physical pixel.
  double _actualScale(double devicePixelRatio) {
    final box = Size(
      math.max(0, _viewport.width - _inset * 2),
      math.max(0, _viewport.height - _inset * 2),
    );
    final content = regionSize(
      _imageSize,
      widget.geometry,
      fullFrame: widget.cropMode,
    );
    final dest = fitRect(box, content);
    if (dest.isEmpty) return 1;
    final sourcePixels = regionSize(
      widget.sourceSize,
      widget.geometry,
      fullFrame: widget.cropMode,
    ).width;
    return sourcePixels / (dest.width * devicePixelRatio);
  }

  double _maxScale(double dpr) => math.max(4, _actualScale(dpr) * 2);

  /// Small photos can show actual size below the fitted scale.
  double _minScale(double dpr) => math.min(1, _actualScale(dpr));

  void _zoomTo(double scale, Offset focal) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final s = scale.clamp(_minScale(dpr), _maxScale(dpr));
    _transform.value = Matrix4.diagonal3Values(s, s, s)
      ..setTranslationRaw(focal.dx * (1 - s), focal.dy * (1 - s), 0);
  }

  void _fit() => _transform.value = Matrix4.identity();

  void _actualSize() => _zoomTo(
    _actualScale(MediaQuery.devicePixelRatioOf(context)),
    _viewport.center(Offset.zero),
  );

  void _toggleZoom() {
    final current = _transform.value.getMaxScaleOnAxis();
    if (current > 1.01) {
      _fit();
    } else {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      _zoomTo(
        math.max(2, _actualScale(dpr)),
        _doubleTap ?? _viewport.center(Offset.zero),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final brightness = Theme.of(context).brightness;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: LumoraEditorColors.canvas(brightness),
      child: LayoutBuilder(
        builder: (context, constraints) {
          _viewport = constraints.biggest;
          final painter = Padding(
            padding: const EdgeInsets.all(_inset),
            child: CustomPaint(
              size: Size.infinite,
              painter: GeometryPainter(
                image: widget.image,
                geometry: widget.geometry,
                fullFrame: widget.cropMode,
              ),
            ),
          );
          if (widget.cropMode) {
            return Padding(
              padding: const EdgeInsets.all(_inset),
              child: LayoutBuilder(
                builder: (context, inner) {
                  final dest = fitRect(
                    inner.biggest,
                    widget.geometry.frameSize(_imageSize),
                  );
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: GeometryPainter(
                            image: widget.image,
                            geometry: widget.geometry,
                            fullFrame: true,
                          ),
                        ),
                      ),
                      Positioned.fromRect(
                        rect: dest,
                        child: CropOverlay(
                          crop: widget.geometry.crop,
                          frame: widget.geometry.frameSize(widget.sourceSize),
                          ratio: widget.geometry.aspectRatio(widget.sourceSize),
                          onCommit: widget.onCropCommitted,
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          }
          final before = widget.before;
          final split = widget.split;
          return Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  image: true,
                  label: widget.semanticLabel ?? copy.canvasLabel,
                  child: GestureDetector(
                    onDoubleTapDown: (details) =>
                        _doubleTap = details.localPosition,
                    onDoubleTap: _toggleZoom,
                    child: InteractiveViewer(
                      transformationController: _transform,
                      minScale: _minScale(dpr),
                      maxScale: _maxScale(dpr),
                      child: SizedBox.expand(child: painter),
                    ),
                  ),
                ),
              ),
              if (before != null && split != null) ...[
                // The before layer shares the transform, so both stay aligned
                // while zooming and panning.
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRect(
                      clipper: _SplitClipper(split),
                      child: ExcludeSemantics(
                        child: InteractiveViewer(
                          transformationController: _transform,
                          minScale: _minScale(dpr),
                          maxScale: _maxScale(dpr),
                          panEnabled: false,
                          scaleEnabled: false,
                          child: SizedBox.expand(
                            child: Padding(
                              padding: const EdgeInsets.all(_inset),
                              child: CustomPaint(
                                size: Size.infinite,
                                painter: GeometryPainter(
                                  image: before,
                                  geometry: widget.geometry,
                                  fullFrame: false,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _SplitDivider(
                  split: split,
                  width: constraints.maxWidth,
                  onChanged: widget.onSplitChanged,
                ),
              ],
              PositionedDirectional(
                end: LumoraSpacing.sm,
                bottom: LumoraSpacing.sm,
                child: _ZoomControls(
                  transform: _transform,
                  actualScale: () => _actualScale(dpr),
                  onFit: _fit,
                  onActual: _actualSize,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.transform,
    required this.actualScale,
    required this.onFit,
    required this.onActual,
  });

  final TransformationController transform;
  final double Function() actualScale;
  final VoidCallback onFit;
  final VoidCallback onActual;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    const foreground = LumoraColors.frostWhite;
    return Material(
      color: LumoraEditorColors.cropScrim,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: ValueListenableBuilder<Matrix4>(
        valueListenable: transform,
        builder: (context, matrix, _) {
          final percent = matrix.getMaxScaleOnAxis() / actualScale() * 100;
          final label = '${formatCount(percent, locale)}%';
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: LumoraSpacing.md,
                  end: LumoraSpacing.xxs,
                ),
                child: Text(
                  label,
                  semanticsLabel: copy.zoomLevel(label),
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: foreground),
                ),
              ),
              IconButton(
                tooltip: copy.zoomFit,
                color: foreground,
                onPressed: onFit,
                icon: const Icon(Icons.fit_screen_outlined),
              ),
              IconButton(
                tooltip: copy.zoomActual,
                color: foreground,
                onPressed: onActual,
                icon: const Text(
                  '1:1',
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplitClipper extends CustomClipper<Rect> {
  const _SplitClipper(this.split);
  final double split;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * split, size.height);

  @override
  bool shouldReclip(_SplitClipper old) => old.split != split;
}

/// Draggable before and after divider, adjustable as a slider by assistive
/// technology.
class _SplitDivider extends StatelessWidget {
  const _SplitDivider({
    required this.split,
    required this.width,
    required this.onChanged,
  });

  final double split;
  final double width;
  final ValueChanged<double>? onChanged;

  void _set(double value) => onChanged?.call(value.clamp(0.05, 0.95));

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final x = width * split;
    String percent(double v) => '${formatCount(v * 100, locale)}%';
    const label = TextStyle(
      color: LumoraColors.frostWhite,
      fontWeight: FontWeight.w600,
    );
    return Positioned(
      left: x - LumoraSpacing.touchTarget / 2,
      top: 0,
      bottom: 0,
      width: LumoraSpacing.touchTarget,
      child: Semantics(
        slider: true,
        label: copy.splitPosition,
        value: percent(split),
        increasedValue: percent((split + 0.1).clamp(0.05, 0.95)),
        decreasedValue: percent((split - 0.1).clamp(0.05, 0.95)),
        onIncrease: () => _set(split + 0.1),
        onDecrease: () => _set(split - 0.1),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => _set(split + d.delta.dx / width),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(width: 2, color: LumoraEditorColors.cropLine),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: LumoraEditorColors.cropScrim,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.compare_arrows,
                  size: 20,
                  color: LumoraColors.frostWhite,
                ),
              ),
              Positioned(
                top: LumoraSpacing.sm,
                right: LumoraSpacing.touchTarget / 2 + LumoraSpacing.xs,
                child: _Tag(text: copy.beforeLabel, style: label),
              ),
              Positioned(
                top: LumoraSpacing.sm,
                left: LumoraSpacing.touchTarget / 2 + LumoraSpacing.xs,
                child: _Tag(text: copy.afterLabel, style: label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: LumoraEditorColors.cropScrim,
        borderRadius: BorderRadius.circular(LumoraRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LumoraSpacing.xs,
          vertical: LumoraSpacing.xxs,
        ),
        child: Text(text, style: style, maxLines: 1, softWrap: false),
      ),
    ),
  );
}

enum _DragMode { move, resize }

/// Crop frame drawn over the full transformed frame.
///
/// Drags update a local draft; the crop is committed once, when the drag ends.
class CropOverlay extends StatefulWidget {
  const CropOverlay({
    super.key,
    required this.crop,
    required this.frame,
    required this.ratio,
    required this.onCommit,
  });

  final Rect crop;

  /// Transformed frame size in source pixels.
  final Size frame;
  final double? ratio;
  final ValueChanged<Rect> onCommit;

  @override
  State<CropOverlay> createState() => _CropOverlayState();
}

class _CropOverlayState extends State<CropOverlay> {
  static const _handleReach = 28.0;
  Rect? _draft;
  _DragMode? _mode;
  CropHandle? _handle;
  Offset _start = Offset.zero;
  Rect _startRect = Rect.zero;

  Rect get _rect => _draft ?? widget.crop;

  Offset _normalize(Offset local, Size size) =>
      Offset(local.dx / size.width, local.dy / size.height);

  void _onStart(DragStartDetails details, Size size) {
    final rect = _rect;
    final p = details.localPosition;
    final corners = {
      CropHandle.topLeft: Offset(
        rect.left * size.width,
        rect.top * size.height,
      ),
      CropHandle.topRight: Offset(
        rect.right * size.width,
        rect.top * size.height,
      ),
      CropHandle.bottomLeft: Offset(
        rect.left * size.width,
        rect.bottom * size.height,
      ),
      CropHandle.bottomRight: Offset(
        rect.right * size.width,
        rect.bottom * size.height,
      ),
    };
    CropHandle? nearest;
    var distance = _handleReach;
    for (final MapEntry(:key, :value) in corners.entries) {
      final d = (value - p).distance;
      if (d <= distance) {
        nearest = key;
        distance = d;
      }
    }
    final normalized = _normalize(p, size);
    setState(() {
      _start = normalized;
      _startRect = rect;
      _handle = nearest;
      _mode = nearest != null
          ? _DragMode.resize
          : rect.contains(normalized)
          ? _DragMode.move
          : null;
    });
  }

  void _onUpdate(DragUpdateDetails details, Size size) {
    final mode = _mode;
    if (mode == null) return;
    final point = _normalize(details.localPosition, size);
    setState(() {
      _draft = switch (mode) {
        _DragMode.move => moveCrop(_startRect, point - _start),
        _DragMode.resize => resizeCrop(
          _startRect,
          _handle!,
          point,
          frame: widget.frame,
          ratio: widget.ratio,
        ),
      };
    });
  }

  void _onEnd() {
    final draft = _draft;
    setState(() {
      _draft = null;
      _mode = null;
      _handle = null;
    });
    if (draft != null) widget.onCommit(draft);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rect = _rect;
    final output = Size(
      rect.width * widget.frame.width,
      rect.height * widget.frame.height,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Semantics(
          label: copy.cropFrameLabel,
          hint: copy.cropFrameHint,
          value: copy.cropOutput(
            formatCount(output.width, locale),
            formatCount(output.height, locale),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (details) => _onStart(details, size),
            onPanUpdate: (details) => _onUpdate(details, size),
            onPanEnd: (_) => _onEnd(),
            onPanCancel: _onEnd,
            child: CustomPaint(
              size: size,
              painter: _CropPainter(rect: rect, guides: _mode != null),
            ),
          ),
        );
      },
    );
  }
}

class _CropPainter extends CustomPainter {
  const _CropPainter({required this.rect, required this.guides});

  final Rect rect;
  final bool guides;

  @override
  void paint(Canvas canvas, Size size) {
    final crop = Rect.fromLTRB(
      rect.left * size.width,
      rect.top * size.height,
      rect.right * size.width,
      rect.bottom * size.height,
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(crop),
      Paint()..color = LumoraEditorColors.cropScrim,
    );

    if (guides) {
      final guide = Paint()
        ..color = LumoraEditorColors.cropGuide
        ..strokeWidth = 1;
      for (var i = 1; i < 3; i++) {
        final x = crop.left + crop.width * i / 3;
        final y = crop.top + crop.height * i / 3;
        canvas
          ..drawLine(Offset(x, crop.top), Offset(x, crop.bottom), guide)
          ..drawLine(Offset(crop.left, y), Offset(crop.right, y), guide);
      }
    }

    canvas.drawRect(
      crop,
      Paint()
        ..color = LumoraEditorColors.cropShadow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawRect(
      crop,
      Paint()
        ..color = LumoraEditorColors.cropLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Corner brackets mark the draggable handles.
    final arm = math.min(20.0, math.min(crop.width, crop.height) / 3);
    final bracket = Paint()
      ..color = LumoraEditorColors.cropLine
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    for (final (corner, dx, dy) in [
      (crop.topLeft, 1.0, 1.0),
      (crop.topRight, -1.0, 1.0),
      (crop.bottomLeft, 1.0, -1.0),
      (crop.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx + arm * dx, corner.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx, corner.dy + arm * dy),
        bracket,
      );
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.rect != rect || old.guides != guides;
}
