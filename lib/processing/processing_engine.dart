/// Background preview processing for one editor session.
///
/// A long-lived worker isolate receives the session's working pixels once and
/// renders recipes on request. The UI isolate never runs pixel loops.
///
/// Scheduling: one job runs at a time. Preview requests are coalesced per
/// quality lane, so only the newest queued request of a lane survives;
/// superseded requests resolve to null. Every preview result carries a
/// monotonically increasing generation so callers never replace a newer
/// result with an older one. Thumbnails run after previews, are cached in a
/// bounded LRU, and can be cancelled while queued. Disposal kills the worker
/// and releases cached images.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'adjustments.dart';
import 'image_analysis.dart';
import 'pixel_renderer.dart';

enum RenderQuality {
  /// Small, fast renders while a control is being dragged.
  interactive,

  /// Full working resolution when an edit is committed, with a histogram.
  settled,
}

/// Region in normalized 0–1 coordinates of the oriented source.
class NormalizedRegion {
  const NormalizedRegion(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  @override
  bool operator ==(Object other) =>
      other is NormalizedRegion &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  PixelRegion toPixels(int width, int height) => PixelRegion(
    (left * width).floor(),
    (top * height).floor(),
    (right * width).ceil(),
    (bottom * height).ceil(),
  );
}

class RenderedPreview {
  RenderedPreview._(
    this.image,
    this.recipe,
    this.quality,
    this.generation,
    this.histogram,
  );

  final ui.Image image;
  final RenderRecipe recipe;
  final RenderQuality quality;
  final int generation;

  /// Histogram of the rendered pixels inside the crop. Settled renders only.
  final Histogram? histogram;

  void dispose() => image.dispose();
}

class ProcessingEngine {
  ProcessingEngine._(this.workingSource, this._isolate, this._commands);

  /// Upper bound on cached thumbnails.
  static const thumbnailCacheSize = 72;

  /// Unprocessed working image at settled resolution, for comparisons.
  final ui.Image workingSource;
  final Isolate _isolate;
  final SendPort _commands;
  final _replies = ReceivePort();
  final _waiting = <int, Completer<Object?>>{};
  final _cache = <(Object, RenderRecipe, EffectFrame), ui.Image>{};
  final _queuedThumbs = <Object, _Job>{};
  final _lanes = <RenderQuality, _Job>{};
  final _other = Queue<_Job>();
  _Job? _running;
  int _nextId = 0;
  int _generation = 0;
  bool _disposed = false;

  int get cachedThumbnails => _cache.length;

  /// Prepares working images from [preview] and starts the worker.
  ///
  /// [settledEdge], [interactiveEdge], and [thumbnailEdge] bound the long
  /// edge of each working image. Images are never upscaled.
  static Future<ProcessingEngine> start(
    ui.Image preview, {
    int settledEdge = 1600,
    int interactiveEdge = 720,
    int thumbnailEdge = 192,
  }) async {
    final settled = await _scaled(preview, settledEdge);
    final interactive = await _scaled(preview, interactiveEdge);
    final thumb = await _scaled(preview, thumbnailEdge);
    final buffers = <RgbaBuffer>[];
    for (final image in [settled, interactive, thumb]) {
      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      buffers.add(
        RgbaBuffer(image.width, image.height, data!.buffer.asUint8List()),
      );
    }
    interactive.dispose();
    thumb.dispose();
    final setup = ReceivePort();
    final isolate = await Isolate.spawn(
      _workerMain,
      setup.sendPort,
      debugName: 'lumora-preview',
      errorsAreFatal: false,
    );
    final commands = await setup.first as SendPort;
    setup.close();
    commands.send(
      _Init([
        for (final b in buffers)
          (b.width, b.height, TransferableTypedData.fromList([b.pixels])),
      ]),
    );
    final engine = ProcessingEngine._(settled, isolate, commands);
    engine._replies.listen(engine._onReply);
    return engine;
  }

  static Future<ui.Image> _scaled(ui.Image image, int edge) {
    final scale = math.min(1.0, edge / math.max(image.width, image.height));
    final w = math.max(1, (image.width * scale).round());
    final h = math.max(1, (image.height * scale).round());
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    return picture.toImage(w, h).whenComplete(picture.dispose);
  }

  /// Renders [recipe]. Resolves to null when superseded or disposed.
  Future<RenderedPreview?> render(
    RenderRecipe recipe, {
    required RenderQuality quality,
    required EffectFrame frame,
    NormalizedRegion histogramRegion = const NormalizedRegion(0, 0, 1, 1),
  }) {
    if (_disposed) return Future.value();
    final generation = ++_generation;
    final job = _Job(
      _RenderCommand(
        0,
        quality == RenderQuality.settled ? 0 : 1,
        recipe,
        frame,
        quality == RenderQuality.settled ? histogramRegion : null,
      ),
      generation: generation,
      quality: quality,
    );
    _lanes.remove(quality)?.resolve(null);
    _lanes[quality] = job;
    _pump();
    return job.result.then((value) => value as RenderedPreview?);
  }

  /// Renders a cached thumbnail of [recipe] for [key].
  Future<ui.Image?> thumbnail(
    Object key,
    RenderRecipe recipe,
    EffectFrame frame,
  ) {
    if (_disposed) return Future.value();
    final cacheKey = (key, recipe, frame);
    final cached = _cache.remove(cacheKey);
    if (cached != null) {
      _cache[cacheKey] = cached;
      return Future.value(cached);
    }
    final queued = _queuedThumbs[key];
    if (queued != null) {
      if ((queued.command as _RenderCommand).recipe == recipe &&
          (queued.command as _RenderCommand).frame == frame) {
        return queued.result.then((value) => value as ui.Image?);
      }
      _queuedThumbs.remove(key)?.resolve(null);
    }
    final job = _Job(
      _RenderCommand(0, 2, recipe, frame, null),
      cacheKey: cacheKey,
    );
    _queuedThumbs[key] = job;
    _pump();
    return job.result.then((value) => value as ui.Image?);
  }

  /// Drops a queued thumbnail request, for example when it scrolls away.
  void cancelThumbnail(Object key) => _queuedThumbs.remove(key)?.resolve(null);

  /// Analyzes the unprocessed working image inside [region].
  Future<ImageAnalysis?> analyze(NormalizedRegion region) {
    if (_disposed) return Future.value();
    final job = _Job(_AnalyzeCommand(0, region));
    _other.add(job);
    _pump();
    return job.result.then((value) => value as ImageAnalysis?);
  }

  _Job? _next() {
    for (final quality in RenderQuality.values) {
      final job = _lanes.remove(quality);
      if (job != null) return job;
    }
    if (_other.isNotEmpty) return _other.removeFirst();
    if (_queuedThumbs.isNotEmpty) {
      final key = _queuedThumbs.keys.first;
      return _queuedThumbs.remove(key);
    }
    return null;
  }

  void _pump() {
    if (_running != null || _disposed) return;
    final job = _next();
    if (job == null) return;
    _running = job;
    final id = ++_nextId;
    final completer = Completer<Object?>();
    _waiting[id] = completer;
    _commands.send(job.command.withId(id, _replies.sendPort));
    completer.future.then((reply) => _finish(job, reply));
  }

  Future<void> _finish(_Job job, Object? reply) async {
    try {
      if (_disposed || reply == null) {
        job.resolve(null);
      } else if (reply is _AnalyzeReply) {
        job.resolve(reply.analysis);
      } else if (reply is _RenderReply) {
        final image = await _toImage(reply);
        if (_disposed) {
          image.dispose();
          job.resolve(null);
        } else if (job.cacheKey case final key?) {
          _cache[key] = image;
          while (_cache.length > thumbnailCacheSize) {
            final oldest = _cache.keys.first;
            _cache.remove(oldest)!.dispose();
          }
          job.resolve(image);
        } else {
          final command = job.command as _RenderCommand;
          job.resolve(
            RenderedPreview._(
              image,
              command.recipe,
              job.quality!,
              job.generation!,
              reply.histogram,
            ),
          );
        }
      } else {
        job.resolve(null);
      }
    } on Object {
      job.resolve(null);
    } finally {
      _running = null;
      _pump();
    }
  }

  static Future<ui.Image> _toImage(_RenderReply reply) async {
    final bytes = reply.pixels.materialize().asUint8List();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: reply.width,
      height: reply.height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return frame.image;
  }

  void _onReply(Object? message) {
    if (message is! _Reply) return;
    _waiting.remove(message.id)?.complete(message);
  }

  /// Stops the worker and releases every image the engine owns.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _isolate.kill(priority: Isolate.immediate);
    _replies.close();
    for (final completer in _waiting.values) {
      completer.complete(null);
    }
    _waiting.clear();
    for (final job in [..._lanes.values, ..._other, ..._queuedThumbs.values]) {
      job.resolve(null);
    }
    _lanes.clear();
    _other.clear();
    _queuedThumbs.clear();
    for (final image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
    workingSource.dispose();
  }
}

class _Job {
  _Job(this.command, {this.generation, this.quality, this.cacheKey});

  final _Command command;
  final int? generation;
  final RenderQuality? quality;
  final (Object, RenderRecipe, EffectFrame)? cacheKey;
  final _completer = Completer<Object?>();

  Future<Object?> get result => _completer.future;

  void resolve(Object? value) {
    if (!_completer.isCompleted) _completer.complete(value);
  }
}

// Worker protocol. The worker is spawned from this library, so it shares the
// isolate group and these objects are passed by message without encoding.

sealed class _Command {
  const _Command(this.id, [this.reply]);
  final int id;
  final SendPort? reply;
  _Command withId(int id, SendPort reply);
}

class _Init {
  const _Init(this.buffers);
  final List<(int, int, TransferableTypedData)> buffers;
}

class _RenderCommand extends _Command {
  const _RenderCommand(
    super.id,
    this.buffer,
    this.recipe,
    this.frame,
    this.histogramRegion, [
    super.reply,
  ]);

  /// 0 settled, 1 interactive, 2 thumbnail.
  final int buffer;
  final RenderRecipe recipe;
  final EffectFrame frame;
  final NormalizedRegion? histogramRegion;

  @override
  _RenderCommand withId(int id, SendPort reply) =>
      _RenderCommand(id, buffer, recipe, frame, histogramRegion, reply);
}

class _AnalyzeCommand extends _Command {
  const _AnalyzeCommand(super.id, this.region, [super.reply]);
  final NormalizedRegion region;

  @override
  _AnalyzeCommand withId(int id, SendPort reply) =>
      _AnalyzeCommand(id, region, reply);
}

sealed class _Reply {
  const _Reply(this.id);
  final int id;
}

class _RenderReply extends _Reply {
  const _RenderReply(
    super.id,
    this.width,
    this.height,
    this.pixels,
    this.histogram,
  );
  final int width;
  final int height;
  final TransferableTypedData pixels;
  final Histogram? histogram;
}

class _AnalyzeReply extends _Reply {
  const _AnalyzeReply(super.id, this.analysis);
  final ImageAnalysis analysis;
}

class _Failure extends _Reply {
  const _Failure(super.id);
}

void _workerMain(SendPort setup) {
  final port = ReceivePort();
  setup.send(port.sendPort);
  var buffers = const <RgbaBuffer>[];
  // The last renderer is reused while only spatial inputs change.
  PixelRenderer? renderer;
  port.listen((message) {
    if (message is _Init) {
      buffers = [
        for (final (w, h, data) in message.buffers)
          RgbaBuffer(w, h, data.materialize().asUint8List()),
      ];
      return;
    }
    if (message is! _Command) return;
    final reply = message.reply!;
    try {
      switch (message) {
        case _RenderCommand():
          final source = buffers[message.buffer];
          if (renderer?.recipe != message.recipe) {
            renderer = PixelRenderer(message.recipe);
          }
          final out = renderer!.render(source, frame: message.frame);
          final region = message.histogramRegion;
          final histogram = region == null
              ? null
              : ImageAnalysis.of(
                  out,
                  region: region.toPixels(out.width, out.height),
                ).histogram;
          premultiplyInPlace(out.pixels);
          reply.send(
            _RenderReply(
              message.id,
              out.width,
              out.height,
              TransferableTypedData.fromList([out.pixels]),
              histogram,
            ),
          );
        case _AnalyzeCommand():
          final source = buffers[0];
          reply.send(
            _AnalyzeReply(
              message.id,
              ImageAnalysis.of(
                source,
                region: message.region.toPixels(source.width, source.height),
              ),
            ),
          );
      }
    } on Object {
      reply.send(_Failure(message.id));
    }
  });
}
