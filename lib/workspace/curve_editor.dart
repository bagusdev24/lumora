import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../processing/tone_curve.dart';
import 'adjustment_controls.dart';
import 'edit_state.dart';
import 'editor_session.dart';

String _channelName(CurveChannel channel, AppLocalizations copy) =>
    switch (channel) {
      CurveChannel.master => copy.curveAll,
      CurveChannel.red => copy.bandRed,
      CurveChannel.green => copy.bandGreen,
      CurveChannel.blue => copy.bandBlue,
    };

/// Editable tone curve for the manual layer. Every gesture has a non-gesture
/// equivalent: point selection buttons and input/output sliders.
class CurveEditor extends StatefulWidget {
  const CurveEditor({super.key, required this.session, required this.enabled});

  final EditorSession session;
  final bool enabled;

  @override
  State<CurveEditor> createState() => _CurveEditorState();
}

class _CurveEditorState extends State<CurveEditor> {
  CurveChannel _channel = CurveChannel.master;
  int _selected = 0;
  int? _dragging;

  EditorSession get _session => widget.session;
  ToneCurve get _curve => _session.state.manual.curves.channel(_channel);

  void _set(ToneCurve curve, {bool commit = true}) {
    final manual = _session.state.manual;
    _session.setManual(
      manual.withCurves(manual.curves.withChannel(_channel, curve)),
      AdjustOperation.curve,
      commit: commit,
    );
  }

  int get _index => _selected.clamp(0, _curve.points.length - 1);

  CurvePoint _toCurve(Offset local, Size size) => CurvePoint(
    (local.dx / size.width).clamp(0.0, 1.0),
    (1 - local.dy / size.height).clamp(0.0, 1.0),
  );

  int? _hit(Offset local, Size size) {
    final points = _curve.points;
    int? best;
    var distance = 28.0;
    for (var i = 0; i < points.length; i++) {
      final p = Offset(
        points[i].x * size.width,
        (1 - points[i].y) * size.height,
      );
      final d = (p - local).distance;
      if (d < distance) {
        distance = d;
        best = i;
      }
    }
    return best;
  }

  void _tap(Offset local, Size size) {
    if (_hit(local, size) case final hit?) {
      setState(() => _selected = hit);
      return;
    }
    final point = _toCurve(local, size);
    final next = _curve.insert(point);
    if (next == _curve) return;
    setState(
      () => _selected = next.points.indexOf(
        next.points.firstWhere((p) => p.x == point.x),
      ),
    );
    _set(next);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final curve = _curve;
    final index = _index;
    final point = curve.points[index];
    final interior = index > 0 && index < curve.points.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: copy.curveChannel,
          child: Wrap(
            spacing: LumoraSpacing.xs,
            children: [
              for (final channel in CurveChannel.values)
                ChoiceChip(
                  selected: channel == _channel,
                  showCheckmark: true,
                  checkmarkColor: tokens.onAction,
                  selectedColor: tokens.action,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  label: Text(_channelName(channel, copy)),
                  labelStyle: TextStyle(
                    color: channel == _channel
                        ? tokens.onAction
                        : theme.colorScheme.onSurface,
                  ),
                  onSelected: (_) => setState(() {
                    _channel = channel;
                    _selected = 0;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  return Semantics(
                    label: copy.curveEditorLabel,
                    child: GestureDetector(
                      onTapUp: widget.enabled
                          ? (d) => _tap(d.localPosition, size)
                          : null,
                      onPanStart: widget.enabled
                          ? (d) {
                              final hit = _hit(d.localPosition, size);
                              if (hit != null) {
                                setState(() {
                                  _dragging = hit;
                                  _selected = hit;
                                });
                              }
                            }
                          : null,
                      onPanUpdate: widget.enabled
                          ? (d) {
                              final i = _dragging;
                              if (i == null) return;
                              _set(
                                _curve.move(i, _toCurve(d.localPosition, size)),
                                commit: false,
                              );
                            }
                          : null,
                      onPanEnd: (_) {
                        if (_dragging == null) return;
                        _dragging = null;
                        _session.commitDraft(AdjustOperation.curve);
                      },
                      onPanCancel: () {
                        if (_dragging == null) return;
                        _dragging = null;
                        _session.commitDraft(AdjustOperation.curve);
                      },
                      child: CustomPaint(
                        size: size,
                        painter: _CurvePainter(
                          curve: curve,
                          selected: index,
                          line: switch (_channel) {
                            CurveChannel.master => theme.colorScheme.onSurface,
                            CurveChannel.red => const Color(0xFFE5484D),
                            CurveChannel.green => const Color(0xFF30A46C),
                            CurveChannel.blue => const Color(0xFF3E8EF7),
                          },
                          grid: theme.colorScheme.onSurface.withValues(
                            alpha: 0.14,
                          ),
                          background: LumoraEditorColors.canvas(
                            theme.brightness,
                          ),
                          accent: tokens.action,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Row(
          children: [
            IconButton(
              tooltip: copy.previousPoint,
              onPressed: index > 0
                  ? () => setState(() => _selected = index - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                copy.curvePoint(index + 1, curve.points.length),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge,
              ),
            ),
            IconButton(
              tooltip: copy.nextPoint,
              onPressed: index < curve.points.length - 1
                  ? () => setState(() => _selected = index + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: copy.addPoint,
              onPressed:
                  widget.enabled && curve.points.length < ToneCurve.maxPoints
                  ? () {
                      // Add midway to the next point, or the previous one.
                      final i = index < curve.points.length - 1
                          ? index
                          : index - 1;
                      final a = curve.points[i];
                      final b = curve.points[i + 1];
                      final mid = CurvePoint(
                        (a.x + b.x) / 2,
                        curve.evaluate((a.x + b.x) / 2),
                      );
                      final next = curve.insert(mid);
                      if (next == curve) return;
                      setState(() => _selected = i + 1);
                      _set(next);
                    }
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
            IconButton(
              tooltip: copy.removePoint,
              onPressed: widget.enabled && interior
                  ? () {
                      setState(() => _selected = index - 1);
                      _set(curve.remove(index));
                    }
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ],
        ),
        if (interior)
          AdjustmentSlider(
            label: copy.curveInput,
            value: point.x * 100,
            spec: const SliderSpec(min: 0, max: 100, signed: false),
            enabled: widget.enabled,
            onChanged: (v) => _set(
              curve.move(index, CurvePoint(v / 100, point.y)),
              commit: false,
            ),
            onChangeEnd: (v) =>
                _set(curve.move(index, CurvePoint(v / 100, point.y))),
          ),
        AdjustmentSlider(
          label: copy.curveOutput,
          value: point.y * 100,
          spec: SliderSpec(
            min: 0,
            max: 100,
            neutral: point.x * 100,
            signed: false,
          ),
          enabled: widget.enabled,
          onChanged: (v) => _set(
            curve.move(index, CurvePoint(point.x, v / 100)),
            commit: false,
          ),
          onChangeEnd: (v) =>
              _set(curve.move(index, CurvePoint(point.x, v / 100))),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface,
              minimumSize: const Size(0, LumoraSpacing.touchTarget),
            ),
            onPressed: widget.enabled && !curve.isIdentity
                ? () {
                    setState(() => _selected = 0);
                    _set(ToneCurve.identity);
                  }
                : null,
            icon: const Icon(Icons.restart_alt, size: 20),
            label: Text(
              copy.resetNamed(
                '${copy.groupCurve} ${_channelName(_channel, copy)}'
                    .toLowerCase(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.curve,
    required this.selected,
    required this.line,
    required this.grid,
    required this.background,
    required this.accent,
  });

  final ToneCurve curve;
  final int selected;
  final Color line;
  final Color grid;
  final Color background;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(LumoraRadius.small)),
      Paint()..color = background,
    );
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final t = i / 4;
      canvas
        ..drawLine(
          Offset(size.width * t, 0),
          Offset(size.width * t, size.height),
          gridPaint,
        )
        ..drawLine(
          Offset(0, size.height * t),
          Offset(size.width, size.height * t),
          gridPaint,
        );
    }
    canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), gridPaint);
    final path = Path();
    const samples = 128;
    for (var i = 0; i <= samples; i++) {
      final x = i / samples;
      final p = Offset(x * size.width, (1 - curve.evaluate(x)) * size.height);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < curve.points.length; i++) {
      final p = curve.points[i];
      final c = Offset(p.x * size.width, (1 - p.y) * size.height);
      final isSelected = i == selected;
      canvas.drawCircle(c, isSelected ? 8 : 6, Paint()..color = background);
      canvas.drawCircle(
        c,
        isSelected ? 8 : 6,
        Paint()
          ..color = isSelected ? accent : line
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 3 : 2,
      );
      if (isSelected) {
        canvas.drawCircle(c, 3, Paint()..color = accent);
      }
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.curve != curve ||
      old.selected != selected ||
      old.line != line ||
      old.background != background;
}
