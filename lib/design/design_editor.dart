/// Selection and undoable layer operations, independent of widgets.
library;

import 'dart:ui' show Offset;

import '../text_cleaning.dart';
import 'design_document.dart';
import 'design_geometry.dart';

enum Arrange { front, forward, backward, back }

enum Align2 { left, center, right, top, middle, bottom }

class DesignEditor {
  DesignEditor(DesignDocument initial) : history = DesignHistory(initial) {
    if (initial.layers.isNotEmpty) select(initial.layers.first.id);
  }
  final DesignHistory history;

  /// An in-progress gesture, not yet part of history.
  DesignDocument? draft;
  final Set<String> selection = {};

  DesignDocument get page => draft ?? history.current;
  List<DesignLayer> get selected => [
    for (final l in page.layers)
      if (selection.contains(l.id)) l,
  ];
  DesignLayer? get primary => selected.firstOrNull;

  Iterable<String> _withGroup(String id) {
    final layer = page.layers.where((l) => l.id == id).firstOrNull;
    if (layer == null) return const [];
    return layer.group == null
        ? [id]
        : page.layers.where((l) => l.group == layer.group).map((l) => l.id);
  }

  void select(String id) {
    selection
      ..clear()
      ..addAll(_withGroup(id));
  }

  /// Adds or removes a layer (and its group) from a multi-selection.
  void toggle(String id) {
    final ids = _withGroup(id).toList();
    if (selection.containsAll(ids)) {
      selection.removeAll(ids);
    } else {
      selection.addAll(ids);
    }
  }

  void selectAll() {
    selection
      ..clear()
      ..addAll(page.layers.map((l) => l.id));
  }

  void clearSelection() => selection.clear();

  void _prune() {
    final ids = page.layers.map((l) => l.id).toSet();
    selection.removeWhere((id) => !ids.contains(id));
  }

  void commit(DesignDocument next) {
    draft = null;
    history.commit(next);
    _prune();
  }

  void undo() {
    draft = null;
    history.undo();
    _prune();
  }

  void redo() {
    draft = null;
    history.redo();
    _prune();
  }

  void _layers(List<DesignLayer> layers) =>
      commit(page.copyWith(layers: layers));

  /// Returns false when the page cannot take another layer of this kind.
  bool add(DesignLayer layer) {
    try {
      final next = page.add(layer.copyWith(id: '', group: null));
      commit(next);
      select(next.layers.last.id);
      return true;
    } on FormatException {
      return false;
    }
  }

  /// Applies [change] to one unlocked layer. False when it breaks a limit.
  bool update(String id, DesignLayer Function(DesignLayer) change) {
    final i = page.layers.indexWhere((l) => l.id == id);
    if (i < 0 || page.layers[i].locked) return true;
    try {
      commit(page.replace(i, change(page.layers[i])));
      return true;
    } on FormatException {
      return false;
    }
  }

  void updateSelected(DesignLayer Function(DesignLayer) change) => _layers([
    for (final l in page.layers)
      selection.contains(l.id) && !l.locked ? change(l) : l,
  ]);

  void nudge(Offset pagePixels) =>
      commit(transformLayers(page, selection, move: pagePixels));

  void delete() {
    final next = [
      for (final l in page.layers)
        if (!selection.contains(l.id) || l.locked) l,
    ];
    if (next.length != page.layers.length) _layers(next);
  }

  String _freshGroup() {
    var n = 1;
    while (page.layers.any((l) => l.group == 'g$n')) {
      n++;
    }
    return 'g$n';
  }

  bool duplicate() {
    final source = selected;
    if (source.isEmpty) return false;
    final groups = <String, String>{};
    var n = 0;
    String copyGroup(String old) => groups.putIfAbsent(old, () {
      do {
        n++;
      } while (page.layers.any((l) => l.group == 'g$n'));
      return 'g$n';
    });
    final copies = [
      for (final l in source)
        l.copyWith(
          id: '',
          locked: false,
          x: (l.x + .03).clamp(0.0, 1.0),
          y: (l.y + .03).clamp(0.0, 1.0),
          group: l.group == null ? null : copyGroup(l.group!),
        ),
    ];
    try {
      final next = page.copyWith(layers: [...page.layers, ...copies]);
      commit(next);
      selection
        ..clear()
        ..addAll(
          next.layers.skip(next.layers.length - copies.length).map((l) => l.id),
        );
      return true;
    } on FormatException {
      return false;
    }
  }

  void arrange(Arrange how) {
    final layers = [...page.layers];
    bool chosen(DesignLayer l) => selection.contains(l.id) && !l.locked;
    final moving = layers.where(chosen).toList();
    if (moving.isEmpty) return;
    switch (how) {
      case Arrange.front:
        layers
          ..removeWhere(chosen)
          ..addAll(moving);
      case Arrange.back:
        layers
          ..removeWhere(chosen)
          ..insertAll(0, moving);
      case Arrange.forward:
        for (var i = layers.length - 2; i >= 0; i--) {
          if (chosen(layers[i]) && !chosen(layers[i + 1])) {
            layers.insert(i + 1, layers.removeAt(i));
          }
        }
      case Arrange.backward:
        for (var i = 1; i < layers.length; i++) {
          if (chosen(layers[i]) && !chosen(layers[i - 1])) {
            layers.insert(i - 1, layers.removeAt(i));
          }
        }
    }
    _layers(layers);
  }

  void _flag(String id, DesignLayer Function(DesignLayer) change) {
    final ids = _withGroup(id).toSet();
    _layers([for (final l in page.layers) ids.contains(l.id) ? change(l) : l]);
  }

  void setLocked(String id, bool value) =>
      _flag(id, (l) => l.copyWith(locked: value));

  void setVisible(String id, bool value) =>
      _flag(id, (l) => l.copyWith(visible: value));

  void rename(String id, String name) {
    // Clean what was typed rather than refuse it.
    var clean = stripUnsafeCharacters(name).trim();
    if (clean.runes.length > 40) {
      clean = String.fromCharCodes(clean.runes.take(40));
    }
    while (clean.length > 40) {
      clean = String.fromCharCodes(clean.runes.take(clean.runes.length - 1));
    }
    update(id, (l) => l.copyWith(name: clean.isEmpty ? null : clean));
  }

  void group() {
    if (selection.length < 2) return;
    final name = _freshGroup();
    updateSelected((l) => l.copyWith(group: name));
  }

  void ungroup() {
    if (selected.any((l) => l.group != null)) {
      updateSelected((l) => l.copyWith(group: null));
    }
  }

  /// Unit moved by alignment: a whole group, or a single layer.
  List<Set<String>> get _units {
    final units = <String, Set<String>>{};
    for (final l in selected.where((l) => !l.locked)) {
      (units[l.group ?? l.id] ??= {}).add(l.id);
    }
    return units.values.toList();
  }

  /// One object aligns to the canvas; several align to their shared bounds.
  void align(Align2 to) {
    final units = _units;
    if (units.isEmpty) return;
    final size = page.size;
    final frame = units.length == 1
        ? Offset.zero & size
        : unionBounds(selected.where((l) => !l.locked), size)!;
    var next = page;
    for (final ids in units) {
      final b = unionBounds(
        next.layers.where((l) => ids.contains(l.id)),
        size,
      )!;
      next = transformLayers(
        next,
        ids,
        move: switch (to) {
          Align2.left => Offset(frame.left - b.left, 0),
          Align2.center => Offset(frame.center.dx - b.center.dx, 0),
          Align2.right => Offset(frame.right - b.right, 0),
          Align2.top => Offset(0, frame.top - b.top),
          Align2.middle => Offset(0, frame.center.dy - b.center.dy),
          Align2.bottom => Offset(0, frame.bottom - b.bottom),
        },
      );
    }
    commit(next);
  }

  /// Spaces the centers of three or more objects evenly.
  void distribute({required bool horizontal}) {
    final units = _units;
    if (units.length < 3) return;
    final size = page.size;
    double center(Set<String> ids) {
      final c = unionBounds(
        page.layers.where((l) => ids.contains(l.id)),
        size,
      )!.center;
      return horizontal ? c.dx : c.dy;
    }

    units.sort((a, b) => center(a).compareTo(center(b)));
    final first = center(units.first),
        step = (center(units.last) - first) / (units.length - 1);
    var next = page;
    for (var i = 1; i < units.length - 1; i++) {
      final d = first + step * i - center(units[i]);
      next = transformLayers(
        next,
        units[i],
        move: horizontal ? Offset(d, 0) : Offset(0, d),
      );
    }
    commit(next);
  }
}
