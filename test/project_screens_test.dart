import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/main.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixture_picker.dart';
import 'support/project_env.dart';

PreferenceStore _store({String language = 'en'}) {
  String? data =
      '{"version":1,"language":"$language","onboardingComplete":true}';
  return PreferenceStore(
    read: () async => data,
    write: (value) async => data = value,
  );
}

final _fixture = File('test/fixtures/media/landscape.png');

/// A synthetic gradient photo of the given size, encoded as PNG.
Future<List<int>> _gradientPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final rect = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  ui.Canvas(recorder).drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, const [
        Color(0xFF1579E6),
        Color(0xFFF59E0B),
      ]),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Reports a fixed export memory budget.
class _Budget extends DeviceResources {
  const _Budget(this.budget) : super(availableMemory: null, freeStorage: null);
  final int budget;

  @override
  int get memoryBudget => budget;
}

class _TightMemoryPlatform extends HostExportPlatform {
  const _TightMemoryPlatform(this.budget);
  final int budget;

  @override
  Future<DeviceResources> resources() async => _Budget(budget);
}

/// Seeds a real project whose private source is a copy of the PNG fixture.
Future<Project> _seed(
  WidgetTester tester,
  TempProjects projects, {
  String title = 'Glacier lake',
  bool editing = false,
  DateTime? now,
  (int, int)? generated,
}) async {
  late Project project;
  await tester.runAsync(() async {
    final store = ProjectStore(projects.projectsRoot);
    final path =
        '${projects.root.path}/seed-${DateTime.now().microsecondsSinceEpoch}';
    final copy = generated == null
        ? await _fixture.copy(path)
        : await File(path)
              .writeAsBytes(await _gradientPng(generated.$1, generated.$2));
    project = await store.create(
      sourceFile: copy,
      source: ProjectSource(
        format: ImageFormat.png,
        byteSize: await copy.length(),
        width: generated?.$1 ?? 120,
        height: generated?.$2 ?? 80,
      ),
      title: title,
      edit: EditState(
        manual: Adjustments.neutral.withValue(Adjustment.exposure, 20),
      ),
      now: now,
    );
    if (editing) await store.markEditing(project.id, editing: true);
  });
  return project;
}

Future<void> _launch(
  WidgetTester tester,
  TempProjects projects, {
  String language = 'en',
  ExportPlatform platform = const HostExportPlatform(),
}) async {
  await tester.pumpWidget(
    LumoraApp(
      store: _store(language: language),
      mediaPicker: FixturePicker('landscape.png'),
      projectEnvironment: projects.environment,
      exportPlatform: platform,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openProjectsTab(WidgetTester tester, Finder until) async {
  await tester.tap(find.text('Projects').last);
  await tester.pumpAndSettle();
  await settleIO(tester, until);
}

Future<void> _openActions(WidgetTester tester, String title) async {
  final more = find.byTooltip('More actions for $title');
  await tester.ensureVisible(more.first);
  await tester.pumpAndSettle();
  await tester.tap(more.first);
  await tester.pumpAndSettle();
}

Map<String, Object?> _manifest(TempProjects projects, String id) => jsonDecode(
  File('${projects.projectsRoot.path}/$id/project.json').readAsStringSync(),
) as Map<String, Object?>;

void main() {
  testWidgets('library searches, sorts, and switches to a list', (
    tester,
  ) async {
    final projects = TempProjects();
    await _seed(
      tester,
      projects,
      title: 'Alpine dawn',
      now: DateTime.utc(2026, 1, 2),
    );
    await _seed(tester, projects, title: 'Zebra crossing');
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Zebra crossing'));
    expect(find.text('Alpine dawn'), findsOneWidget);

    // Last edited first by default.
    final zebra = tester.getTopLeft(find.text('Zebra crossing'));
    final alpine = tester.getTopLeft(find.text('Alpine dawn'));
    expect(zebra.dy < alpine.dy || zebra.dx < alpine.dx, isTrue);

    await tester.tap(find.text('Sort: Last edited'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name').last);
    await tester.pumpAndSettle();
    final a = tester.getTopLeft(find.text('Alpine dawn'));
    final z = tester.getTopLeft(find.text('Zebra crossing'));
    expect(a.dy < z.dy || a.dx < z.dx, isTrue);

    await tester.enterText(find.byType(TextField), 'zeb');
    await tester.pumpAndSettle();
    expect(find.text('Alpine dawn'), findsNothing);
    expect(find.text('Zebra crossing'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nothing like this');
    await tester.pumpAndSettle();
    expect(find.text('No matching projects'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('List view'));
    await tester.pumpAndSettle();
    expect(find.text('Alpine dawn'), findsOneWidget);
    expect(find.text('Zebra crossing'), findsOneWidget);
  });

  testWidgets('library cards name the studio of product projects', (
    tester,
  ) async {
    final projects = TempProjects();
    await _seed(tester, projects, title: 'Glacier lake');
    await tester.runAsync(() async {
      final store = ProjectStore(projects.projectsRoot);
      final copy = await _fixture.copy('${projects.root.path}/product-seed');
      await store.createProduct(
        sourceFile: copy,
        source: ProjectSource(
          format: ImageFormat.png,
          byteSize: await copy.length(),
          width: 120,
          height: 80,
        ),
        title: 'Perfume bottle',
        edit: ProductEdit.initial,
        mask: MaskDocument(initialCoverage()),
        initialization: MaskInitialization.fullCoverage,
      );
    });
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Perfume bottle'));

    expect(
      find.bySemanticsLabel(RegExp(r'^Perfume bottle, Product')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Glacier lake, Product')),
      findsNothing,
    );
  });

  testWidgets('rename, duplicate, and delete persist to disk', (tester) async {
    final projects = TempProjects();
    final project = await _seed(tester, projects);
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Glacier lake'));

    await _openActions(tester, 'Glacier lake');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '  Blue\u0007 lake ');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await settleIO(tester, find.text('Blue lake'));
    expect(_manifest(projects, project.id)['title'], 'Blue lake');

    await _openActions(tester, 'Blue lake');
    await tester.tap(find.text('Duplicate'));
    await settleIO(tester, find.text('Blue lake copy'));
    expect(projects.projectIds, hasLength(2));

    await _openActions(tester, 'Blue lake copy');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete “Blue lake copy”?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(projects.projectIds, hasLength(2));

    await _openActions(tester, 'Blue lake copy');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settleIO(tester, find.text('Project deleted'));
    expect(projects.projectIds, [project.id]);
    expect(find.text('Blue lake copy'), findsNothing);
    // The fixture the project was made from is untouched.
    expect(_fixture.existsSync(), isTrue);
  });

  testWidgets('details show the original and export history', (tester) async {
    final projects = TempProjects();
    await _seed(tester, projects);
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Glacier lake'));
    await _openActions(tester, 'Glacier lake');
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.textContaining('120 × 80 px, PNG'), findsOneWidget);
    expect(find.text('Not exported yet'), findsOneWidget);
  });

  testWidgets('Home offers recovery for a project left open', (tester) async {
    final projects = TempProjects();
    final project = await _seed(tester, projects, editing: true);
    await _launch(tester, projects);
    await settleIO(tester, find.text('Pick up where you left off'));
    expect(find.textContaining('“Glacier lake” was open'), findsOneWidget);
    final dismiss = find.text('Dismiss');
    await tester.ensureVisible(dismiss);
    await tester.pumpAndSettle();
    await tester.tap(dismiss);
    await settleIO(tester, find.text('Find your next look.'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();
    expect(find.text('Pick up where you left off'), findsNothing);
    await tester.runAsync(() async {
      final scan = await ProjectStore(projects.projectsRoot).loadAll();
      expect(scan.editing, isNot(contains(project.id)));
    });
  });

  testWidgets('damaged manifests are listed and left untouched', (
    tester,
  ) async {
    final projects = TempProjects();
    final project = await _seed(tester, projects);
    final manifest = File(
      '${projects.projectsRoot.path}/${project.id}/project.json',
    );
    manifest.writeAsStringSync('{"schemaVersion": 1, "id": ');
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('1 project can\'t be opened'));
    expect(find.text('Project file can\'t be read'), findsOneWidget);
    expect(manifest.readAsStringSync(), '{"schemaVersion": 1, "id": ');
  });

  testWidgets('exports a PNG at full resolution and records it', (
    tester,
  ) async {
    final projects = TempProjects();
    final project = await _seed(tester, projects);
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Glacier lake'));
    await _openActions(tester, 'Glacier lake');
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('120 × 80 px'), findsWidgets);
    expect(find.textContaining('metadata from the original'), findsOneWidget);

    await tester.tap(find.text('PNG'));
    await tester.pumpAndSettle();
    final export = find.widgetWithText(FilledButton, 'Export');
    await tester.ensureVisible(export);
    await tester.tap(export);
    await settleIO(tester, find.text('Export ready'));

    expect(find.text('Glacier lake.png'), findsOneWidget);
    expect(find.textContaining('120 × 80 px, PNG'), findsOneWidget);
    expect(find.text('Rendered at full quality and ready'), findsOneWidget);
    // The host has no gallery or share sheet; nothing claims success.
    expect(find.textContaining('needs Android 10'), findsOneWidget);
    expect(find.text('Saved to Pictures/Lumora in your gallery'), findsNothing);
    expect(find.text('Share sheet opened'), findsNothing);

    final file = File('${projects.exportsDir.path}/Glacier lake.png');
    expect(file.existsSync(), isTrue);
    final bytes = file.readAsBytesSync();
    expect(bytes.sublist(1, 4), utf8.encode('PNG'));
    expect(
      Directory('${projects.exportsDir.path}/.work').listSync(),
      isEmpty,
      reason: 'raw and partial work files are removed',
    );
    final exports = _manifest(projects, project.id)['exports']! as List;
    expect(exports, hasLength(1));
    expect((exports.single as Map)['width'], 120);
  });

  testWidgets('an unsupported encoder fails without publishing a file', (
    tester,
  ) async {
    final projects = TempProjects();
    await _seed(tester, projects);
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Glacier lake'));
    await _openActions(tester, 'Glacier lake');
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    // JPEG is the default, and the host platform cannot encode it.
    final export = find.widgetWithText(FilledButton, 'Export');
    await tester.ensureVisible(export);
    await tester.tap(export);
    await settleIO(
      tester,
      find.text('This format isn\'t available on this device.'),
    );
    final files = projects.exportsDir.existsSync()
        ? projects.exportsDir.listSync().whereType<File>().toList()
        : <File>[];
    expect(files, isEmpty);
  });

  testWidgets('an export over the memory budget asks before shrinking', (
    tester,
  ) async {
    final projects = TempProjects();
    await _seed(tester, projects, generated: (600, 400));
    // 600 × 400 needs about 1.9 MB at its peak; allow 1 MB.
    await _launch(
      tester,
      projects,
      platform: const _TightMemoryPlatform(1000000),
    );
    await _openProjectsTab(tester, find.text('Glacier lake'));
    await _openActions(tester, 'Glacier lake');
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PNG'));
    await tester.pumpAndSettle();
    final export = find.widgetWithText(FilledButton, 'Export');
    await tester.ensureVisible(export);

    await tester.tap(export);
    await settleIO(tester, find.text('Full size needs more memory'));
    // Cancelling keeps the full-size settings and starts nothing.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('600 × 400 px'), findsWidgets);
    expect(projects.exportsDir.existsSync(), isFalse);

    await tester.tap(export);
    await settleIO(tester, find.textContaining('Export at '));
    final accept = find.textContaining('Export at ');
    final label = tester.widget<Text>(accept).data!;
    final edge = int.parse(label.replaceAll(RegExp(r'[^0-9]'), ''));
    expect(edge, lessThan(600));
    await tester.tap(accept);
    await settleIO(tester, find.text('Export ready'));
    final height = (edge * 400 / 600).round();
    expect(find.textContaining('$edge × $height px, PNG'), findsOneWidget);
  });

  testWidgets('storage screen measures and clears only temporary exports', (
    tester,
  ) async {
    final projects = TempProjects();
    final project = await _seed(tester, projects);
    projects.exportsDir.createSync(recursive: true);
    File('${projects.exportsDir.path}/old.png')
        .writeAsBytesSync(List.filled(2048, 1));
    await _launch(tester, projects);
    await _openProjectsTab(tester, find.text('Glacier lake'));
    await tester.tap(find.byTooltip('Storage'));
    await settleIO(tester, find.text('Temporary export files'));
    expect(find.text('1 project'), findsOneWidget);
    await tester.tap(find.text('Clear temporary files'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
    await settleIO(tester, find.text('Temporary export files cleared'));
    expect(projects.exportsDir.existsSync(), isFalse);
    expect(projects.projectIds, [project.id]);
  });

  testWidgets('Indonesian library copy', (tester) async {
    final projects = TempProjects();
    await _launch(tester, projects, language: 'id');
    await tester.tap(find.text('Proyek').last);
    await tester.pumpAndSettle();
    await settleIO(tester, find.text('Belum ada proyek'));
    expect(find.text('Proyek baru'), findsWidgets);
  });

  for (final size in const [Size(320, 640), Size(1180, 820)]) {
    testWidgets(
      'library and export adapt at ${size.width.toInt()}dp with 200% text',
      (tester) async {
        tester.view
          ..physicalSize = size * 3
          ..devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final projects = TempProjects();
        await _seed(tester, projects);
        await _launch(tester, projects);
        await _openProjectsTab(tester, find.text('Search projects'));
        await tester.scrollUntilVisible(
          find.byTooltip('More actions for Glacier lake'),
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await _openActions(tester, 'Glacier lake');
        await tester.tap(find.text('Export'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('File name'), findsWidgets);
      },
    );
  }
}
