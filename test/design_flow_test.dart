import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_canvas.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_template_screen.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/workspace/edit_state.dart';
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
    await tester.pump(const Duration(milliseconds: 100));
    if (until.evaluate().isNotEmpty &&
        find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 400));
  expect(until, findsWidgets);
}

Future<void> tap(WidgetTester tester, Finder finder) async {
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
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(finder.first);
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<TempProjects> openStudio(WidgetTester tester, {Size? size}) async {
  tester.view.physicalSize = size ?? const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final projects = TempProjects();
  await tester.pumpWidget(
    LumoraApp(
      store: returningGuestStore(),
      mediaPicker: FixturePicker('landscape.jpg'),
      projectEnvironment: projects.environment,
      exportPlatform: const HostExportPlatform(),
    ),
  );
  await settle(tester, find.text('Social'));
  await tap(tester, find.text('Social'));
  return projects;
}

Map<String, Object?> manifest(TempProjects p) => jsonDecode(
  File('${p.projectsRoot.path}/${p.projectIds.single}/project.json')
      .readAsStringSync(),
) as Map<String, Object?>;

void main() {
  testWidgets('blank canvas autosaves shapes, layer lock and reopens', (
    tester,
  ) async {
    final projects = await openStudio(tester);
    await tap(tester, find.text('Blank canvas'));
    await settle(tester, find.byType(DesignCanvas));
    expect(projects.projectIds, isEmpty);
    await tap(tester, find.text('Elements'));
    await tap(tester, find.text('Ellipse'));
    // Autosave creates the project without pressing Save.
    await tester.pump(const Duration(seconds: 2));
    await settle(tester, find.byIcon(Icons.save_outlined));
    var design = manifest(projects)['design'] as Map;
    expect((design['layers'] as List).single['shape'], 'ellipse');
    expect(manifest(projects)['schemaVersion'], 4);

    await tap(tester, find.text('Layers'));
    await tap(tester, find.byTooltip('Lock layer'));
    await tester.tapAt(const Offset(200, 20));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Style'), findsNothing);
    await settle(tester, find.byIcon(Icons.save_outlined));
    design = manifest(projects)['design'] as Map;
    expect((design['layers'] as List).single['locked'], isTrue);

    final project = await tester.runAsync(() async {
      final store = ProjectStore(projects.projectsRoot);
      // The library keeps an outline; the page is read when it opens.
      final listed = (await store.loadAll()).projects.single;
      expect(listed.design, isNull);
      expect(listed.outline!.layers, 1);
      return store.read(listed.id);
    });
    expect(project!.studio, ProjectStudio.social);
    expect(project.design!.layers.single.locked, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an untouched blank design leaves nothing behind', (
    tester,
  ) async {
    final projects = await openStudio(tester);
    await tap(tester, find.text('Blank canvas'));
    await settle(tester, find.byType(DesignCanvas));
    await tester.binding.handlePopRoute();
    await settle(tester, find.text('Blank canvas'));
    expect(projects.projectIds, isEmpty);
    expect(
      projects.exportsDir.existsSync()
          ? projects.exportsDir.listSync()
          : const [],
      isEmpty,
    );
  });

  testWidgets('a template is found by search and opens as editable layers', (
    tester,
  ) async {
    final projects = await openStudio(tester);
    await tap(tester, find.text('Start from a template'));
    await settle(tester, find.byType(TemplateScreen));
    await tester.enterText(find.byType(TextField), 'quote');
    await tester.pump();
    expect(find.byType(TemplatePreview), findsOneWidget);
    await tap(tester, find.byType(TemplatePreview));
    await tap(tester, find.text('Use this template'));
    await settle(tester, find.byType(DesignCanvas));
    await tap(tester, find.byTooltip('Save'));
    await settle(tester, find.text('Saved to Projects'));
    final design = manifest(projects)['design'] as Map;
    expect(design['template'], 'quote@1');
    expect(
      DesignDocument.fromJson(design).layers.map((l) => l.kind),
      contains(LayerKind.text),
    );
  });

  testWidgets('tablet shows the layer panel beside the canvas', (tester) async {
    await openStudio(tester, size: const Size(1180, 820));
    await tap(tester, find.text('Blank canvas'));
    await settle(tester, find.byType(DesignCanvas));
    expect(find.text('No layers yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'legacy social manifests stay schema 3 and duplicates stay apart',
    () async {
      final projects = TempProjects();
      final store = ProjectStore(projects.projectsRoot);
      projects.root.createSync(recursive: true);
      final source = await File('test/fixtures/media/landscape.jpg')
          .copy('${projects.root.path}/in.media');
      final created = await store.create(
        sourceFile: source,
        source: const ProjectSource(
          format: ImageFormat.jpeg,
          width: 640,
          height: 480,
          byteSize: 1,
        ),
        title: 'Legacy',
        edit: EditState.initial,
        design: DesignDocument.post(),
      );
      final json = created.toJson();
      expect(json['schemaVersion'], 3);
      ((json['design'] as Map)['layers'] as List).first.remove('id');
      expect(
        Project.fromJson(jsonDecode(jsonEncode(json))).design!.layers.single.id,
        isNotEmpty,
      );
      final copy = await store.read(
        (await store.duplicate(created, 'Copy')).id,
      );
      await store.save(
        copy.copyWith(design: copy.design!.copyWith(transparent: true)),
      );
      expect((await store.read(created.id)).design!.transparent, isFalse);
    },
  );
}
