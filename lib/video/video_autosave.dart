/// Debounced, serialized saving of a video project.
///
/// Only finished edits are written, one save at a time. [SaveStatus.saved] is
/// shown only when the manifest for the current state was renamed into place.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../projects/project_autosave.dart' show SaveStatus;
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import 'video_editor.dart';
import 'video_project.dart';

class VideoAutosaver extends ChangeNotifier {
  VideoAutosaver({
    required this.editor,
    required this.library,
    required Project project,
    this.debounce = const Duration(milliseconds: 800),
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
    ],
    this.onSaved,
  }) : _project = project,
       _saved = _encode(project.video!) {
    editor.addListener(_onEdit);
    library.markEditing(project.id, editing: true).ignore();
  }

  final VideoEditor editor;
  final ProjectLibrary library;
  final Duration debounce;
  final List<Duration> retryDelays;

  /// Runs after each durable save, for derived files such as the thumbnail.
  final void Function(Project project)? onSaved;

  Project _project;
  String _saved;
  SaveStatus _status = SaveStatus.saved;
  Timer? _timer;
  Future<void>? _running;
  int _failures = 0;
  bool _disposed = false;

  Project get project => library.byId(_project.id) ?? _project;
  SaveStatus get status => _status;

  static String _encode(VideoProjectData data) => jsonEncode(data.toJson());
  bool get _hasWork => _encode(editor.committed) != _saved;

  void _set(SaveStatus status) {
    if (_status == status || _disposed) return;
    _status = status;
    notifyListeners();
  }

  void _onEdit() {
    // Selection changes notify too, and so does undoing back to the saved
    // state while a failed save waits for its retry.
    if (editor.isDragging || !_hasWork) return;
    _set(SaveStatus.unsaved);
    _timer?.cancel();
    _timer = Timer(debounce, () => flush().ignore());
  }

  /// Saves now. True when the current state is durably on disk.
  Future<bool> flush() async {
    _timer?.cancel();
    do {
      if (_running case final running?) {
        await running;
        continue;
      }
      if (!_hasWork) break;
      final pass = _save();
      _running = pass;
      await pass;
      _running = null;
      if (_status == SaveStatus.failed) return false;
    } while (_hasWork);
    _set(SaveStatus.saved);
    return true;
  }

  Future<void> _save() async {
    final data = editor.committed;
    _set(SaveStatus.saving);
    try {
      // Renames and export records made elsewhere are kept.
      _project = await library.update(
        _project.id,
        (p) => p.copyWith(video: data, updatedAt: DateTime.now().toUtc()),
        // An unreadable manifest is written again from memory.
        fallback: project,
      );
      _saved = _encode(data);
      _failures = 0;
      if (!_disposed) onSaved?.call(_project);
    } on Object catch (error) {
      debugPrint('Lumora: video save failed: ${error.runtimeType}');
      _set(SaveStatus.failed);
      if (_disposed) return;
      final delay = retryDelays[_failures.clamp(0, retryDelays.length - 1)];
      _failures++;
      _timer?.cancel();
      _timer = Timer(delay, () => flush().ignore());
    }
  }

  /// Saves outstanding work, removes files nothing uses any more, and clears
  /// the recovery marker.
  Future<bool> end() async {
    if (!await flush()) return false;
    try {
      await library.removeUnreferencedAssets(
        _project.id,
        keep: editor.committed.files,
      );
      await library.markEditing(_project.id, editing: false);
    } on Object {
      // The project is saved; leftovers are removed the next time it closes.
    }
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    editor.removeListener(_onEdit);
    super.dispose();
  }
}
