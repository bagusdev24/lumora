/// State of one native media job. One job runs at a time.
library;

import 'package:flutter/foundation.dart';

import '../projects/project_model.dart' show isProjectId;

enum MediaJobState {
  queued,
  running,

  /// Asked to stop; the engine still owns its codecs and temporary file.
  cancelling,
  completed,
  failed,
  cancelled;

  bool get isFinal => this == completed || this == failed || this == cancelled;
}

@immutable
class MediaJob {
  MediaJob({required String id}) : this._(id, MediaJobState.queued, 0, null);

  MediaJob._(this.id, this.state, this.progress, this.error) {
    if (!isProjectId(id)) throw const FormatException('Invalid job ID');
  }

  /// Sent with every command and event, so late events of an earlier job are
  /// recognized and dropped.
  final String id;
  final MediaJobState state;

  /// 0 to 1. Reaching 1 does not mean the file is finished.
  final double progress;

  /// Stable failure code.
  final String? error;

  MediaJob start() => _to(MediaJobState.running, from: {MediaJobState.queued});

  /// Progress never goes back. Ignored unless the job is running.
  MediaJob progressed(double value) =>
      state != MediaJobState.running || !(value > progress)
      ? this
      : MediaJob._(id, state, value.clamp(0, 1).toDouble(), null);

  /// Ignored once the job has ended: the tap came too late.
  MediaJob requestCancel() => state.isFinal
      ? this
      : state == MediaJobState.queued
      ? _to(MediaJobState.cancelled, from: {MediaJobState.queued})
      : _to(
          MediaJobState.cancelling,
          from: {MediaJobState.running, MediaJobState.cancelling},
        );

  MediaJob cancelled() =>
      _to(MediaJobState.cancelled, from: {MediaJobState.cancelling});

  MediaJob complete() => _to(MediaJobState.completed, from: _active);

  MediaJob fail(String code) =>
      _to(MediaJobState.failed, from: _active, error: code);

  static const _active = {MediaJobState.running, MediaJobState.cancelling};

  MediaJob _to(
    MediaJobState next, {
    required Set<MediaJobState> from,
    String? error,
  }) {
    if (!from.contains(state)) {
      throw StateError('${state.name} job cannot become ${next.name}');
    }
    return MediaJob._(id, next, progress, error);
  }
}
