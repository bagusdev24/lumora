/// The complete committed edit of a photo: geometry, an optional look, and
/// manual adjustments. Each history entry is one of these compact values,
/// never a bitmap.
library;

import 'package:flutter/foundation.dart';

import '../processing/adjustments.dart';
import 'image_geometry.dart';

/// Adjustment operations recorded in history, next to [GeometryOperation].
enum AdjustOperation {
  look,
  lookIntensity,
  lookRemoved,
  light,
  curve,
  color,
  colorMix,
  effects,
  autoEnhance,
  resetGroup,
  resetAdjustments,
}

AdjustOperation operationForGroup(AdjustmentGroup group) => switch (group) {
  AdjustmentGroup.light => AdjustOperation.light,
  AdjustmentGroup.curve => AdjustOperation.curve,
  AdjustmentGroup.color => AdjustOperation.color,
  AdjustmentGroup.colorMix => AdjustOperation.colorMix,
  AdjustmentGroup.effects => AdjustOperation.effects,
};

/// A preset applied to the photo. The adjustments are a snapshot, so undo
/// stays exact even if a custom preset is later edited or deleted.
@immutable
class AppliedLook {
  const AppliedLook({
    required this.id,
    required this.adjustments,
    required this.intensity,
  });

  /// `preset:<PresetId name>` or `custom:<custom preset id>`.
  final String id;
  final Adjustments adjustments;

  /// Fraction of the look, 0–1.
  final double intensity;

  AppliedLook withIntensity(double value) => AppliedLook(
    id: id,
    adjustments: adjustments,
    intensity: value.isFinite ? value.clamp(0.0, 1.0) : intensity,
  );

  @override
  bool operator ==(Object other) =>
      other is AppliedLook &&
      other.id == id &&
      other.adjustments == adjustments &&
      other.intensity == intensity;

  @override
  int get hashCode => Object.hash(id, adjustments, intensity);
}

@immutable
class EditState {
  const EditState({
    this.geometry = ImageGeometry.identity,
    this.look,
    this._manual,
  });

  static const initial = EditState();

  final ImageGeometry geometry;
  final AppliedLook? look;
  final Adjustments? _manual;

  Adjustments get manual => _manual ?? Adjustments.neutral;

  RenderRecipe get recipe => RenderRecipe(
    look: look?.adjustments,
    intensity: look?.intensity ?? 1,
    manual: manual,
  );

  bool get hasAdjustments => look != null || !manual.isNeutral;

  EditState withGeometry(ImageGeometry value) =>
      EditState(geometry: value, look: look, manual: _manual);

  EditState withLook(AppliedLook? value) =>
      EditState(geometry: geometry, look: value, manual: _manual);

  EditState withManual(Adjustments value) =>
      EditState(geometry: geometry, look: look, manual: value);

  @override
  bool operator ==(Object other) =>
      other is EditState &&
      other.geometry == geometry &&
      other.look == look &&
      other.manual == manual;

  @override
  int get hashCode => Object.hash(geometry, look, manual);
}
