import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design_system/lumora_theme.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/l10n/generated/app_localizations.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_services.dart';
import 'package:lumora/video/video_project.dart';
import 'package:lumora/video/video_workspace.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_video_platform.dart';
import 'project_env.dart';
import 'video_fixtures.dart';

/// Gallery and share sheet that only record what they were given.
class RecordingExportPlatform extends HostExportPlatform {
  final calls = <String>[];
  bool fail = false;
  int free = 8000000000;
  Completer<void>? resourcesGate;

  @override
  Future<DeviceResources> resources() async {
    if (resourcesGate case final gate?) await gate.future;
    return DeviceResources(
      availableMemory: null,
      freeStorage: free,
      gallerySupported: true,
      shareSupported: true,
    );
  }

  @override
  Future<void> saveToGallery({
    required String path,
    required String displayName,
    required ExportFormat format,
  }) async {
    if (fail) throw const ExportPlatformException('failed');
    calls.add('gallery $displayName ${format.name}');
  }

  @override
  Future<void> share({
    required String path,
    required ExportFormat format,
  }) async => calls.add('share ${format.name}');
}

/// One screen over a real project library in a temporary folder and the
/// fake engine.
class VideoApp {
  VideoApp(this.tester)
    : projects = TempProjects(),
      exports = RecordingExportPlatform() {
    engine = FakeVideoPlatform(Directory('${projects.root.path}/import'));
  }

  final WidgetTester tester;
  final TempProjects projects;
  final RecordingExportPlatform exports;
  late final FakeVideoPlatform engine;
  late final ProjectLibrary library;
  final captureKey = GlobalKey();

  Future<Project> open(VideoProjectData data, {String title = 'Trip'}) async {
    library = ProjectLibrary(projects.environment());
    addTearDown(library.dispose);
    return (await tester.runAsync(() async {
      await library.load();
      final files = <String, File>{};
      for (final a in data.assets) {
        files[a.id] = File('${projects.root.path}/import/${a.id}')
          ..createSync(recursive: true)
          ..writeAsStringSync('source ${a.id}');
      }
      return library.createVideo(files: files, title: title, video: data);
    }))!;
  }

  Future<void> show(
    Widget screen, {
    Size size = const Size(393, 852),
    String language = 'en',
    Brightness brightness = Brightness.light,
    double text = 1,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final requests = ValueNotifier(0);
    addTearDown(requests.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: ProjectServices(
          library: library,
          platform: exports,
          video: engine,
          projectsRequests: requests,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: LumoraTheme.light,
            darkTheme: LumoraTheme.dark,
            themeMode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: text,
              maxScaleFactor: text,
              child: child!,
            ),
            home: const Scaffold(body: Text('Home')),
          ),
        ),
      ),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await io();
  }

  /// Lets file work finish and runs animations a little.
  Future<void> io([int rounds = 12]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 300 && !done(); i++) {
      await io(1);
    }
    expect(done(), isTrue);
  }

  Future<void> tap(Finder finder) async {
    if (finder.evaluate().isEmpty) {
      // Below the part of a list that is built.
      await tester.scrollUntilVisible(
        finder,
        120,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(finder);
    await io(6);
  }

  Project get saved => library.projects.single;

  Future<void> capture(File file) async {
    await tester.runAsync(() async {
      final boundary =
          captureKey.currentContext!.findRenderObject()!
              as dynamic; // RenderRepaintBoundary
      // ignore: avoid_dynamic_calls
      final image = await boundary.toImage(pixelRatio: 2.0) as ui.Image;
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      file
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}

VideoProjectData twoClips({VideoCanvas canvas = const VideoCanvas()}) {
  final a = asset(1), b = asset(2, durationUs: 6000000);
  return videoData([a, b], [clip(10, a), clip(11, b)], canvas: canvas);
}

Finder tip(String label) => find.byTooltip(label);

Future<(VideoApp, Project)> workspace(
  WidgetTester tester, {
  VideoProjectData? data,
  Size size = const Size(393, 852),
  String language = 'en',
  double text = 1,
}) async {
  final app = VideoApp(tester);
  final project = await app.open(data ?? twoClips());
  await app.show(
    VideoWorkspace(project: project),
    size: size,
    language: language,
    text: text,
  );
  return (app, project);
}

Future<void> selectFirst(VideoApp app) async {
  // The middle of a long clip can be off the screen.
  final clip = find.bySemanticsLabel(RegExp('^Clip 1 of|^Klip 1 dari'));
  await app.tester.tapAt(
    app.tester.getTopLeft(clip.first) + const Offset(40, 20),
  );
  await app.io(4);
}
