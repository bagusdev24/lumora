import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'design_document.dart';
import 'design_geometry.dart';
import 'design_renderer.dart';

/// Viewport transforms are deliberately excluded from document history.
class DesignCanvas extends StatefulWidget {
  const DesignCanvas({
    super.key,
    required this.renderer,
    required this.selection,
    required this.pan,
    required this.snapping,
    required this.view,
    required this.onSelect,
    required this.onDraft,
    required this.onEnd,
  });
  final DesignRenderer renderer;
  final Set<String> selection;
  final bool pan, snapping;
  final TransformationController view;

  /// The tapped layer, or null for empty space; [more] adds to the selection.
  final void Function(String? id, {required bool more}) onSelect;
  final ValueChanged<DesignDocument> onDraft;
  final VoidCallback onEnd;
  @override
  State<DesignCanvas> createState() => _DesignCanvasState();
}

class _DesignCanvasState extends State<DesignCanvas> {
  DesignDocument? base;
  Offset origin = Offset.zero;
  int pointers = 0;
  // Only an untouched single finger may anchor the move at its touch point.
  bool fresh = false;
  Snap? guides;

  String? _hit(Offset local, Size size) {
    final page = widget.renderer.page;
    final point = Offset(
      local.dx * page.size.width / size.width,
      local.dy * page.size.height / size.height,
    );
    for (final l in page.layers.reversed) {
      if (l.visible && !l.locked && hitLayer(l, point, page.size)) return l.id;
    }
    return null;
  }

  void _update(ScaleUpdateDetails d, Size size) {
    final start = base;
    if (start == null) return;
    final page = start.size;
    final perPoint = page.width / size.width;
    var move = (d.localFocalPoint - origin) * perPoint;
    Snap? found;
    if (widget.snapping && d.pointerCount == 1) {
      bool chosen(DesignLayer l) =>
          widget.selection.contains(l.id) && !l.locked;
      final bounds = unionBounds(start.layers.where(chosen), page);
      if (bounds != null) {
        found = snap(
          bounds.shift(move),
          [
            for (final l in start.layers)
              if (l.visible && !chosen(l)) layerBounds(l, page),
          ],
          page,
          6 * perPoint / widget.view.value.getMaxScaleOnAxis(),
        );
        move += found.offset;
      }
    }
    guides = found;
    widget.onDraft(
      transformLayers(
        start,
        widget.selection,
        move: move,
        scale: d.scale,
        angle: d.rotation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.renderer.page;
    final design = page.size;
    return ColoredBox(
      color: LumoraEditorColors.canvas(Theme.of(context).brightness),
      child: InteractiveViewer(
        transformationController: widget.view,
        panEnabled: widget.pan,
        scaleEnabled: widget.pan,
        maxScale: 6,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: AspectRatio(
              aspectRatio: design.aspectRatio,
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = box.biggest;
                  final k = size.width / design.width;
                  return IgnorePointer(
                    ignoring: widget.pan,
                    child: Semantics(
                      label: AppLocalizations.of(context)!.designMove,
                      child: Listener(
                        onPointerDown: (event) {
                          fresh = ++pointers == 1;
                          if (fresh) origin = event.localPosition;
                        },
                        onPointerUp: (_) => pointers--,
                        onPointerCancel: (_) => pointers--,
                        child: GestureDetector(
                          dragStartBehavior: DragStartBehavior.down,
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) => widget.onSelect(
                            _hit(d.localPosition, size),
                            more: false,
                          ),
                          onLongPressStart: (d) => widget.onSelect(
                            _hit(d.localPosition, size),
                            more: true,
                          ),
                          onScaleStart: (d) {
                            base = page;
                            // Fingers added or lifted restart the gesture.
                            if (d.pointerCount > 1 || !fresh) {
                              origin = d.localFocalPoint;
                            }
                            fresh = false;
                          },
                          onScaleUpdate: (d) => _update(d, size),
                          onScaleEnd: (_) {
                            base = null;
                            setState(() => guides = null);
                            widget.onEnd();
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (page.transparent)
                                const CustomPaint(painter: _Checkerboard()),
                              CustomPaint(painter: widget.renderer),
                              if (!widget.pan)
                                for (final l in page.layers)
                                  if (widget.selection.contains(l.id))
                                    Positioned(
                                      left: (l.x - l.width / 2) * size.width,
                                      top: (l.y - l.height / 2) * size.height,
                                      width: math.max(1, l.width * size.width),
                                      height: math.max(
                                        1,
                                        l.height * size.height,
                                      ),
                                      child: Transform.rotate(
                                        angle: l.angle,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: l.locked
                                                  ? LumoraColors.iceBlue
                                                  : LumoraColors.skyBlue,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                              if (guides case final g?)
                                CustomPaint(painter: _Guides(g, k)),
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
        ),
      ),
    );
  }
}

class _Checkerboard extends CustomPainter {
  const _Checkerboard();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final dark = Paint()..color = const Color(0xffd9dee6);
    const cell = 10.0;
    for (var y = 0; y * cell < size.height; y++) {
      for (var x = y % 2; x * cell < size.width; x += 2) {
        canvas.drawRect(
          Rect.fromLTWH(
            x * cell,
            y * cell,
            cell,
            cell,
          ).intersect(Offset.zero & size),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Checkerboard old) => false;
}

class _Guides extends CustomPainter {
  const _Guides(this.guides, this.scale);
  final Snap guides;
  final double scale;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffe5006d)
      ..strokeWidth = 1;
    for (final x in guides.vertical) {
      canvas.drawLine(
        Offset(x * scale, 0),
        Offset(x * scale, size.height),
        paint,
      );
    }
    for (final y in guides.horizontal) {
      canvas.drawLine(
        Offset(0, y * scale),
        Offset(size.width, y * scale),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Guides old) => old.guides != guides || old.scale != scale;
}
