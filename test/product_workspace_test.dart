import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/export/export_result_screen.dart';
import 'package:lumora/main.dart';
import 'package:lumora/product/product_canvas.dart';
import 'package:lumora/product/product_export_screen.dart';
import 'package:lumora/product/product_mask_store.dart';
import 'package:lumora/product/product_workspace_screen.dart';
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

/// Waits real time, for debounced saves.
Future<void> _wait(WidgetTester tester, int milliseconds) async {
  await tester.runAsync(
    () => Future<void>.delayed(Duration(milliseconds: milliseconds)),
  );
  await tester.pump();
}

/// Advances frames for [milliseconds] of animation time.
Future<void> _frames(WidgetTester tester, [int milliseconds = 600]) async {
  for (var t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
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
  testWidgets('the manual product workflow works offline end to end', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final picker = FixturePicker('product_alpha.png');
    final projects = TempProjects();
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        mediaPicker: picker,
        projectEnvironment: projects.environment,
        exportPlatform: const HostExportPlatform(),
      ),
    );
    await _settle(tester, find.text('Product'));

    // Import through Product Studio's own entry.
    await _tapText(tester, 'Product');
    await _tapText(tester, 'Photo gallery');
    await _settle(tester, find.text('Open in workspace'));
    await _tapText(tester, 'Open in workspace');
    await _settle(tester, find.byType(ProductMaskCanvas));

    // Honest capability state: manual editing only, AI unavailable.
    expect(find.text('Automatic background removal'), findsOneWidget);
    expect(
      find.textContaining('Not available in this version'),
      findsOneWidget,
    );
    expect(find.textContaining('already has transparency'), findsOneWidget);
    expect(find.textContaining('AI'), findsNothing);

    // One brush stroke across the product creates the project.
    final canvas = tester.getRect(find.byType(ProductMaskCanvas));
    await tester.dragFrom(
      canvas.center - const Offset(60, 0),
      const Offset(120, 0),
    );
    await tester.pump();
    await _wait(tester, 1200);
    await _settle(tester, find.text('Saved'));
    var manifest = _manifest(projects);
    expect(manifest['studio'], 'product');
    final id = projects.projectIds.single;
    final maskFile = ((manifest['product'] as Map)['mask'] as Map)['file'];
    final mask = await tester.runAsync(
      () =>
          ProductMaskStore(projects.projectsRoot)
              .readDocument(id, maskFile! as String),
    );
    expect(mask!.activeStrokes, hasLength(1));
    final stroke = mask.activeStrokes.single;
    expect(stroke.points.first.y, closeTo(0.5, 0.1));
    expect(stroke.points.last.x, greaterThan(stroke.points.first.x));

    // A solid background and a template, both through the real panels.
    await _tapText(tester, 'Background');
    await _tapText(tester, 'Color');
    await _tapText(tester, 'Templates');
    await _settle(tester, find.text('Luxury Noir'));
    await _tapText(tester, 'Luxury Noir');
    await _wait(tester, 1200);
    await _settle(tester, find.text('Saved'));
    manifest = _manifest(projects);
    final edit = (manifest['product'] as Map)['edit'] as Map;
    expect((edit['template'] as Map)['id'], 'product.luxury_noir');
    expect(edit['canvasHeight'], 1350);

    // Export a transparent-capable PNG through the shared export path.
    await tester.tap(find.byTooltip('Export'));
    await _settle(tester, find.byType(ProductExportScreen));
    await _settle(tester, find.widgetWithText(FilledButton, 'Export'));

    // The preview is rendered from the saved state with the export's render
    // contract, sharper than the 512 px library thumbnail.
    final rendered = find.byWidgetPredicate(
      (w) => w is RawImage && (w.image?.height ?? 0) > 512,
    );
    await _settle(tester, rendered);
    final preview = tester.widget<RawImage>(rendered.first).image!;
    expect(preview.width / preview.height, closeTo(1080 / 1350, 0.01));
    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await _settle(tester, find.byType(ExportResultScreen));
    final exported = projects.exportsDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'))
        .toList();
    expect(exported, hasLength(1));
    expect(
      ((_manifest(projects)['exports'] as List).single as Map)['height'],
      1350,
    );
  });

  testWidgets('a reopened product project restores its composition', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final picker = FixturePicker('landscape.jpg');
    final projects = TempProjects();
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        mediaPicker: picker,
        projectEnvironment: projects.environment,
        exportPlatform: const HostExportPlatform(),
      ),
    );
    await _settle(tester, find.text('Product'));
    await _tapText(tester, 'Product');
    await _tapText(tester, 'Photo gallery');
    await _settle(tester, find.text('Open in workspace'));
    await _tapText(tester, 'Open in workspace');
    await _settle(tester, find.byType(ProductMaskCanvas));
    // An opaque photo starts fully visible, without the transparency note.
    expect(find.textContaining('already has transparency'), findsNothing);
    await _tapText(tester, 'Shadow');
    await tester.drag(find.byType(Slider).first, const Offset(200, 0));
    await tester.pump();
    await _wait(tester, 1200);
    await _settle(tester, find.text('Saved'));
    await tester.tap(find.byTooltip('Back'));
    await _settle(tester, find.text('Saved to Projects'));
    expect(find.byType(ProductWorkspaceScreen), findsNothing);
    final saved = (_manifest(projects)['product'] as Map)['edit'] as Map;
    expect((saved['shadow'] as Map)['opacity'], greaterThan(0));

    await _tapText(tester, 'Projects');
    await _settle(tester, find.text('landscape'));
    await _tapText(tester, 'landscape');
    await _settle(tester, find.byType(ProductWorkspaceScreen));
    await _settle(tester, find.byType(ProductMaskCanvas));
    await _tapText(tester, 'Shadow');
    final slider = tester.widget<Slider>(find.byType(Slider).first);
    expect(slider.value, greaterThan(0));
  });
}
