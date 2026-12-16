/// Universal creative workspace session.
///
/// Shared responsibilities (media ownership, tool availability, operation
/// history, dirty state, and cleanup) live here. Studio-specific choices are
/// described by a [WorkspaceProfile] derived from the studio registry.
/// Viewport zoom and pan stay in the canvas and never enter the history.
library;

import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../media/media_import.dart';
import '../media/media_model.dart';
import '../processing/adjustments.dart';
import '../studios/studio_registry.dart';
import 'edit_history.dart';
import 'edit_state.dart';
import 'image_geometry.dart';

enum EditorTool { presets, light, color, effects, detail, crop }

/// The capability a tool needs before it can be used.
StudioCapability _requirement(EditorTool tool) => switch (tool) {
  EditorTool.crop => StudioCapability.geometryEditing,
  EditorTool.presets ||
  EditorTool.light ||
  EditorTool.color ||
  EditorTool.effects => StudioCapability.presetProcessing,
  EditorTool.detail => StudioCapability.detailProcessing,
};

class WorkspaceProfile {
  const WorkspaceProfile({
    required this.studio,
    required this.mediaKinds,
    required this.tools,
  });

  static const photo = WorkspaceProfile(
    studio: StudioId.photo,
    mediaKinds: {MediaKind.image},
    tools: EditorTool.values,
  );

  final StudioId studio;
  final Set<MediaKind> mediaKinds;

  /// Tool categories in display order, including unavailable ones.
  final List<EditorTool> tools;

  StudioDefinition get _definition => studioById(studio);

  bool isAvailable(EditorTool tool) =>
      tools.contains(tool) && _definition.supports(_requirement(tool));

  bool get canApplyPresets =>
      _definition.supports(StudioCapability.presetProcessing);

  bool get canExport => _definition.supports(StudioCapability.export);
}

class EditorSession extends ChangeNotifier {
  EditorSession({
    required this.media,
    required this.profile,
    EditState initial = EditState.initial,
  }) : _history = EditHistory(initial),
       baseline = initial;

  final ImportedMedia media;
  final WorkspaceProfile profile;
  final EditHistory<EditState> _history;
  EditorTool? _activeTool;

  /// Uncommitted state while a control is being dragged.
  EditState? _draft;

  /// State the session opened with: the identity for a new import, or the
  /// restored project edit.
  final EditState baseline;

  /// The latest committed state, excluding an in-progress drag.
  EditState get committed => _history.current;

  String? get name => media.source.displayName;
  Size get sourceSize => Size(
    media.source.pixelWidth.toDouble(),
    media.source.pixelHeight.toDouble(),
  );

  EditorTool? get activeTool => _activeTool;

  /// Current state, including an uncommitted draft.
  EditState get state => _draft ?? _history.current;
  ImageGeometry get geometry => state.geometry;
  RenderRecipe get recipe => state.recipe;
  bool get isDragging => _draft != null;
  bool get canUndo => _history.canUndo;
  bool get canRedo => _history.canRedo;
  Enum? get undoOperation => _history.undoOperation;
  Enum? get redoOperation => _history.redoOperation;
  bool get hasUnsavedChanges => state != baseline;
  bool get canReset => !geometry.isIdentity;
  bool get canResetAdjustments => state.hasAdjustments;

  /// Selects a tool, or closes it when it is already active.
  void selectTool(EditorTool? tool) {
    if (tool != null && !profile.isAvailable(tool)) return;
    final next = tool == _activeTool ? null : tool;
    if (next == _activeTool) return;
    _activeTool = next;
    notifyListeners();
  }

  void _commit(EditState next, Enum operation) {
    final hadDraft = _draft != null;
    _draft = null;
    if (_history.push(next, operation) || hadDraft) notifyListeners();
  }

  /// Commits [next], or shows it as a draft when [commit] is false.
  void _update(EditState next, Enum operation, {required bool commit}) {
    if (commit) {
      _commit(next, operation);
    } else if (next != state) {
      _draft = next;
      notifyListeners();
    }
  }

  /// Commits the current draft as one history entry.
  void commitDraft(Enum operation) {
    final draft = _draft;
    if (draft != null) _commit(draft, operation);
  }

  /// Drops the current draft and returns to the committed state.
  void cancelDraft() {
    if (_draft == null) return;
    _draft = null;
    notifyListeners();
  }

  void _commitGeometry(ImageGeometry next, GeometryOperation operation) =>
      _commit(_history.current.withGeometry(next), operation);

  void rotate() =>
      _commitGeometry(geometry.rotateClockwise(), GeometryOperation.rotate);

  void flipHorizontal() => _commitGeometry(
    geometry.flipHorizontally(),
    GeometryOperation.flipHorizontal,
  );

  void flipVertical() => _commitGeometry(
    geometry.flipVertically(),
    GeometryOperation.flipVertical,
  );

  void setAspect(CropAspect aspect) => _commitGeometry(
    geometry.withAspect(aspect, sourceSize),
    GeometryOperation.aspect,
  );

  /// Commits the crop at the end of a user interaction.
  void commitCrop(Rect crop) => _commitGeometry(
    geometry.withCrop(crop, sourceSize),
    GeometryOperation.crop,
  );

  /// Resets geometry. Adjustments are kept.
  void reset() =>
      _commitGeometry(ImageGeometry.identity, GeometryOperation.reset);

  void setAdjustment(
    Adjustment adjustment,
    double value, {
    bool commit = true,
  }) => _update(
    state.withManual(state.manual.withValue(adjustment, value)),
    operationForGroup(adjustment.group),
    commit: commit,
  );

  /// Replaces the manual layer, for color mix and curve edits.
  void setManual(
    Adjustments manual,
    AdjustOperation operation, {
    bool commit = true,
  }) => _update(state.withManual(manual), operation, commit: commit);

  /// Applies [look] over the manual layer, or removes the look when null.
  void applyLook(AppliedLook? look) => _commit(
    state.withLook(look),
    look == null ? AdjustOperation.lookRemoved : AdjustOperation.look,
  );

  void setLookIntensity(double intensity, {bool commit = true}) {
    final look = state.look;
    if (look == null) return;
    _update(
      state.withLook(look.withIntensity(intensity)),
      AdjustOperation.lookIntensity,
      commit: commit,
    );
  }

  void resetGroup(AdjustmentGroup group) => _commit(
    state.withManual(state.manual.resetGroup(group)),
    AdjustOperation.resetGroup,
  );

  /// Removes the look and every manual adjustment. Geometry is kept.
  void resetAdjustments() =>
      _commit(EditState(geometry: geometry), AdjustOperation.resetAdjustments);

  /// Replaces light and color values with [suggestion]. Other groups and the
  /// look are kept.
  void applyAutoEnhance(Adjustments suggestion) {
    var manual = state.manual;
    for (final adjustment in Adjustment.values) {
      if (adjustment.group == AdjustmentGroup.light ||
          adjustment.group == AdjustmentGroup.color) {
        manual = manual.withValue(adjustment, suggestion[adjustment]);
      }
    }
    _commit(state.withManual(manual), AdjustOperation.autoEnhance);
  }

  void undo() {
    _draft = null;
    if (_history.undo()) notifyListeners();
  }

  void redo() {
    _draft = null;
    if (_history.redo()) notifyListeners();
  }

  /// Ends the session: frees the preview and deletes the private copy.
  Future<void> close() => media.release();

  @override
  void dispose() {
    close();
    super.dispose();
  }
}
