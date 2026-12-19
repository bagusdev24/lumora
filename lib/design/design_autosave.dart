/// Debounced, serialized saving for one design session.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../media/media_import.dart';
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import 'design_assets.dart';
import 'design_document.dart';
import 'design_project.dart';

class DesignAutosaver extends ChangeNotifier {
  DesignAutosaver({
    required this.library,
    required this.media,
    required DesignDocument initial,
    this.vault,
    Project? project,
    this.debounce = const Duration(milliseconds: 1200),
    this.thumbnail,
  }) : _project = project,
       saved = initial {
    if (project != null) {
      library.markEditing(project.id, editing: true).ignore();
    }
  }

  final ProjectLibrary library;
  final ImportedMedia media;
  final AssetVault? vault;
  final Duration debounce;
  final Future<Uint8List> Function(DesignDocument page)? thumbnail;

  Project? _project;
  Project? get project => _project;

  /// The page last written to disk, or the page the session opened with.
  DesignDocument saved;
  bool failed = false;
  Timer? _timer;
  DesignDocument? _wanted;
  Future<bool>? _running;
  bool _disposed = false;

  /// Saves [page] after a quiet moment. Only committed pages belong here.
  void schedule(DesignDocument page) {
    _timer?.cancel();
    if (identical(page, saved) && _running == null) return;
    _wanted = page;
    _timer = Timer(debounce, () => flush(page).ignore());
  }

  /// Saves [page] now. Overlapping calls share one writer and the newest page
  /// wins, so a first save can never create two projects.
  Future<bool> flush(DesignDocument page, {bool createIfNeeded = false}) {
    _timer?.cancel();
    _wanted = page;
    final running = _running;
    if (running != null) return running;
    if (identical(page, saved) && (_project != null || !createIfNeeded)) {
      return Future.value(true);
    }
    return _running = _drain().whenComplete(() => _running = null);
  }

  Future<bool> _drain() async {
    // The thumbnail is inside the loop: a change that arrives while it renders
    // joins this writer and must still reach the manifest.
    do {
      final page = _wanted!;
      try {
        final first = _project == null;
        _project = await saveDesign(
          library,
          media,
          _project,
          page,
          vault: vault,
        );
        if (first) {
          await library.markEditing(_project!.id, editing: true);
        }
        saved = page;
        failed = false;
      } on Object catch (error) {
        debugPrint('Lumora: design save failed: ${error.runtimeType}');
        failed = true;
        if (!_disposed) notifyListeners();
        return false;
      }
      final render = thumbnail;
      if (render != null && identical(_wanted, saved)) {
        try {
          await library.writeThumbnail(_project!.id, await render(saved));
        } on Object catch (error) {
          debugPrint('Lumora: design thumbnail: ${error.runtimeType}');
        }
      }
    } while (!identical(_wanted, saved));
    if (!_disposed) notifyListeners();
    return true;
  }

  /// Clears the recovery marker after a normal close and removes image files
  /// only the closed session's undo history used.
  Future<void> end() async {
    _timer?.cancel();
    await _running;
    final id = _project?.id;
    if (id == null) {
      // Never saved: the pending images belong to nobody.
      final home = vault?.home;
      // Most blank sessions never stored an image: skip the IO.
      if (home != null &&
          home.existsSync() &&
          home.uri.pathSegments
              .lastWhere((s) => s.isNotEmpty)
              .startsWith('.pending-')) {
        try {
          await home.delete(recursive: true);
        } on Object {
          // Swept at the next launch.
        }
      }
      return;
    }
    try {
      await library.markEditing(id, editing: false);
    } on Object {
      // A stale marker only offers recovery for an already saved project.
    }
    if (failed) return;
    try {
      await library.removeUnreferencedAssets(id, keep: assetRefs(saved));
    } on Object {
      // Leftovers are retried at the next close.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
