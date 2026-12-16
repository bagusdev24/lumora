import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/main.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/presets/custom_presets.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:material_ui/material_ui.dart';

import 'support/discovery_viewport.dart';
import 'support/fixture_picker.dart';
import 'support/guest_store.dart';
import 'support/project_env.dart';

PreferenceStore _store({String language = 'en', String theme = 'light'}) {
  String? data =
      '{"version":1,"language":"$language","theme":"$theme",'
      '"onboardingComplete":true}';
  return PreferenceStore(
    read: () async => data,
    write: (value) async => data = value,
  );
}

/// Lets real file IO and image decoding finish, then settles the UI.
Future<void> _settle(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 60 && until.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
  expect(until, findsWidgets);
}

/// Lets the real processing isolate finish renders and thumbnails, then
/// settles the UI once no progress animation is running.
Future<void> _settleEngine(WidgetTester tester, Finder until) async {
  final clock = Stopwatch()..start();
  while (clock.elapsed < const Duration(seconds: 45)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
    final busy = find
        .byWidgetPredicate(
          (w) => w is LinearProgressIndicator || w is CircularProgressIndicator,
        )
        .evaluate()
        .isNotEmpty;
    if (until.evaluate().isNotEmpty &&
        !busy &&
        !tester.binding.hasScheduledFrame) {
      break;
    }
  }
  await tester.pumpAndSettle();
  expect(until, findsWidgets);
}

/// Taps visible text, scrolling the active vertical list when needed.
Future<void> _tapText(
  WidgetTester tester,
  String text, {
  bool settle = true,
}) async {
  final finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  // Import progress animates until real file IO completes.
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

Future<void> _openImport(WidgetTester tester, {String label = 'Photo'}) async {
  final photo = find.text(label).first;
  await tester.ensureVisible(photo);
  await tester.pumpAndSettle();
  await tester.tap(photo);
  await tester.pumpAndSettle();
}

Future<void> _launch(
  WidgetTester tester,
  FixturePicker picker, {
  PreferenceStore? store,
  CustomPresetStore? presetStore,
  Future<ProjectEnvironment> Function()? projects,
}) async {
  await tester.pumpWidget(
    LumoraApp(
      store: store ?? returningGuestStore(),
      mediaPicker: picker,
      presetStore: presetStore,
      projectEnvironment: projects ?? TempProjects().environment,
      exportPlatform: const HostExportPlatform(),
    ),
  );
  await tester.pumpAndSettle();
  // Lets the project library finish loading.
  await _flushIO(tester);
}

Future<void> _importToWorkspace(
  WidgetTester tester,
  FixturePicker picker, {
  CustomPresetStore? presetStore,
  Future<ProjectEnvironment> Function()? projects,
}) async {
  await _launch(tester, picker, presetStore: presetStore, projects: projects);
  await _openImport(tester);
  await tester.tap(find.text('Photo gallery'));
  await _settle(tester, find.text('Open in workspace'));
  await tester.tap(find.text('Open in workspace'));
  await tester.pumpAndSettle();
}

/// Lets real file deletions started by disposal finish.
Future<void> _flushIO(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

Finder _tooltip(String message) => find.byTooltip(message);

bool _enabled(WidgetTester tester, String tooltip) =>
    tester
        .widget<IconButton>(
          find
              .ancestor(
                of: _tooltip(tooltip),
                matching: find.byType(IconButton),
              )
              .first,
        )
        .onPressed !=
    null;

void main() {
  testWidgets('startup sweeps abandoned session imports', (tester) async {
    final picker = FixturePicker('landscape.jpg');
    await _launch(tester, picker);
    expect(picker.cleanups, 1);
  });

  testWidgets('Photo Studio details show early access and an import action', (
    tester,
  ) async {
    await _launch(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Studios'));
    await tester.pumpAndSettle();
    expect(find.text('Early access: import and preview'), findsOneWidget);
    expect(find.text('In development'), findsWidgets);
    await tester.tap(find.text('Photo Studio'));
    await tester.pumpAndSettle();
    expect(find.text('Early access: import and preview'), findsOneWidget);
    final import = find.text('Import a photo');
    await tester.scrollUntilVisible(
      import,
      200,
      scrollable: discoveryViewport(),
    );
    await tester.tap(import);
    await tester.pumpAndSettle();
    expect(find.text('Bring in a photo'), findsOneWidget);
  });

  testWidgets('import source screen offers system pickers and privacy', (
    tester,
  ) async {
    await _launch(tester, FixturePicker('landscape.jpg'));
    await _openImport(tester);
    expect(find.text('Bring in a photo'), findsOneWidget);
    expect(find.textContaining('JPEG, PNG, or WebP up to 64 MB'), findsOne);
    expect(find.text('Photo gallery'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    expect(find.text('Stays on this device'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('preview shows only extracted metadata', (tester) async {
    final picker = FixturePicker('landscape.png');
    await _launch(tester, picker);
    await _openImport(tester);
    await tester.tap(find.text('Files'));
    await _settle(tester, find.text('Photo details'));
    expect(find.text('landscape.png'), findsOneWidget);
    expect(find.text('120 × 80 px'), findsOneWidget);
    expect(find.text('PNG'), findsOneWidget);
    expect(find.text('18.3 KB'), findsOneWidget);
    expect(find.text('Orientation'), findsNothing);
    expect(find.bySemanticsLabel('Imported photo: landscape.png'), findsOne);
    await tester.tap(_tooltip('Cancel'));
    await tester.pumpAndSettle();
    await _flushIO(tester);
    expect(picker.privateFiles, isEmpty);
    expect(find.text('Find your next look.'), findsOneWidget);
  });

  testWidgets('preview reports corrected camera orientation', (tester) async {
    await _launch(tester, FixturePicker('orientation_6.jpg'));
    await _openImport(tester);
    await tester.tap(find.text('Photo gallery'));
    await _settle(tester, find.text('Photo details'));
    expect(find.text('80 × 120 px'), findsOneWidget);
    expect(find.text('Corrected from camera metadata'), findsOneWidget);
  });

  testWidgets('replace swaps the photo and removes the previous copy', (
    tester,
  ) async {
    final picker = FixturePicker('landscape.jpg');
    await _launch(tester, picker);
    await _openImport(tester);
    await tester.tap(find.text('Photo gallery'));
    await _settle(tester, find.text('landscape.jpg'));
    picker.fixture = 'landscape.webp';
    await tester.tap(find.text('Replace photo'));
    await _settle(tester, find.text('landscape.webp'));
    await _flushIO(tester);
    expect(find.text('WebP'), findsOneWidget);
    expect(picker.privateFiles, hasLength(1));
    expect(picker.discarded, hasLength(1));
  });

  testWidgets('cancelled picking keeps the user on the source screen', (
    tester,
  ) async {
    await _launch(tester, FixturePicker(null));
    await _openImport(tester);
    await tester.tap(find.text('Photo gallery'));
    await _settle(tester, find.text('Import cancelled. Nothing was changed.'));
    expect(find.text('Bring in a photo'), findsOneWidget);
  });

  final errors = {
    'truncated.jpg': 'This photo looks damaged',
    'landscape.heic': "This format isn't supported yet",
    'dimension_bomb.png': 'This photo has too many pixels',
  };
  for (final MapEntry(key: fixture, value: title) in errors.entries) {
    testWidgets('$fixture shows a recoverable localized error', (tester) async {
      final picker = FixturePicker(fixture);
      await _launch(tester, picker);
      await _openImport(tester);
      await tester.tap(find.text('Photo gallery'));
      await _settle(tester, find.text(title));
      expect(find.text('Choose another photo'), findsOneWidget);
      picker.fixture = 'landscape.jpg';
      await tester.tap(find.text('Choose another photo'));
      await _settle(tester, find.text('Photo details'));
    });
  }

  testWidgets('native access failures map to localized guidance', (
    tester,
  ) async {
    final picker = FixturePicker(
      'landscape.jpg',
      error: MediaImportError.inaccessible,
    );
    await _launch(tester, picker);
    await _openImport(tester);
    await tester.tap(find.text('Files'));
    await _settle(tester, find.text("This photo isn't available"));
    expect(find.textContaining('content://'), findsNothing);
  });

  testWidgets('workspace starts clean with honest disabled actions', (
    tester,
  ) async {
    final picker = FixturePicker('landscape.jpg');
    await _importToWorkspace(tester, picker);
    expect(find.text('landscape.jpg'), findsOneWidget);
    expect(_enabled(tester, 'Nothing to undo'), isFalse);
    expect(_enabled(tester, 'Nothing to redo'), isFalse);
    // Phase 06: Export is available once the project library has loaded.
    expect(_enabled(tester, 'Export'), isTrue);
    expect(find.text('Not saved yet'), findsOneWidget);
    expect(find.text('Rotate 90°'), findsNothing);

    // Detail stays disabled with an explanation until it is verified.
    final detail = tester.getSemantics(find.bySemanticsLabel('Detail'));
    expect(
      detail.hint,
      'Sharpening and noise reduction arrive in a later update',
    );
    expect(detail.flagsCollection.isEnabled, isNot(true));
    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsNothing);

    // Light is a real tool now: its sliders start at neutral.
    final light = tester.getSemantics(find.bySemanticsLabel('Light'));
    expect(light.flagsCollection.isEnabled, Tristate.isTrue);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(find.text('Exposure'), findsOneWidget);
    expect(_enabled(tester, 'Nothing to undo'), isFalse);

    // Leaving without edits needs no confirmation and frees the copy.
    await tester.tap(_tooltip('Back'));
    await tester.pumpAndSettle();
    await _flushIO(tester);
    expect(find.text('Discard your edits?'), findsNothing);
    expect(picker.privateFiles, isEmpty);
  });

  testWidgets('geometry tools edit, undo, redo, and reset', (tester) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    expect(find.text('Result 120 × 80 px'), findsOneWidget);
    expect(_enabled(tester, 'Reset crop, rotation, and flip'), isFalse);

    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    expect(find.text('Result 80 × 80 px'), findsOneWidget);
    await tester.tap(_tooltip('Rotate 90°'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4:5'));
    await tester.pumpAndSettle();
    expect(find.text('Result 80 × 100 px'), findsOneWidget);
    await tester.tap(_tooltip('Flip horizontal'));
    await tester.tap(_tooltip('Flip vertical'));
    await tester.pumpAndSettle();

    await tester.tap(_tooltip('Undo Flip vertical'));
    await tester.pumpAndSettle();
    expect(_tooltip('Redo Flip vertical'), findsOneWidget);
    await tester.tap(_tooltip('Undo Flip horizontal'));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip('Undo Aspect ratio'));
    await tester.pumpAndSettle();
    expect(find.text('Result 80 × 80 px'), findsOneWidget);

    // A new edit clears the redo branch.
    await tester.tap(find.text('Free'));
    await tester.pumpAndSettle();
    expect(_enabled(tester, 'Nothing to redo'), isFalse);

    await tester.tap(_tooltip('Reset crop, rotation, and flip'));
    await tester.pumpAndSettle();
    expect(find.text('Result 120 × 80 px'), findsOneWidget);
    expect(_tooltip('Undo Reset'), findsOneWidget);
  });

  testWidgets('dragging the crop frame commits one history entry', (
    tester,
  ) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    final frame = find.bySemanticsLabel('Crop frame');
    final box = tester.getRect(frame);
    final gesture = await tester.startGesture(box.topLeft + const Offset(2, 2));
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(Offset(box.width / 20, box.height / 20));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Result 120 × 80 px'), findsNothing);
    await tester.tap(_tooltip('Undo Crop'));
    await tester.pumpAndSettle();
    expect(_enabled(tester, 'Nothing to undo'), isFalse);
    expect(find.text('Result 120 × 80 px'), findsOneWidget);
  });

  testWidgets('zoom controls change only the viewport', (tester) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(_tooltip('Actual size'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Zoom 100%'), findsOneWidget);
    await tester.tap(_tooltip('Fit to screen'));
    await tester.pumpAndSettle();
    expect(_enabled(tester, 'Nothing to undo'), isFalse);
  });

  testWidgets('pinch zoom and pan never create history entries', (
    tester,
  ) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    final canvas = tester.getCenter(
      find.bySemanticsLabel(RegExp('^Photo canvas')),
    );
    final first = await tester.startGesture(canvas - const Offset(20, 0));
    final second = await tester.startGesture(
      canvas + const Offset(20, 0),
      pointer: 2,
    );
    for (var i = 0; i < 5; i++) {
      await first.moveBy(const Offset(-20, 0));
      await second.moveBy(const Offset(20, 0));
      await tester.pump();
    }
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    final zoom = find.bySemanticsLabel(RegExp(r'^Zoom '));
    final label = tester.getSemantics(zoom).label;
    final percent = int.parse(label.replaceAll(RegExp(r'[^0-9]'), ''));
    // The pinch zoomed beyond the fitted scale and left history untouched.
    await tester.tap(_tooltip('Fit to screen'));
    await tester.pumpAndSettle();
    final fitPercent = int.parse(
      tester.getSemantics(zoom).label.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    expect(percent, greaterThan(fitPercent));
    expect(_enabled(tester, 'Nothing to undo'), isFalse);
  });

  // Phase 06: edits are saved to Projects on the way out. The discard dialog
  // remains only for when the project library is unavailable.
  testWidgets('leaving the workspace saves edits to Projects', (tester) async {
    final picker = FixturePicker('landscape.jpg');
    final projects = TempProjects();
    await _importToWorkspace(tester, picker, projects: projects.environment);
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip('Rotate 90°'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await settleIO(tester, find.text('Saved to Projects'));
    expect(find.text('Discard your edits?'), findsNothing);
    expect(projects.projectIds, hasLength(1));
    // The working copy moved into the project; the original is untouched.
    expect(picker.privateFiles, isEmpty);
    expect(picker.source.existsSync(), isTrue);

    await tester.tap(find.text('Projects').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('landscape'), findsWidgets);
  });

  testWidgets('Export saves the project, renders, and returns to editing', (
    tester,
  ) async {
    final picker = FixturePicker('landscape.png');
    final projects = TempProjects();
    await _importToWorkspace(tester, picker, projects: projects.environment);
    await tester.tap(_tooltip('Export'));
    await settleIO(tester, find.text('File name'));
    expect(projects.projectIds, hasLength(1));
    await tester.tap(find.text('PNG'));
    await tester.pumpAndSettle();
    final export = find.widgetWithText(FilledButton, 'Export');
    await tester.ensureVisible(export);
    await tester.tap(export);
    await settleIO(tester, find.text('Export ready'));
    expect(find.textContaining('120 × 80 px, PNG'), findsOneWidget);
    final more = find.text('Continue editing');
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Crop'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('an untouched import leaves without creating a project', (
    tester,
  ) async {
    final picker = FixturePicker('landscape.jpg');
    final projects = TempProjects();
    await _importToWorkspace(tester, picker, projects: projects.environment);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _flushIO(tester);
    expect(find.text('Saved to Projects'), findsNothing);
    expect(projects.projectIds, isEmpty);
    expect(picker.privateFiles, isEmpty);
  });

  testWidgets('without a project library, unsaved edits require confirmation', (
    tester,
  ) async {
    final picker = FixturePicker('landscape.jpg');
    await _importToWorkspace(
      tester,
      picker,
      projects: () async => throw const FileSystemException('unavailable'),
    );
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip('Rotate 90°'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard your edits?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Result 80 × 120 px'), findsOneWidget);
    expect(picker.privateFiles, hasLength(1));

    await tester.tap(_tooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await _flushIO(tester);
    expect(
      find.text('Edits discarded. Your original photo is unchanged.'),
      findsOneWidget,
    );
    expect(picker.privateFiles, isEmpty);
    expect(picker.source.existsSync(), isTrue);
  });

  testWidgets('full-screen preview hides chrome and Back restores it', (
    tester,
  ) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(_tooltip('Full-screen preview'));
    await tester.pumpAndSettle();
    expect(find.text('Crop'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Crop'), findsOneWidget);
  });

  testWidgets('tapping a preset applies it with undo and intensity', (
    tester,
  ) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Presets'));
    await _settleEngine(tester, find.bySemanticsLabel('Glacial Light'));
    expect(find.text('Apply preset'), findsNothing);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Original'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );

    await tester.ensureVisible(find.bySemanticsLabel('Glacial Light'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Glacial Light'));
    await _settleEngine(tester, find.text('Intensity'));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Glacial Light'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(_enabled(tester, 'Undo preset'), isTrue);

    await tester.tap(_tooltip('Undo preset'));
    await _settleEngine(tester, find.byTooltip('Nothing to undo'));
    expect(find.text('Intensity'), findsNothing);
    expect(_enabled(tester, 'Redo preset'), isTrue);
  });

  testWidgets('a typed exposure value commits one undoable step', (
    tester,
  ) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Light'));
    // Controls enable once the local engine has its working image.
    await _settleEngine(
      tester,
      find.byWidgetPredicate((w) => w is Slider && w.onChanged != null),
    );
    expect(_enabled(tester, 'Reset Exposure'), isFalse);

    final value = find.descendant(
      of: find.bySemanticsLabel(RegExp(r'^Set Exposure, ')),
      matching: find.byType(TextButton),
    );
    await tester.ensureVisible(value);
    await tester.pumpAndSettle();
    await tester.tap(value);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '9');
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    // Out-of-range input is refused instead of silently clamped.
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0.5');
    await tester.tap(find.text('Set'));
    await _settleEngine(tester, find.byTooltip('Undo light'));

    expect(find.bySemanticsLabel(RegExp(r'^Set Exposure, \+0\.50')), findsOne);
    expect(_enabled(tester, 'Reset Exposure'), isTrue);
    await tester.tap(_tooltip('Undo light'));
    await _settleEngine(tester, find.byTooltip('Nothing to undo'));
    expect(_enabled(tester, 'Reset Exposure'), isFalse);
  });

  testWidgets('compare shows the original while held and as a toggle', (
    tester,
  ) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Presets'));
    await _settleEngine(tester, find.bySemanticsLabel('Alpine Air'));
    await tester.ensureVisible(find.bySemanticsLabel('Alpine Air'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Alpine Air'));
    await _settleEngine(tester, find.byTooltip('Hold to see the original'));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byTooltip('Hold to see the original')),
    );
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('^Showing original')), findsOne);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Showing original')), findsNothing);

    // Screen readers toggle the comparison instead of holding.
    final handle = tester.ensureSemantics();
    tester.semantics.tap(find.semantics.byLabel('Hold to see the original'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Showing original')), findsOne);
    tester.semantics.tap(find.semantics.byLabel('Hold to see the original'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Showing original')), findsNothing);
    handle.dispose();

    await tester.tap(_tooltip('Before and after side by side'));
    await tester.pumpAndSettle();
    await _settleEngine(tester, find.text('Before'));
    expect(find.text('After'), findsOneWidget);
  });

  testWidgets('saving a custom preset stores only adjustments', (tester) async {
    final data = <String, String>{};
    final store = CustomPresetStore(
      read: (key) async => data[key],
      write: (key, value) async => data[key] = value,
    );
    await _importToWorkspace(
      tester,
      FixturePicker('landscape.jpg'),
      presetStore: store,
    );
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Presets'));
    await _settleEngine(tester, find.bySemanticsLabel('Alpine Air'));
    await tester.ensureVisible(find.bySemanticsLabel('Alpine Air'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Alpine Air'));
    await _settleEngine(tester, find.text('Intensity'));

    await tester.ensureVisible(find.text('Save as preset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save as preset'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Blue\u202e hour  ');
    await tester.tap(find.text('Save'));
    await _settleEngine(tester, find.text('Saved Blue hour'));

    final saved = data[CustomPresetStore.key]!;
    expect(saved, contains('"Blue hour"'));
    expect(saved, isNot(contains('landscape')));
    expect(saved, isNot(contains('crop')));
    expect(saved, isNot(contains('geometry')));

    await tester.tap(find.text('Yours'));
    await _settleEngine(tester, find.bySemanticsLabel('Blue hour'));
  });

  testWidgets('workspace meets accessibility guidelines', (tester) async {
    await _importToWorkspace(tester, FixturePicker('landscape.jpg'));
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    final crop = tester.getSemantics(find.bySemanticsLabel('Crop'));
    expect(crop.flagsCollection.isSelected, Tristate.isTrue);
  });

  for (final (language, theme, shortcut, gallery, open, crop) in [
    ('id', 'dark', 'Foto', 'Galeri foto', 'Buka di ruang kerja', 'Potong'),
    ('en', 'dark', 'Photo', 'Photo gallery', 'Open in workspace', 'Crop'),
  ]) {
    testWidgets('workspace renders in $language with the $theme theme', (
      tester,
    ) async {
      await _launch(
        tester,
        FixturePicker('landscape.jpg'),
        store: _store(language: language, theme: theme),
      );
      await _openImport(tester, label: shortcut);
      await _tapText(tester, gallery, settle: false);
      await _settle(tester, find.text(open));
      await _tapText(tester, open);
      await tester.tap(find.text(crop));
      await tester.pumpAndSettle();
      expect(find.text(language == 'id' ? 'Asli' : 'Original'), findsOne);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [
    Size(320, 640),
    Size(360, 740),
    Size(393, 852),
    Size(412, 915),
    Size(480, 800),
    Size(600, 960),
    Size(840, 1200),
    Size(740, 360),
  ]) {
    testWidgets('workspace adapts at ${size.width.toInt()}dp with 200% text', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size * 3
        ..devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final picker = FixturePicker('landscape.jpg');
      await tester.pumpWidget(
        LumoraApp(store: returningGuestStore(), mediaPicker: picker),
      );
      await tester.pumpAndSettle();
      await _flushIO(tester);
      await _tapText(tester, 'Photo');
      await _tapText(tester, 'Photo gallery', settle: false);
      await _settle(tester, find.text('Photo details'));
      await _tapText(tester, 'Open in workspace');
      final crop = find.text('Crop');
      await tester.ensureVisible(crop);
      await tester.pumpAndSettle();
      await tester.tap(crop);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final rotate = find.byTooltip('Rotate 90°');
      if (rotate.evaluate().isEmpty) {
        // Short landscape windows scroll the side tool panel.
        await tester.scrollUntilVisible(
          rotate,
          100,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .last,
        );
      }
      expect(rotate, findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });
  }
}
