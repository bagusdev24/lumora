import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_assets.dart';
import 'package:lumora/design/design_canvas.dart';
import 'package:lumora/design/design_export.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/export/export_result_screen.dart';
import 'package:lumora/main.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixture_picker.dart';
import 'support/guest_store.dart';
import 'support/project_env.dart';

Future<void> settle(WidgetTester tester, Finder until) async {
  final clock = Stopwatch()..start();
  while (clock.elapsed < const Duration(seconds: 45)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    final busy = find
        .byWidgetPredicate(
          (w) => w is LinearProgressIndicator || w is CircularProgressIndicator,
        )
        .evaluate()
        .isNotEmpty;
    if (until.evaluate().isNotEmpty && !busy) break;
  }
  await tester.pump(const Duration(milliseconds: 400));
  expect(until, findsWidgets);
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.tap(finder.first);
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final (studio, fixture) in [
    ('Photo', 'landscape.png'),
    ('Product', 'product_alpha.png'),
  ]) {
    testWidgets('$studio result becomes a design that outlives its project', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final projects = TempProjects();
      await tester.pumpWidget(
        LumoraApp(
          store: returningGuestStore(),
          mediaPicker: FixturePicker(fixture),
          projectEnvironment: projects.environment,
          exportPlatform: const HostExportPlatform(),
        ),
      );
      await settle(tester, find.text(studio));
      await tap(tester, find.text(studio));
      await settle(tester, find.text('Photo gallery'));
      await tap(tester, find.text('Photo gallery'));
      await settle(tester, find.text('Open in workspace'));
      await tap(tester, find.text('Open in workspace'));
      await settle(tester, find.byTooltip('Export'));
      await tap(tester, find.byTooltip('Export'));
      final export = find.widgetWithText(FilledButton, 'Export');
      await settle(tester, export);
      // The host encoder writes PNG only; Photo may default to JPEG.
      if (find.text('PNG').evaluate().isNotEmpty) {
        await tap(tester, find.text('PNG'));
      }
      await tap(tester, export);
      await settle(tester, find.byType(ExportResultScreen));
      final sourceId = projects.projectIds.single;

      await tap(tester, find.text('Use in a Social design'));
      await settle(tester, find.byType(DesignCanvas));
      await tap(tester, find.byTooltip('Save'));
      await settle(tester, find.text('Saved to Projects'));

      await tester.runAsync(() async {
        final store = ProjectStore(projects.projectsRoot);
        final exported = projects.exportsDir
            .listSync()
            .whereType<File>()
            .single
            .readAsBytesSync();
        await store.delete(sourceId);
        for (final file in projects.exportsDir.listSync().whereType<File>()) {
          file.deleteSync();
        }
        final id = (await store.loadAll()).projects.single.id;
        final social = await store.read(id);
        expect(social.studio, ProjectStudio.social);
        final asset = social.design!.layers.single.asset!;
        final vault = AssetVault(store.projectDir(id));
        // The design owns a byte-identical copy of the exported image.
        expect(vault.file(asset).readAsBytesSync(), exported);
        final image = await vault.decode(asset);
        expect(image.width, greaterThan(0));
        image.dispose();
        final result = await exportDesign(
          DesignRenderer(social.design!, null, const {}),
          store.sourceFile(social.id),
          projects.exportsDir,
          const HostExportPlatform(),
          vault: vault,
        );
        expect((result.width, result.height), (1080, 1080));
      });
      expect(tester.takeException(), isNull);
    });
  }
}
