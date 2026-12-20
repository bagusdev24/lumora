/// Editing state of one video project: clips, selection and bounded history.
///
/// A drag changes the visible state but enters history only when it ends.
/// The playhead and the selection are never part of history.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../multimedia/timeline.dart';
import '../projects/project_store.dart' show ProjectStore;
import 'video_asset.dart';
import 'video_project.dart';

/// A class, not a record: history compares identity, which records lack.
class _Edit {
  const _Edit(this.track, this.canvas);
  final TimelineTrack track;
  final VideoCanvas canvas;
}

class VideoEditor extends ChangeNotifier {
  VideoEditor(VideoProjectData data)
    : _assets = {for (final a in data.assets) a.id: a},
      _committed = _Edit(data.track, data.canvas) {
    _state = _committed;
  }

  static const maxHistory = 100;

  /// Every asset of this session, so undo and redo can bring clips back.
  final Map<String, VideoAsset> _assets;
  final _undo = <_Edit>[], _redo = <_Edit>[];
  _Edit _committed;
  late _Edit _state;
  String? _selected;

  List<TimelineClip> get clips => _state.track.items.cast<TimelineClip>();
  TimelineTrack get track => _state.track;
  VideoCanvas get canvas => _state.canvas;
  int get durationUs => _state.track.durationUs;
  bool get isDragging => !identical(_state, _committed);
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// The visible state, drags included.
  VideoProjectData get data => _data(_state);

  /// The last finished edit: what is saved and exported.
  VideoProjectData get committed => _data(_committed);

  /// Files the timeline and its history may still need.
  Set<String> get sessionFiles => {for (final a in _assets.values) a.fileName};

  VideoAsset? assetOf(String id) => _assets[id];

  VideoProjectData _data(_Edit e) => VideoProjectData(
    assets: [..._assets.values],
    track: e.track,
    canvas: e.canvas,
  ).pruned();

  String? get selectedId => _selected;
  int get selectedIndex => clips.indexWhere((c) => c.id == _selected);
  TimelineClip? get selected => selectedIndex < 0 ? null : clips[selectedIndex];

  void select(String? id) {
    if (id == _selected) return;
    _selected = id;
    notifyListeners();
  }

  void _show({TimelineTrack? track, VideoCanvas? canvas}) {
    _state = _Edit(track ?? _state.track, canvas ?? _state.canvas);
    notifyListeners();
  }

  void _replace(TimelineClip clip) => _show(
    track: TimelineTrack(
      id: track.id,
      kind: track.kind,
      items: [for (final c in clips) c.id == clip.id ? clip : c],
    ),
  );

  /// Ends a drag: one undo step, or none when nothing changed.
  void commit() {
    if (!isDragging) return;
    if (_same(_state, _committed)) {
      _state = _committed;
    } else {
      _undo.add(_committed);
      if (_undo.length > maxHistory) _undo.removeAt(0);
      _redo.clear();
      _committed = _state;
    }
    notifyListeners();
  }

  void cancelDrag() {
    if (!isDragging) return;
    _state = _committed;
    notifyListeners();
  }

  bool _same(_Edit a, _Edit b) =>
      jsonEncode(_data(a).toJson()) == jsonEncode(_data(b).toJson());

  void undo() {
    if (isDragging) return cancelDrag();
    if (_undo.isEmpty) return;
    _redo.add(_committed);
    _restore(_undo.removeLast());
  }

  void redo() {
    if (isDragging) return cancelDrag();
    if (_redo.isEmpty) return;
    _undo.add(_committed);
    _restore(_redo.removeLast());
  }

  void _restore(_Edit e) {
    _committed = _state = e;
    if (selectedIndex < 0) _selected = null;
    notifyListeners();
  }

  /// Moves the edges of the selected clip, in source time, as far as the
  /// source and the shortest clip allow. Call [commit] when the drag ends.
  void trim({int? startUs, int? endUs}) {
    final clip = selected;
    if (clip == null) return;
    var end = clip.endUs, start = clip.startUs;
    if (endUs != null) {
      end = endUs.clamp(
        (startUs == null ? start : 0) + minClipUs,
        clip.assetDurationUs,
      );
    }
    if (startUs != null) start = startUs.clamp(0, end - minClipUs);
    if (start == clip.startUs && end == clip.endUs) return;
    _replace(clip.copyWith(startUs: start, endUs: end));
  }

  /// Changes the selected clip's framing or volume. Call [commit] after.
  void setLook(ClipLook look) {
    final clip = selected;
    if (clip == null || clip.look == look) return;
    _replace(clip.copyWith(look: look));
  }

  void setCanvas(VideoCanvas canvas) {
    if (canvas == _state.canvas) return;
    _show(canvas: canvas);
  }

  bool get _full => clips.length >= VideoLimits.maxClips;

  bool canSplit(int timelineUs) =>
      !_full && !isDragging && track.canSplit(timelineUs);

  void split(int timelineUs) {
    if (!canSplit(timelineUs)) return;
    final index = track.locate(timelineUs)!.index;
    final next = track.split(timelineUs, ProjectStore.newId());
    _selected = next.items[index + 1].id;
    _show(track: next);
    commit();
  }

  bool canAdd(int lengthUs) =>
      !_full && durationUs + lengthUs <= VideoLimits.maxDurationUs;

  /// Whether the project may hold another file of [bytes].
  bool canStore(int bytes) =>
      _assets.length < VideoLimits.maxAssets &&
      _assets.values.fold(bytes, (sum, a) => sum + a.info.byteSize) <=
          VideoLimits.maxProjectBytes;

  bool get canDuplicate => selected != null && canAdd(selected!.durationUs);

  void duplicate() {
    if (!canDuplicate || isDragging) return;
    final id = ProjectStore.newId();
    final next = track.duplicate(selectedIndex, id);
    _selected = id;
    _show(track: next);
    commit();
  }

  /// A project always has at least one clip.
  bool get canRemove => selected != null && clips.length > 1;

  void remove() {
    if (!canRemove || isDragging) return;
    final next = track.removeAt(selectedIndex);
    _selected = null;
    _show(track: next);
    commit();
  }

  void moveBy(int steps) {
    final from = selectedIndex;
    if (from < 0 || isDragging) return;
    final to = (from + steps).clamp(0, clips.length - 1);
    if (to == from) return;
    _show(track: track.move(from, to));
    commit();
  }

  /// Puts the whole asset after the selected clip, or at the end.
  void addClip(VideoAsset asset) {
    if (isDragging ||
        !canAdd(asset.info.durationUs) ||
        !canStore(asset.info.byteSize)) {
      return;
    }
    _assets[asset.id] = asset;
    final clip = TimelineClip(
      id: ProjectStore.newId(),
      assetId: asset.id,
      assetDurationUs: asset.info.durationUs,
      startUs: 0,
      endUs: asset.info.durationUs,
    );
    final at = selectedIndex < 0 ? clips.length : selectedIndex + 1;
    _selected = clip.id;
    _show(
      track: TimelineTrack(
        id: track.id,
        kind: track.kind,
        items: [...clips]..insert(at, clip),
      ),
    );
    commit();
  }
}
