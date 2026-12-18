/// Editing state of one Product Studio session: the committed composition,
/// the mask document, a bounded undo history, slider drafts, the active tool,
/// and brush settings. Independent of widgets and storage.
library;

import 'dart:isolate';

import 'package:flutter/foundation.dart';

import 'product_edit.dart';
import 'product_mask.dart';
import 'product_templates.dart';

enum ProductTool { mask, background, transform, shadow, adjust, templates }

/// What an undo or redo step changes, for its accessible label.
enum ProductOperation {
  mask,
  maskReset,
  background,
  canvas,
  transform,
  shadow,
  adjust,
  template,
  reset,
}

/// One history entry. Both parts are immutable and compact: a mask document
/// holds normalized strokes, never a full-resolution bitmap per step.
@immutable
class ProductState {
  const ProductState({required this.edit, required this.mask});

  final ProductEdit edit;
  final MaskDocument mask;

  ProductState copyWith({ProductEdit? edit, MaskDocument? mask}) =>
      ProductState(edit: edit ?? this.edit, mask: mask ?? this.mask);
}

class ProductSession extends ChangeNotifier {
  ProductSession({required ProductState initial})
    : _history = [initial],
      _baseline = initial;

  static const maxHistory = 60;

  /// Brush radius bounds, relative to the product's shorter edge.
  static const minBrush = 0.01;
  static const maxBrush = 0.25;

  final ProductState _baseline;
  final List<ProductState> _history;
  final List<ProductOperation> _operations = [];
  int _index = 0;
  ProductEdit? _draft;

  ProductTool? _tool = ProductTool.mask;
  MaskBrushMode brushMode = MaskBrushMode.erase;
  double brushSize = 0.06;

  /// 1 is a hard edge; 0 feathers across the whole radius.
  double brushHardness = 0.6;

  /// Set when a stroke could not be added.
  bool historyFull = false;

  ProductState get committed => _history[_index];
  ProductState get baseline => _baseline;

  /// The edit to display: a draft while a control is being dragged.
  ProductEdit get edit => _draft ?? committed.edit;
  MaskDocument get mask => committed.mask;
  bool get isDragging => _draft != null;

  bool get canUndo => _index > 0;
  bool get canRedo => _index < _history.length - 1;
  ProductOperation? get undoOperation =>
      canUndo ? _operations[_index - 1] : null;
  ProductOperation? get redoOperation => canRedo ? _operations[_index] : null;

  ProductTool? get activeTool => _tool;

  void selectTool(ProductTool? tool) {
    if (_tool == tool) return;
    _tool = tool;
    notifyListeners();
  }

  void setBrush({MaskBrushMode? mode, double? size, double? hardness}) {
    brushMode = mode ?? brushMode;
    brushSize = (size ?? brushSize).clamp(minBrush, maxBrush);
    brushHardness = (hardness ?? brushHardness).clamp(0.0, 1.0);
    notifyListeners();
  }

  void _push(ProductState state, ProductOperation operation) {
    _draft = null;
    if (identical(state.mask, committed.mask) && state.edit == committed.edit) {
      notifyListeners();
      return;
    }
    _history.removeRange(_index + 1, _history.length);
    _operations.removeRange(_index, _operations.length);
    _history.add(state);
    _operations.add(operation);
    if (_history.length > maxHistory + 1) {
      _history.removeAt(0);
      _operations.removeAt(0);
    }
    _index = _history.length - 1;
    notifyListeners();
  }

  /// Shows [edit] without recording it, for continuous controls.
  void draft(ProductEdit edit) {
    _draft = edit;
    notifyListeners();
  }

  void commitDraft(ProductOperation operation) {
    final draft = _draft;
    if (draft == null) return;
    _push(committed.copyWith(edit: draft), operation);
  }

  void cancelDraft() {
    if (_draft == null) return;
    _draft = null;
    notifyListeners();
  }

  void commit(ProductEdit edit, ProductOperation operation) =>
      _push(committed.copyWith(edit: edit), operation);

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Flatten the oldest strokes off the UI isolate at the history boundary.
  Future<bool> consolidateStroke(MaskStroke stroke) async {
    final before = committed;
    final mask = before.mask;
    try {
      final next = await Isolate.run(() => mask.apply(stroke));
      if (_disposed || !identical(before, committed)) return false;
      historyFull = false;
      _push(before.copyWith(mask: next), ProductOperation.mask);
      return true;
    } on Object catch (error) {
      debugPrint('Lumora: mask consolidation failed: ${error.runtimeType}');
      return false;
    }
  }

  /// Returns false when the stroke was refused because history is full.
  bool addStroke(MaskStroke stroke) {
    try {
      _push(
        committed.copyWith(mask: committed.mask.apply(stroke)),
        ProductOperation.mask,
      );
      historyFull = false;
      return true;
    } on StateError {
      historyFull = true;
      notifyListeners();
      return false;
    }
  }

  void applyTemplate(ProductTemplate template) =>
      commit(edit.applyTemplate(template), ProductOperation.template);

  /// Returns the composition to the applied template's values, keeping the
  /// foreground adjustments.
  void resetToTemplate() {
    final t = edit.template;
    if (t == null) return;
    commit(
      edit.copyWith(
        canvasWidth: t.canvasWidth,
        canvasHeight: t.canvasHeight,
        background: t.background,
        transform: t.transform,
        shadow: t.shadow,
      ),
      ProductOperation.template,
    );
  }

  void resetMask() => _push(
    committed.copyWith(mask: committed.mask.reset()),
    ProductOperation.maskReset,
  );

  void resetEdit() =>
      _push(committed.copyWith(edit: _baseline.edit), ProductOperation.reset);

  void undo() {
    if (!canUndo) return;
    _draft = null;
    _index--;
    notifyListeners();
  }

  void redo() {
    if (!canRedo) return;
    _draft = null;
    _index++;
    notifyListeners();
  }

  /// Background files referenced anywhere in history, which cleanup keeps.
  Set<String> get referencedBackgrounds => {
    for (final state in _history) ?state.edit.background.imageFile,
    ?_draft?.background.imageFile,
  };
}
