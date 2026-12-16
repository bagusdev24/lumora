/// Debounced, serialized saving for a Product Studio session.
///
/// Consistency rule: a changed mask is written to a new revision file, flushed,
/// and renamed into place before the manifest that references it is replaced.
/// Old revisions are deleted only after that manifest is durable, so an
/// interruption at any point leaves the manifest pointing at a complete mask.
/// Saves never overlap; changes made during a save are written by the next
/// pass. Slider drafts are ignored until committed.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../media/media_import.dart';
import '../projects/project_autosave.dart' show SaveStatus;
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import 'product_mask.dart';
import 'product_mask_store.dart';
import 'product_segmentation.dart';
import 'product_session.dart';

class ProductAutosaver extends ChangeNotifier {
  ProductAutosaver({
    required this.session,
    required this.library,
    required this.media,
    required this.title,
    required this.initialization,
    Project? project,
    this.debounce = const Duration(milliseconds: 800),
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
    ],
    this.thumbnail,
  }) : _project = project,
       _savedEdit = project?.product?.edit,
       _savedMask = project == null ? null : session.committed.mask {
    session.addListener(_onSession);
    if (project != null) {
      _status = SaveStatus.saved;
      library.markEditing(project.id, editing: true).ignore();
    }
  }

  final ProductSession session;
  final ProjectLibrary library;

  /// The import that becomes the project's source on the first save. Null
  /// when an existing project is opened.
  final ImportedMedia? media;
  final String title;
  final MaskInitialization initialization;
  final Duration debounce;
  final List<Duration> retryDelays;

  /// Renders a PNG thumbnail of a saved state, or null when unavailable.
  final Future<Uint8List?> Function(ProductState state)? thumbnail;

  Project? _project;
  Object? _savedEdit;
  MaskDocument? _savedMask;
  ProductState? _thumbnailState;
  bool _thumbnailBusy = false;
  ProductState? _pendingThumbnail;
  SaveStatus _status = SaveStatus.idle;
  Timer? _timer;
  Future<void>? _running;
  int _failures = 0;
  bool _disposed = false;

  Project? get project => _project;
  SaveStatus get status => _status;
  bool get needsSave => _hasWork;

  ProductMaskStore get _masks => ProductMaskStore(library.store!.root);

  bool get _hasWork {
    final state = session.committed;
    if (_project == null) {
      return state.edit != session.baseline.edit ||
          !identical(state.mask, session.baseline.mask);
    }
    return state.edit != _savedEdit || !identical(state.mask, _savedMask);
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

  /// Saves now. With [createIfNeeded], an untouched import becomes a project,
  /// for example before export or before adopting a background image.
  Future<bool> flush({bool createIfNeeded = false}) async {
    _timer?.cancel();
    do {
      final running = _running;
      if (running != null) {
        await running;
        continue;
      }
      if (!_hasWork && !(createIfNeeded && _project == null)) break;
      final pass = _savePass();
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

  Future<void> _savePass() async {
    final state = session.committed;
    _set(SaveStatus.saving);
    try {
      final current = _project;
      if (current == null) {
        final source = media;
        if (source == null) throw StateError('No source for a new project');
        final created = await library.createProduct(
          sourceFile: File(source.source.internalPath),
          source: ProjectSource.of(source.source),
          title: title,
          edit: state.edit,
          mask: state.mask,
          initialization: initialization,
        );
        source.transferOwnership();
        _project = created;
        await library.markEditing(created.id, editing: true);
      } else {
        // Renames and export records made elsewhere are kept.
        final base = library.byId(current.id) ?? current;
        final data = base.product!;
        final maskChanged = !identical(state.mask, _savedMask);
        final maskFile = maskChanged
            ? await _masks.writeDocument(current.id, state.mask)
            : data.maskFile;
        _project = await library.save(
          base
              .withProduct(data.copyWith(edit: state.edit, maskFile: maskFile))
              .copyWith(updatedAt: DateTime.now().toUtc()),
        );
        if (maskChanged) {
          try {
            await _masks.removeUnreferenced(current.id, keep: {maskFile});
          } on Object catch (error) {
            // Stale revisions are retried after the next save.
            debugPrint('Lumora: mask cleanup failed: ${error.runtimeType}');
          }
        }
      }
      _savedEdit = state.edit;
      _savedMask = state.mask;
      _failures = 0;
      if (!_hasWork) _set(SaveStatus.saved);
      _writeThumbnail(state).ignore();
    } on Object catch (error) {
      debugPrint('Lumora: product save failed: ${error.runtimeType}');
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

  /// Moves an imported background into the project, creating the project
  /// first if needed, and returns its file name.
  Future<String> adoptBackground(ImportedMedia background) async {
    if (!await flush(createIfNeeded: true)) {
      throw const FileSystemException('Project could not be saved');
    }
    final name = await library.adoptBackground(
      _project!.id,
      File(background.source.internalPath),
    );
    background.transferOwnership();
    return name;
  }

  /// Renders thumbnails one at a time. A state saved while a render runs is
  /// rendered next, so the thumbnail always catches up with the latest save.
  Future<void> _writeThumbnail(ProductState state) async {
    final render = thumbnail;
    if (render == null || _project == null) return;
    _pendingThumbnail = state;
    if (_thumbnailBusy) return;
    _thumbnailBusy = true;
    try {
      while (_pendingThumbnail != null && !_disposed) {
        final next = _pendingThumbnail!;
        _pendingThumbnail = null;
        if (identical(_thumbnailState, next)) continue;
        try {
          final png = await render(next);
          if (png == null || _disposed) continue;
          await library.writeThumbnail(_project!.id, png);
          _thumbnailState = next;
        } on Object catch (error) {
          debugPrint('Lumora: thumbnail failed: ${error.runtimeType}');
        }
      }
    } finally {
      _thumbnailBusy = false;
    }
  }

  /// Saves outstanding work, removes background files that neither the saved
  /// state nor this session's history references, and clears the recovery
  /// marker.
  Future<bool> end() async {
    final ok = await flush();
    final project = _project;
    if (ok && project != null) {
      try {
        await library.removeUnreferencedBackgrounds(
          project.id,
          keep: {
            ...session.referencedBackgrounds,
            ?library.byId(project.id)?.product?.edit.background.imageFile,
          },
        );
        await library.markEditing(project.id, editing: false);
      } on Object {
        // A stale file or marker is cleaned up by a later session.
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
