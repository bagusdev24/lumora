/// Renders the real Video Studio screens for visual review.
///
/// `flutter test tool/capture_video_screens.dart` writes PNG files to
/// build/manual-10b/visual. The frames are drawn here and the engine is a
/// stand-in: the pictures show layout, never playback.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/multimedia/media_job.dart';
import 'package:lumora/multimedia/timeline.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_screens.dart' show showProjectActions;
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_export_screen.dart';
import 'package:lumora/video/video_import_screen.dart';
import 'package:lumora/video/video_platform.dart';
import 'package:lumora/video/video_project.dart';
import 'package:lumora/video/video_workspace.dart';
import 'package:material_ui/material_ui.dart';

import '../test/mp4_check_test.dart' show movie, track;
import '../test/support/video_app.dart';
import '../test/support/video_fixtures.dart';

/// A lake scene whose sun moves with the time.
Future<List<int>> _scene(int second) async {
  const w = 480.0, h = 270.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, h), const [
        Color(0xFF7FB4DE),
        Color(0xFFF1D9B8),
      ]),
  );
  canvas.drawCircle(
    Offset(60 + second * 38, 70),
    24,
    Paint()..color = const Color(0xFFFFF3D0),
  );
  final hills = Path()..moveTo(0, 170);
  for (var i = 0; i <= 6; i++) {
    hills.lineTo(i * 80, i.isEven ? 165 : 105 + i * 6);
  }
  canvas.drawPath(
    hills
      ..lineTo(w, h)
      ..lineTo(0, h),
    Paint()..color = const Color(0xFF3F6078),
  );
  canvas.drawRect(
    const Rect.fromLTWH(0, 190, w, 80),
    Paint()..color = const Color(0xFF5E93B4),
  );
  final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

Future<void> _fonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(family['family']! as String);
    for (final f in (family['fonts']! as List).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(f['asset']! as String));
    }
    await loader.load();
  }
}

void main() {
  final out = Directory('build/manual-10b/visual');
  late Map<int, List<int>> scenes;
  var captured = 0;

  setUpAll(_fonts);
  tearDownAll(() => debugPrint('Captured $captured screens in ${out.path}'));

  VideoProjectData data({VideoCanvas canvas = const VideoCanvas()}) {
    final a = asset(1), b = asset(2, durationUs: 6000000);
    return videoData(
      [a, b],
      [
        clip(10, a, startUs: 1000000, endUs: 5000000),
        clip(11, b, look: ClipLook(muted: true)),
        clip(12, a, startUs: 6000000),
      ],
      canvas: canvas,
    );
  }

  Future<VideoApp> app(WidgetTester tester, {VideoProjectData? project}) async {
    final app = VideoApp(tester);
    scenes = (await tester.runAsync(
      () async => {for (var i = 0; i < 12; i++) i: await _scene(i)},
    ))!;
    app.engine.frameAt = (us) => scenes[(us ~/ 1000000) % 12]!;
    await app.open(project ?? data(), title: 'Lake weekend');
    return app;
  }

  Future<void> shot(VideoApp app, String name) async {
    // Frames are read and decoded between pumps.
    await app.io(25);
    expect(app.tester.takeException(), isNull, reason: name);
    await app.capture(File('${out.path}/$name.png'));
    captured++;
  }

  void at(VideoApp app, int index, int offsetUs) => app.engine.player!(
    PlayerEvent(
      session: app.engine.loaded!.session,
      seek: app.engine.loaded!.seek,
      state: PlayerState.ready,
      playing: false,
      index: index,
      offsetUs: offsetUs,
    ),
  );

  Future<void> select(VideoApp app) async {
    final clips = find.bySemanticsLabel(RegExp('^Clip 1 of|^Klip 1 dari'));
    final box = app.tester.getRect(clips.first);
    final x = box.left < 8 ? 24.0 : box.left + 24;
    await app.tester.tapAt(Offset(x, box.center.dy));
    await app.io(4);
  }

  const phone = Size(393, 852);
  for (final (name, size, language, brightness, text) in const [
    ('phone-en-light', phone, 'en', Brightness.light, 1.0),
    ('phone-id-dark', phone, 'id', Brightness.dark, 1.0),
    ('small-id-light', Size(320, 568), 'id', Brightness.light, 1.0),
    ('phone-en-text200', phone, 'en', Brightness.light, 2.0),
    ('landscape-en-dark', Size(852, 393), 'en', Brightness.dark, 1.0),
    ('tablet-id-light', Size(1180, 820), 'id', Brightness.light, 1.0),
    ('tablet-portrait-en-dark', Size(840, 1180), 'en', Brightness.dark, 1.0),
  ]) {
    testWidgets('workspace $name', (tester) async {
      final a = await app(tester);
      final id = language == 'id';
      await a.show(
        VideoWorkspace(project: a.saved),
        size: size,
        language: language,
        brightness: brightness,
        text: text,
      );
      at(a, 0, 2000000);
      await shot(a, 'workspace-$name');
      await select(a);
      await shot(a, 'workspace-$name-selected');
      for (final tool
          in id
              ? ['Potong', 'Krop', 'Volume', 'Format']
              : ['Trim', 'Crop', 'Volume', 'Format']) {
        await a.tap(find.text(tool).first);
        await shot(a, 'tool-$name-${tool.toLowerCase()}');
        await a.tap(tip(id ? 'Tutup' : 'Close'));
      }
      await a.show(
        VideoExportScreen(projectId: a.saved.id),
        size: size,
        language: language,
        brightness: brightness,
        text: text,
      );
      await shot(a, 'export-$name');
      await a.show(
        const VideoImportScreen(),
        size: size,
        language: language,
        brightness: brightness,
        text: text,
      );
      await shot(a, 'import-$name');
      await a.tap(find.text(id ? 'Galeri video' : 'Video gallery'));
      await shot(a, 'review-$name');
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('states ${brightness.name}', (tester) async {
      final a = await app(
        tester,
        project: data(canvas: const VideoCanvas(aspect: VideoAspect.tall)),
      );
      final Project project = a.saved;
      await a.show(VideoWorkspace(project: project), brightness: brightness);
      await shot(a, 'state-vertical-canvas-${brightness.name}');
      a.engine.player!(
        PlayerEvent(
          session: a.engine.loaded!.session,
          seek: a.engine.loaded!.seek,
          state: PlayerState.idle,
          playing: false,
          index: 0,
          offsetUs: 0,
          error: 'decode',
        ),
      );
      await shot(a, 'state-player-error-${brightness.name}');

      final total = project.video!.durationUs;
      a.engine
        ..exported = movie([
          track(kind: 'vide', mediaMs: total ~/ 1000),
          track(kind: 'soun', mediaMs: total ~/ 1000),
        ])
        ..reply = probe(durationUs: total, width: 1080, height: 1920);
      await a.show(
        VideoExportScreen(projectId: project.id),
        brightness: brightness,
      );
      await a.tap(find.widgetWithText(FilledButton, 'Export video'));
      await a.until(() => a.engine.export != null);
      ExportEvent event(MediaJobState state, double? progress) => ExportEvent(
        job: a.engine.command!.job,
        state: state,
        progress: progress,
      );
      a.engine.export!(event(MediaJobState.running, .42));
      await shot(a, 'state-export-progress-${brightness.name}');
      a.engine.export!(event(MediaJobState.completed, null));
      await a.until(
        () => find.text('Your video is ready').evaluate().isNotEmpty,
      );
      await shot(a, 'state-export-result-${brightness.name}');

      a.engine.reply = probe(durationUs: 3600000000);
      await a.show(const VideoImportScreen(), brightness: brightness);
      await a.tap(find.text('Video gallery'));
      await shot(a, 'state-import-error-${brightness.name}');
    });
  }

  for (final (name, size, language, brightness, text) in const [
    ('phone-en-light', phone, 'en', Brightness.light, 1.0),
    ('small-id-dark', Size(320, 568), 'id', Brightness.dark, 1.0),
    ('phone-en-text200', phone, 'en', Brightness.light, 2.0),
  ]) {
    testWidgets('problems $name', (tester) async {
      final a = await app(tester);
      final id = language == 'id';
      Future<void> show(Widget screen) => a.show(
        screen,
        size: size,
        language: language,
        brightness: brightness,
        text: text,
      );
      final export = find.widgetWithText(
        FilledButton,
        id ? 'Ekspor video' : 'Export video',
      );

      a.engine.encoder = false;
      await show(VideoExportScreen(projectId: a.saved.id));
      await tester.scrollUntilVisible(
        export,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await shot(a, 'problem-encoder-$name');
      a.engine.encoder = true;
      a.exports.free = 1000;
      await show(VideoExportScreen(projectId: a.saved.id));
      await a.tap(export);
      await shot(a, 'problem-export-space-$name');

      a.engine.pickError = const VideoException(
        VideoProblem.insufficientStorage,
      );
      await show(const VideoImportScreen());
      await a.tap(find.text(id ? 'Galeri video' : 'Video gallery'));
      await shot(a, 'problem-import-space-$name');
      a.engine
        ..pickError = null
        ..pickGate = Completer();
      await show(const VideoImportScreen());
      await a.tap(find.text(id ? 'Galeri video' : 'Video gallery'));
      await shot(a, 'problem-import-copying-$name');
      await a.tap(find.text(id ? 'Batal' : 'Cancel'));
      a.engine.pickError = null;
      a.engine.pickGate = null;

      final project = a.saved;
      a.exports.resourcesGate = Completer();
      await show(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showProjectActions(context, project),
                child: const Text('Actions'),
              ),
            ),
          ),
        ),
      );
      await a.tap(find.text('Actions'));
      await a.tap(find.text(id ? 'Duplikat' : 'Duplicate'));
      await shot(a, 'problem-copy-$name');
      a.exports.resourcesGate!.complete();
      a.exports.resourcesGate = null;
      await a.until(() => find.byType(AlertDialog).evaluate().isEmpty);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .clearSnackBars();

      final manifest = File(
        '${a.library.projectDir(project.id).path}/project.json',
      );
      await show(VideoWorkspace(project: project));
      manifest.deleteSync();
      Directory('${manifest.path}/blocked').createSync(recursive: true);
      await a.tap(find.text('Format').first);
      await a.tap(find.text('1:1'));
      await a.io(20);
      await shot(a, 'problem-save-$name');
    });
  }
}
