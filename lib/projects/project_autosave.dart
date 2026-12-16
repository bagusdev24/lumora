/// Debounced, serialized project saving for an editing session.
///
/// Only committed states are saved; drags (drafts) are ignored until they end.
/// The first committed edit of a new import creates the project and moves the
/// working copy into it. Saves never overlap: a change made during a save is
/// written by the next pass. [SaveStatus.saved] is shown only after the
/// manifest for exactly the current state was durably renamed into place.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../workspace/edit_state.dart';
import '../workspace/editor_session.dart';
import 'project_model.dart';
import 'project_library.dart';

enum SaveStatus {
  /// No project yet and nothing to save.
  idle,
  unsaved,
  saving,
  saved,
  failed,
}

class ProjectAutosaver extends ChangeNotifier {
  ProjectAutosaver({
    required this.session,
    required this.library,
    required this.title,
    Project? project,
    this.debounce = const Duration(milliseconds: 800),
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
    ],
    this.thumbnail,
  }) : _project = project,
       _saved = project?.edit {
    session.addListener(_onSession);
    if (project != null) {
      _status = SaveStatus.saved;
      library.markEditing(project.id, editing: true).ignore();
    }
  }

  final EditorSession session;
  final ProjectLibrary library;

  /// Title for a newly created project.
  final String title;
  final Duration debounce;
  final List<Duration> retryDelays;

  /// Renders a PNG thumbnail for a saved state, or null when unavailable.
  final Future<Uint8List?> Function(EditState state)? thumbnail;

  Project? _project;
  EditState? _saved;
  EditState? _thumbnailState;
  bool _thumbnailBusy = false;
  SaveStatus _status = SaveStatus.idle;
  Timer? _timer;
  Future<void>? _running;
  int _failures = 0;
  bool _disposed = false;

  Project? get project => _project;
  SaveStatus get status => _status;

  /// The edit state last written to disk.
  EditState? get savedState => _saved;

  /// True when committed edits are not yet durably saved.
  bool get needsSave => _hasWork;

  bool get _hasWork {
    final target = session.committed;
    if (_project == null) {
      return target.hasAdjustments || !target.geometry.isIdentity;
    }
    return target != _saved;
  }

  void _set(SaveStatus status) {
    if (_status == status || _disposed) return;
    _status = status;
    notifyListeners();
  }

  void _onSession() {
    if (session.isDragging || !_hasWork) return;
    _set(SaveStatus.unsaved);
    _timer?.cancel();
    _timer = Timer(debounce, () => flush().ignore());
  }

  /// Saves now. Returns true when the current state is durably saved, or when
  /// an untouched import needs no project.
  Future<bool> flush({bool createIfNeeded = false}) async {
    _timer?.cancel();
    do {
      final running = _running;
      if (running != null) {
        await running;
        continue;
      }
      if (!_hasWork && !(createIfNeeded && _project == null)) break;
      final pass = _savePass(createIfNeeded: createIfNeeded);
      _running = pass;
      try {
        await pass;
      } finally {
        _running = null;
      }
      if (_status == SaveStatus.failed) return false;
    } while (_hasWork);
    if (_project != null && _status != SaveStatus.failed) {
      _set(SaveStatus.saved);
    }
    return _status != SaveStatus.failed;
  }

  Future<void> _savePass({required bool createIfNeeded}) async {
    final state = session.committed;
    _set(SaveStatus.saving);
    try {
      final current = _project;
      if (current == null) {
        final media = session.media;
        final created = await library.create(
          sourceFile: File(media.source.internalPath),
          source: ProjectSource.of(media.source),
          title: title,
          edit: state,
        );
        // The working copy now lives in the project directory.
        media.transferOwnership();
        _project = created;
        await library.markEditing(created.id, editing: true);
      } else {
        // Renames and export records made elsewhere are kept.
        final base = library.byId(current.id) ?? current;
        _project = await library.save(
          base.copyWith(edit: state, updatedAt: DateTime.now().toUtc()),
        );
      }
      _saved = state;
      _failures = 0;
      if (!_hasWork) _set(SaveStatus.saved);
      _writeThumbnail(state).ignore();
    } on Object catch (error) {
      debugPrint('Lumora: project save failed: ${error.runtimeType}');
      _set(SaveStatus.failed);
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (_disposed) return;
    final delay = retryDelays[_failures.clamp(0, retryDelays.length - 1)];
    _failures++;
    _timer?.cancel();
    _timer = Timer(delay, () {
      if (_status == SaveStatus.failed) flush().ignore();
    });
  }

  Future<void> _writeThumbnail(EditState state) async {
    final render = thumbnail;
    final project = _project;
    if (render == null || project == null || _thumbnailState == state) return;
    // One thumbnail at a time; a newer saved state is picked up next time.
    if (_thumbnailBusy) return;
    _thumbnailBusy = true;
    try {
      final png = await render(state);
      if (png == null || _disposed) return;
      await library.writeThumbnail(project.id, png);
      _thumbnailState = state;
    } on Object catch (error) {
      // Thumbnails are a convenience; the project is already saved.
      debugPrint('Lumora: thumbnail failed: ${error.runtimeType}');
    } finally {
      _thumbnailBusy = false;
    }
  }

  /// Refreshes the thumbnail when a newer preview is available.
  void refreshThumbnail() {
    final saved = _saved;
    if (saved != null && _status == SaveStatus.saved) {
      _writeThumbnail(saved).ignore();
    }
  }

  /// Saves outstanding work and clears the recovery marker.
  Future<bool> end() async {
    final ok = await flush();
    final project = _project;
    if (ok && project != null) {
      try {
        await library.markEditing(project.id, editing: false);
      } on Object {
        // A stale marker only offers recovery for an already saved project.
      }
    }
    return ok;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    session.removeListener(_onSession);
    super.dispose();
  }
}
