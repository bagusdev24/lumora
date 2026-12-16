import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_import.dart';
import 'package:lumora/studios/studio_registry.dart';
import 'package:lumora/workspace/edit_history.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/workspace/edit_state.dart';
import 'package:lumora/workspace/editor_session.dart';
import 'package:lumora/workspace/image_geometry.dart';

import 'support/fixture_picker.dart';

Future<(EditorSession, FixturePicker)> _session(WidgetTester tester) async {
  final picker = FixturePicker('landscape.jpg');
  final media = await tester.runAsync(
    () => MediaImporter(picker).importImage(MediaSource.photoPicker),
  );
  return (
    EditorSession(media: media!, profile: WorkspaceProfile.photo),
    picker,
  );
}

void main() {
  testWidgets('initializes from the imported media with no edits', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    expect(session.sourceSize, const Size(120, 80));
    expect(session.geometry, ImageGeometry.identity);
    expect(session.hasUnsavedChanges, isFalse);
    expect(session.canUndo, isFalse);
    expect(session.canRedo, isFalse);
    expect(session.activeTool, isNull);
    expect(session.name, 'landscape.jpg');
    await tester.runAsync(session.close);
  });

  testWidgets('Photo Studio exposes only implemented tools', (tester) async {
    const profile = WorkspaceProfile.photo;
    expect(profile.studio, StudioId.photo);
    expect(profile.tools, EditorTool.values);
    for (final tool in [
      EditorTool.presets,
      EditorTool.light,
      EditorTool.color,
      EditorTool.effects,
      EditorTool.crop,
    ]) {
      expect(profile.isAvailable(tool), isTrue);
    }
    // Sharpening and noise reduction are deferred (see KNOWN_ISSUES.md).
    expect(profile.isAvailable(EditorTool.detail), isFalse);
    expect(profile.canApplyPresets, isTrue);
    // Phase 06 enables export with project saving.
    expect(profile.canExport, isTrue);
  });

  testWidgets('unavailable tools cannot be selected', (tester) async {
    final (session, _) = await _session(tester);
    session.selectTool(EditorTool.detail);
    expect(session.activeTool, isNull);
    session.selectTool(EditorTool.crop);
    expect(session.activeTool, EditorTool.crop);
    session.selectTool(EditorTool.crop);
    expect(session.activeTool, isNull);
    await tester.runAsync(session.close);
  });

  testWidgets('geometry edits mark the session dirty and are undoable', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    var notifications = 0;
    session.addListener(() => notifications++);
    session.rotate();
    session.setAspect(CropAspect.square);
    session.flipHorizontal();
    expect(session.hasUnsavedChanges, isTrue);
    expect(session.undoOperation, GeometryOperation.flipHorizontal);
    expect(notifications, 3);

    session.undo();
    session.undo();
    session.undo();
    expect(session.geometry, ImageGeometry.identity);
    expect(session.hasUnsavedChanges, isFalse);
    session.redo();
    expect(session.geometry, ImageGeometry.identity.rotateClockwise());
    await tester.runAsync(session.close);
  });

  testWidgets('crop commits once per interaction', (tester) async {
    final (session, _) = await _session(tester);
    session.commitCrop(const Rect.fromLTRB(0.1, 0.1, 0.9, 0.9));
    expect(session.undoOperation, GeometryOperation.crop);
    session.undo();
    expect(session.canUndo, isFalse);
    expect(session.canRedo, isTrue);
    await tester.runAsync(session.close);
  });

  testWidgets('reset is disabled without edits and undoable after', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    expect(session.canReset, isFalse);
    session.flipVertical();
    expect(session.canReset, isTrue);
    session.reset();
    expect(session.geometry, ImageGeometry.identity);
    expect(session.hasUnsavedChanges, isFalse);
    expect(session.undoOperation, GeometryOperation.reset);
    session.undo();
    expect(session.hasUnsavedChanges, isTrue);
    await tester.runAsync(session.close);
  });

  testWidgets('closing releases the preview and the private copy', (
    tester,
  ) async {
    final (session, picker) = await _session(tester);
    expect(picker.privateFiles, hasLength(1));
    await tester.runAsync(session.close);
    expect(session.media.isReleased, isTrue);
    expect(picker.privateFiles, isEmpty);
    expect(picker.source.existsSync(), isTrue);
  });

  testWidgets('slider drags preview without history and commit once', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    for (final v in [10.0, 20.0, 30.0]) {
      session.setAdjustment(Adjustment.contrast, v, commit: false);
    }
    expect(session.state.manual[Adjustment.contrast], 30);
    expect(session.canUndo, isFalse);
    session.commitDraft(AdjustOperation.light);
    expect(session.canUndo, isTrue);
    expect(session.undoOperation, AdjustOperation.light);
    session.undo();
    expect(session.state.manual[Adjustment.contrast], 0);
    expect(session.canUndo, isFalse);
    await tester.runAsync(session.close);
  });

  testWidgets('undo and redo restore mixed geometry and color edits', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    final look = AppliedLook(
      id: 'preset:glacialLight',
      adjustments: Adjustments.neutral.withValue(Adjustment.exposure, 1),
      intensity: 0.8,
    );
    session.rotate();
    session.applyLook(look);
    session.setAdjustment(Adjustment.saturation, 25);
    session.flipHorizontal();
    session.setLookIntensity(0.4);
    final full = session.state;
    expect(full.geometry.quarterTurns, 1);
    expect(full.geometry.flipHorizontal, isTrue);
    expect(full.look!.intensity, 0.4);
    expect(full.manual[Adjustment.saturation], 25);
    expect(
      session.recipe.scalars[Adjustment.exposure.index],
      closeTo(0.4, 1e-9),
    );

    for (var i = 0; i < 5; i++) {
      session.undo();
    }
    expect(session.state, EditState.initial);
    expect(session.hasUnsavedChanges, isFalse);
    for (var i = 0; i < 5; i++) {
      session.redo();
    }
    expect(session.state, full);
    await tester.runAsync(session.close);
  });

  testWidgets('switching or removing a look keeps manual edits', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    session.setAdjustment(Adjustment.vibrance, 15);
    session.applyLook(
      AppliedLook(
        id: 'preset:alpineAir',
        adjustments: Adjustments.neutral.withValue(Adjustment.contrast, 20),
        intensity: 1,
      ),
    );
    session.applyLook(
      AppliedLook(
        id: 'preset:amberTerrace',
        adjustments: Adjustments.neutral.withValue(Adjustment.temperature, 30),
        intensity: 0.8,
      ),
    );
    expect(session.state.look!.id, 'preset:amberTerrace');
    expect(session.state.manual[Adjustment.vibrance], 15);
    session.applyLook(null);
    expect(session.state.look, isNull);
    expect(session.state.manual[Adjustment.vibrance], 15);
    expect(session.undoOperation, AdjustOperation.lookRemoved);
    await tester.runAsync(session.close);
  });

  testWidgets('reset actions affect only their scope', (tester) async {
    final (session, _) = await _session(tester);
    session.rotate();
    session.setAdjustment(Adjustment.exposure, 0.5);
    session.setAdjustment(Adjustment.tint, 12);
    session.resetGroup(AdjustmentGroup.light);
    expect(session.state.manual[Adjustment.exposure], 0);
    expect(session.state.manual[Adjustment.tint], 12);
    expect(session.state.geometry.quarterTurns, 1);
    session.resetAdjustments();
    expect(session.state.manual.isNeutral, isTrue);
    expect(session.state.geometry.quarterTurns, 1);
    expect(session.canResetAdjustments, isFalse);
    session.reset();
    expect(session.state, EditState.initial);
    await tester.runAsync(session.close);
  });

  testWidgets('auto enhance replaces only light and color values', (
    tester,
  ) async {
    final (session, _) = await _session(tester);
    session.setAdjustment(Adjustment.vignette, -30);
    session.setAdjustment(Adjustment.contrast, 50);
    session.applyAutoEnhance(
      Adjustments.neutral.withValue(Adjustment.exposure, 0.3),
    );
    expect(session.state.manual[Adjustment.exposure], 0.3);
    expect(session.state.manual[Adjustment.contrast], 0);
    expect(session.state.manual[Adjustment.vignette], -30);
    expect(session.undoOperation, AdjustOperation.autoEnhance);
    await tester.runAsync(session.close);
  });
}
