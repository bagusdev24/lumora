import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'design_document.dart';
import 'design_renderer.dart';

/// Viewport transforms are deliberately excluded from document history.
class DesignCanvas extends StatefulWidget {
  const DesignCanvas({
    super.key,
    required this.renderer,
    required this.selected,
    required this.pan,
    required this.view,
    required this.onSelect,
    required this.onDraft,
    required this.onEnd,
  });
  final DesignRenderer renderer;
  final int selected;
  final bool pan;
  final TransformationController view;
  final ValueChanged<int> onSelect;
  final ValueChanged<DesignLayer> onDraft;
  final VoidCallback onEnd;
  @override
  State<DesignCanvas> createState() => _DesignCanvasState();
}

class _DesignCanvasState extends State<DesignCanvas> {
  DesignLayer? start;
  Offset origin = Offset.zero;
  @override
  Widget build(BuildContext context) {
    final page = widget.renderer.page;
    final selected = page.layers.elementAtOrNull(widget.selected);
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
              aspectRatio: page.format.size.aspectRatio,
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = box.biggest;
                  return IgnorePointer(
                    ignoring: widget.pan,
                    child: Semantics(
                      label: AppLocalizations.of(context)!.designMove,
                      child: Listener(
                        onPointerDown: (event) {
                          if (start == null) origin = event.localPosition;
                        },
                        child: GestureDetector(
                          dragStartBehavior: DragStartBehavior.down,
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) {
                            for (var i = page.layers.length - 1; i >= 0; i--) {
                              final l = page.layers[i];
                              final delta =
                                  d.localPosition -
                                  Offset(l.x * size.width, l.y * size.height);
                              final c = math.cos(l.angle),
                                  s = math.sin(l.angle);
                              if ((c * delta.dx + s * delta.dy).abs() <=
                                      l.width * size.width / 2 &&
                                  (c * delta.dy - s * delta.dx).abs() <=
                                      l.height * size.height / 2) {
                                widget.onSelect(i);
                                break;
                              }
                            }
                          },
                          onScaleStart: (d) {
                            start = selected;
                            if (d.pointerCount > 1) origin = d.localFocalPoint;
                          },
                          onScaleUpdate: (d) {
                            final l = start;
                            if (l == null) return;
                            final delta = d.localFocalPoint - origin;
                            widget.onDraft(
                              l.copyWith(
                                x: (l.x + delta.dx / size.width).clamp(
                                  0.0,
                                  1.0,
                                ),
                                y: (l.y + delta.dy / size.height).clamp(
                                  0.0,
                                  1.0,
                                ),
                                width: (l.width * d.scale).clamp(.02, 3.0),
                                height: (l.height * d.scale).clamp(.02, 3.0),
                                angle: (l.angle + d.rotation).clamp(
                                  -math.pi,
                                  math.pi,
                                ),
                              ),
                            );
                          },
                          onScaleEnd: (_) {
                            start = null;
                            widget.onEnd();
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(painter: widget.renderer),
                              if (selected != null && !widget.pan)
                                Positioned(
                                  left:
                                      (selected.x - selected.width / 2) *
                                      size.width,
                                  top:
                                      (selected.y - selected.height / 2) *
                                      size.height,
                                  width: selected.width * size.width,
                                  height: selected.height * size.height,
                                  child: Transform.rotate(
                                    angle: selected.angle,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: LumoraColors.skyBlue,
                                          width: 2,
                                        ),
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
        ),
      ),
    );
  }
}
