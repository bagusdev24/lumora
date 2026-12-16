/// Connects an editor session to the background processing engine.
///
/// The controller requests renders when the edit state changes, keeps the
/// newest result on screen, and never lets an older generation replace a
/// newer one. It owns the engine and releases every image on dispose.
library;

import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../processing/adjustments.dart';
import '../processing/image_analysis.dart';
import '../processing/pixel_renderer.dart';
import '../processing/processing_engine.dart';
import 'edit_state.dart';
import 'image_geometry.dart';

typedef EngineFactory = Future<ProcessingEngine> Function(ui.Image preview);

class PreviewController extends ChangeNotifier {
  PreviewController({
    required this.preview,
    required this.sourceSize,
    EngineFactory? engineFactory,
  }) : _factory = engineFactory ?? ProcessingEngine.start;

  /// Decoded import preview, owned by the imported media.
  final ui.Image preview;

  /// Full-resolution oriented source size.
  final Size sourceSize;
  final EngineFactory _factory;

  ProcessingEngine? _engine;
  RenderedPreview? _shown;
  Histogram? _histogram;
  bool _failed = false;
  bool _disposed = false;
  (RenderRecipe, EffectFrame, NormalizedRegion, RenderQuality)? _requested;
  int _pending = 0;

  ProcessingEngine? get engine => _engine;
  bool get ready => _engine != null;

  /// True when the engine could not start. The editor then shows the
  /// unprocessed photo and keeps adjustments disabled.
  bool get failed => _failed;

  /// Latest settled histogram of the edited preview inside the crop.
  Histogram? get histogram => _histogram;

  /// True while a requested render has not arrived.
  bool get pending => _pending > 0;

  /// Unprocessed working image at the processed resolution, for comparison.
  ui.Image? get workingSource => _engine?.workingSource;

  /// Newest processed image, which may lag the edit by one render.
  ui.Image? get processed => _shown?.image;
  RenderRecipe? get processedRecipe => _shown?.recipe;

  Future<void> start() async {
    try {
      final engine = await _factory(preview);
      if (_disposed) {
        await engine.dispose();
        return;
      }
      _engine = engine;
    } on Object catch (error) {
      debugPrint('Lumora: preview engine failed to start: $error');
      _failed = true;
    }
    if (_disposed) return;
    notifyListeners();
    final requested = _requested;
    if (requested != null) {
      _requested = null;
      _send(requested);
    }
  }

  /// Normalized crop region in the oriented source.
  NormalizedRegion regionFor(ImageGeometry geometry) {
    final r = geometry.sourceRegion(sourceSize);
    return NormalizedRegion(
      r.left / sourceSize.width,
      r.top / sourceSize.height,
      r.right / sourceSize.width,
      r.bottom / sourceSize.height,
    );
  }

  EffectFrame frameFor(ImageGeometry geometry) {
    final r = regionFor(geometry);
    return EffectFrame(
      r.left,
      r.top,
      r.right,
      r.bottom,
      sourceSize.width,
      sourceSize.height,
    );
  }

  /// Requests a render of [state]. Drags use the fast interactive lane.
  void update(EditState state, {required bool interactive}) {
    final request = (
      state.recipe,
      frameFor(state.geometry),
      regionFor(state.geometry),
      interactive ? RenderQuality.interactive : RenderQuality.settled,
    );
    if (request == _requested) return;
    if (_engine == null) {
      _requested = request;
      return;
    }
    _send(request);
  }

  void _send(
    (RenderRecipe, EffectFrame, NormalizedRegion, RenderQuality) request,
  ) {
    _requested = request;
    final engine = _engine;
    if (engine == null || _disposed) return;
    final (recipe, frame, region, quality) = request;
    _pending++;
    engine
        .render(recipe, quality: quality, frame: frame, histogramRegion: region)
        .then(_accept)
        .whenComplete(() {
          _pending--;
          if (!_disposed) notifyListeners();
        });
  }

  void _accept(RenderedPreview? result) {
    if (result == null) return;
    final shown = _shown;
    if (_disposed || (shown != null && result.generation <= shown.generation)) {
      result.dispose();
      return;
    }
    _shown = result;
    if (result.histogram != null) _histogram = result.histogram;
    // The painter may still reference the old image until the next frame.
    if (shown != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => shown.dispose());
      SchedulerBinding.instance.scheduleFrame();
    }
  }

  Future<ImageAnalysis?> analyze(ImageGeometry geometry) async =>
      _engine?.analyze(regionFor(geometry));

  @override
  void dispose() {
    _disposed = true;
    _shown?.dispose();
    _shown = null;
    _engine?.dispose();
    super.dispose();
  }
}
