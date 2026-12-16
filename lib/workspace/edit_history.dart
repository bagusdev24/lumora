/// Bounded linear history of compact, immutable editor states.
///
/// Entries store operation parameters, never bitmaps. Viewport changes such as
/// zoom and pan never enter the history.
library;

enum GeometryOperation {
  rotate,
  flipHorizontal,
  flipVertical,
  crop,
  aspect,
  reset,
}

class EditHistory<T> {
  EditHistory(T initial, {this.limit = 100})
    : assert(limit > 0),
      _states = [initial];

  final int limit;
  final List<T> _states;
  final List<Enum> _operations = [];
  int _cursor = 0;

  T get current => _states[_cursor];
  bool get canUndo => _cursor > 0;
  bool get canRedo => _cursor < _states.length - 1;

  /// The operation that [undo] would revert.
  Enum? get undoOperation => canUndo ? _operations[_cursor - 1] : null;

  /// The operation that [redo] would reapply.
  Enum? get redoOperation => canRedo ? _operations[_cursor] : null;

  /// Commits [state]. Returns false when it equals the current state.
  bool push(T state, Enum operation) {
    if (state == current) return false;
    _states.removeRange(_cursor + 1, _states.length);
    _operations.removeRange(_cursor, _operations.length);
    _states.add(state);
    _operations.add(operation);
    if (_operations.length > limit) {
      _states.removeAt(0);
      _operations.removeAt(0);
    }
    _cursor = _states.length - 1;
    return true;
  }

  bool undo() {
    if (!canUndo) return false;
    _cursor--;
    return true;
  }

  bool redo() {
    if (!canRedo) return false;
    _cursor++;
    return true;
  }
}
