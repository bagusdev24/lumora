import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_canvas.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/export/export_result_screen.dart';
import 'package:lumora/l10n/generated/app_localizations.dart';
import 'package:lumora/main.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixture_picker.dart';
import 'support/guest_store.dart';
import 'support/project_env.dart';

/// Lets real IO and the render isolates finish, then settles the UI.
Future<void> _settle(
  WidgetTester tester,
  Finder until, {
  Duration timeout = const Duration(seconds: 45),
}) async {
  final clock = Stopwatch()..start();
  while (clock.elapsed < timeout) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 30));
    final busy = find
        .byWidgetPredicate(
          (w) => w is LinearProgressIndicator || w is CircularProgressIndicator,
        )
        .evaluate()
        .isNotEmpty;
    if (until.evaluate().isNotEmpty && !busy) break;
  }
  await tester.pump(const Duration(milliseconds: 300));
  expect(until, findsWidgets);
}

/// Advances frames for [milliseconds] of animation time.
Future<void> _frames(WidgetTester tester, [int milliseconds = 600]) async {
  for (var t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
  }
  await tester.ensureVisible(finder.first);
  await _frames(tester);
  await tester.tap(finder.first);
  await _frames(tester);
}

Map<String, Object?> _manifest(TempProjects projects) {
  final id = projects.projectIds.single;
  return jsonDecode(
    File('${projects.projectsRoot.path}/$id/project.json').readAsStringSync(),
  ) as Map<String, Object?>;
}

void main() {
  for (final story in [false, true]) {
    testWidgets(
      'Social imports, edits and exports ${story ? 'story' : 'post'} offline',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final projects = TempProjects();
        await tester.pumpWidget(
          LumoraApp(
            store: returningGuestStore(),
            mediaPicker: FixturePicker('product_alpha.png'),
            projectEnvironment: projects.environment,
            exportPlatform: const HostExportPlatform(),
          ),
        );
        await _settle(tester, find.text('Social'));
        await _tapText(tester, 'Social');
        await _tapText(tester, 'Photo gallery');
        await _settle(tester, find.text('Open in workspace'));
        await _tapText(tester, 'Open in workspace');
        expect(find.text('Add text'), findsOneWidget);
        if (story) {
          await tester.tap(find.text('Canvas size'));
          await _frames(tester);
          await _tapText(tester, 'Instagram Story');
        }
        await tester.tap(find.text('Add text'));
        await _frames(tester);
        await tester.enterText(find.byType(TextField), 'Winter');
        await _tapText(tester, 'Save');
        if (story) {
          await _tapText(tester, 'Brand Kit');
          await _settle(tester, find.text('New brand'));
          await _tapText(tester, 'New brand');
          await tester.enterText(find.byType(TextField).first, 'North');
          await _tapText(tester, 'Save');
          await _settle(tester, find.text('Apply style'));
          await _tapText(tester, 'Apply style');
          await tester.drag(find.byType(DesignCanvas), const Offset(0, -90));
          await _frames(tester);
          await tester.tap(find.byTooltip('Undo'));
          await _frames(tester);
          await tester.tap(find.byTooltip('Redo'));
          await _frames(tester);
        }
        await tester.tap(find.byTooltip('Export'));
        await _settle(tester, find.text('Export image'));
        await _tapText(tester, 'Export image');
        await _settle(tester, find.byType(ExportResultScreen));
        final data = _manifest(projects);
        expect(data['studio'], 'social');
        expect(data['exports'], hasLength(1));
        expect(
          ((data['design'] as Map)['layers'] as List).last['text'],
          'Winter',
        );
        if (story) {
          final design = data['design'] as Map;
          expect(design['background'], 0xff0a1f44);
          expect((design['layers'] as List).last['y'], lessThan(.5));
          expect((design['layers'] as List).last['color'], 0xffeaf6ff);
          await tester.runAsync(() async {
            final store = ProjectStore(projects.projectsRoot);
            final listed = (await store.loadAll()).projects.single;
            final original = await store.read(listed.id);
            expect(original.design!.layers.last.text, 'Winter');
            final copy = await store.duplicate(listed, 'Independent');
            final duplicate = await store.read(copy.id);
            expect(duplicate.design!.toJson(), original.design!.toJson());
            expect((await store.loadAll()).projects, hasLength(2));
          });
        }
        final file = projects.exportsDir.listSync().whereType<File>().single;
        await tester.runAsync(() async {
          final codec = await ui.instantiateImageCodec(
            await file.readAsBytes(),
          );
          final image = (await codec.getNextFrame()).image;
          expect(image.width, 1080);
          expect(image.height, story ? 1920 : 1080);
          image.dispose();
          codec.dispose();
        });
      },
    );
  }

  for (final size in [
    const Size(320, 520),
    const Size(740, 360),
    const Size(840, 1180),
  ]) {
    testWidgets('Indonesian dark editor at $size and 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      final copy = lookupAppLocalizations(const Locale('id'));
      await tester.pumpWidget(
        LumoraApp(
          store: PreferenceStore(
            read: () async => '{"version":1,"language":"id","theme":"dark","onboardingComplete":true}',
            write: (_) async {},
          ),
          mediaPicker: FixturePicker('landscape.jpg'),
          projectEnvironment: TempProjects().environment,
          exportPlatform: const HostExportPlatform(),
        ),
      );
      await _settle(tester, find.text(copy.socialShortcut));
      await _tapText(tester, copy.socialShortcut);
      await _tapText(tester, copy.importGallery);
      await _settle(tester, find.text(copy.openWorkspace));
      await _tapText(tester, copy.openWorkspace);
      await _settle(tester, find.byType(DesignCanvas));
      expect(tester.getSize(find.byType(DesignCanvas)).height, greaterThan(72));
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }
}
