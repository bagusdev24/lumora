import 'package:material_ui/material_ui.dart';

import '../export/export_format.dart';
import '../export/export_job.dart';
import '../export/export_platform.dart';
import '../l10n/generated/app_localizations.dart';
import 'design_document.dart';
import 'design_export.dart';
import 'design_renderer.dart';

/// Chooses format and size, then runs [export] with progress and cancellation.
Future<ExportResult?> showDesignExport(
  BuildContext context,
  DesignRenderer renderer,
  Size photo,
  Future<ExportResult> Function(
    DesignExportSpec spec,
    ExportCancel cancel,
    ValueChanged<double> progress,
  )
  export,
) => showModalBottomSheet<ExportResult>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  isDismissible: false,
  enableDrag: false,
  builder: (_) =>
      _ExportSheet(renderer: renderer, photo: photo, export: export),
);

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({
    required this.renderer,
    required this.photo,
    required this.export,
  });
  final DesignRenderer renderer;

  /// Pixel size of the project's own photo.
  final Size photo;
  final Future<ExportResult> Function(
    DesignExportSpec,
    ExportCancel,
    ValueChanged<double>,
  )
  export;
  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  ExportFormat format = ExportFormat.png;
  double quality = 92;
  int? longEdge;
  ExportCancel? running;
  double progress = 0;
  String? error;

  DesignExportSpec get spec => DesignExportSpec(
    format: format,
    quality: quality.round(),
    longEdge: longEdge,
  );

  Future<void> _run() async {
    final c = AppLocalizations.of(context)!;
    final cancel = ExportCancel();
    setState(() {
      running = cancel;
      progress = 0;
      error = null;
    });
    try {
      final result = await widget.export(spec, cancel, (value) {
        if (mounted) setState(() => progress = value);
      });
      if (mounted) Navigator.pop(context, result);
    } on Object catch (e) {
      debugPrint('Lumora design export: ${e.runtimeType}');
      if (!mounted) return;
      setState(() {
        running = null;
        error = switch (e) {
          ExportPlatformException(code: 'cancelled') => c.exportCancelled,
          ExportPlatformException(code: 'insufficientMemory') =>
            c.exportMemoryTitle,
          _ => c.designFailure,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final page = widget.renderer.page;
    final (width, height) = spec.dimensions(page);
    final busy = running != null;
    final soft = upscaledImages(page, width, height, photo: widget.photo);
    final edges = <int?>[
      null,
      for (final edge in const [2048, 1440, 1080, 720])
        if (edge != page.size.longestSide.round()) edge,
    ];
    return PopScope(
      canPop: !busy,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(c.exportAction, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180, maxWidth: 280),
              child: AspectRatio(
                aspectRatio: page.size.aspectRatio,
                child: CustomPaint(painter: widget.renderer),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final option in [ExportFormat.png, ExportFormat.jpeg])
                ChoiceChip(
                  label: Text(option.label),
                  selected: format == option,
                  onSelected: busy
                      ? null
                      : (_) => setState(() => format = option),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final edge in edges)
                ChoiceChip(
                  label: Text(edge == null ? c.designCanvasSize : '$edge px'),
                  selected: longEdge == edge,
                  onSelected: busy
                      ? null
                      : (_) => setState(() => longEdge = edge),
                ),
            ],
          ),
          if (format == ExportFormat.jpeg) ...[
            Text('${c.designQuality} ${quality.round()}'),
            Slider(
              value: quality,
              min: 40,
              max: 100,
              divisions: 60,
              label: '${quality.round()}',
              onChanged: busy ? null : (v) => setState(() => quality = v),
            ),
            if (page.transparent) Text(c.designJpegMatte),
          ],
          const SizedBox(height: 8),
          Text(
            c.designOutput(
              width,
              height,
              (designExportBytes(page, spec) / (1024 * 1024)).ceil(),
            ),
          ),
          if (soft > 0)
            Semantics(
              liveRegion: true,
              child: Text(
                c.designUpscaled(soft),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          if (busy) ...[
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => running?.requested = true,
              child: Text(c.cancelAction),
            ),
          ] else ...[
            FilledButton(
              onPressed: width * height > maxCanvasPixels ? null : _run,
              child: Text(c.designExportImage),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(c.cancelAction),
            ),
          ],
        ],
      ),
    );
  }
}
