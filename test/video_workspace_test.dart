import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/main.dart';
import 'package:lumora/multimedia/media_job.dart';
import 'package:lumora/projects/project_screens.dart' show showProjectActions;
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_export_screen.dart';
import 'package:lumora/video/video_import_screen.dart';
import 'package:lumora/video/video_platform.dart';
import 'package:lumora/video/video_project.dart';
import 'package:lumora/video/video_timeline.dart';
import 'package:lumora/video/video_workspace.dart';
import 'package:material_ui/material_ui.dart';

import 'mp4_check_test.dart' show movie, track;
import 'support/guest_store.dart';
import 'support/project_env.dart';
import 'support/video_app.dart';
import 'support/video_fixtures.dart';

void main() {
  testWidgets('a video becomes a project that survives reopening', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(393, 852) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final app = VideoApp(tester);
    Future<void> launch() => tester.pumpWidget(
      LumoraApp(
        key: UniqueKey(),
        store: returningGuestStore(),
        projectEnvironment: app.projects.environment,
        exportPlatform: app.exports,
        videoPlatform: app.engine,
      ),
    );
    await launch();
    await settleIO(tester, find.text('New video'));
    await app.tap(find.text('New video'));
    expect(find.text('Choose a video'), findsOneWidget);
    await app.tap(find.text('Video gallery'));
    await app.until(() => find.text('Check the video').evaluate().isNotEmpty);
    expect(find.text('0:10.0'), findsOneWidget);
    expect(find.text('H.264'), findsOneWidget);
    await app.tap(find.text('Start editing'));
    await app.until(() => find.byType(VideoTimeline).evaluate().isNotEmpty);
    expect(find.text('holiday'), findsOneWidget);
    expect(app.engine.loaded!.clips.single.endUs, 10000000);
    // The working copy moved into the project.
    expect(Directory('${app.projects.root.path}/import').listSync(), isEmpty);

    await selectFirst(app);
    await app.tap(find.text('Trim'));
    for (var i = 0; i < 5; i++) {
      await app.tap(tip('Start in the original: 0.1 seconds later'));
    }
    await app.tap(tip('Back'));
    await app.until(() => find.byType(VideoWorkspace).evaluate().isEmpty);
    expect(app.engine.calls, contains('close'));

    final manifest = File(
      '${app.projects.projectsRoot.path}/'
      '${app.projects.projectIds.single}/project.json',
    );
    expect(manifest.readAsStringSync(), contains('500000'));

    await tester.pumpWidget(const SizedBox());
    await launch();
    await settleIO(tester, find.text('Projects'));
    await app.tap(find.text('Projects').first);
    await app.until(() => find.textContaining('holiday').evaluate().isNotEmpty);
    expect(find.textContaining('Video · 0:09'), findsOneWidget);
    await app.tap(tip('More actions for holiday'));
    await app.tap(find.text('Details'));
    expect(find.textContaining('1 clip, 0:09.5, 4.8 MB'), findsOneWidget);
    await tester.tapAt(const Offset(8, 8));
    await app.io();
    await app.tap(find.text('holiday').first);
    await app.until(() => find.byType(VideoTimeline).evaluate().isNotEmpty);
    expect(app.engine.loaded!.clips.single.startUs, 500000);
    await tester.pumpWidget(const SizedBox());
    await app.io();
  });

  testWidgets('a rejected video leaves no copy and can be replaced', (
    tester,
  ) async {
    final app = VideoApp(tester);
    await app.open(twoClips());
    app.engine.reply = probe(durationUs: 3600000000);
    await app.show(const VideoImportScreen());
    await app.tap(find.text('Video gallery'));
    expect(find.text('This video is too long'), findsOneWidget);
    expect(app.engine.calls, contains('discard'));
    app.engine.reply = probe();
    await app.tap(find.text('Choose another video'));
    expect(find.text('Check the video'), findsOneWidget);
  });

  testWidgets('copying shows real progress and can be cancelled', (
    tester,
  ) async {
    final app = VideoApp(tester);
    await app.open(twoClips());
    app.engine.pickGate = Completer();
    await app.show(const VideoImportScreen());
    await app.tap(find.text('Video gallery'));
    expect(find.text('Copied 1 KB of 4 KB'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      .25,
    );
    await app.tap(find.text('Cancel'));
    expect(find.text('Video gallery'), findsOneWidget);
    expect(app.library.projects, hasLength(1));
  });

  testWidgets('a file that cannot be read to the end does not trap anyone', (
    tester,
  ) async {
    final app = VideoApp(tester);
    await app.open(twoClips());
    app.engine.inspectGate = Completer();
    await app.show(const VideoImportScreen());
    await app.tap(find.text('Video gallery'));
    expect(find.text('Reading the video…'), findsWidgets);
    await app.tap(tip('Back'));
    await app.io();
    expect(find.byType(VideoImportScreen), findsNothing);
    expect(app.engine.calls, contains('discard'));
  });

  testWidgets('leaving the review deletes the copy', (tester) async {
    final app = VideoApp(tester);
    await app.open(twoClips());
    await app.show(const VideoImportScreen());
    await app.tap(find.text('Files'));
    expect(find.text('Check the video'), findsOneWidget);
    await app.tap(tip('Back'));
    await app.io();
    expect(
      Directory('${app.projects.root.path}/import')
          .listSync()
          .where((f) => f.path.contains('picked')),
      isEmpty,
    );
  });

  testWidgets('split, order, duplicate and delete with undo', (tester) async {
    final (app, _) = await workspace(tester);
    int clips() => app.engine.loaded!.clips.length;
    expect(clips(), 2);

    app.engine.player!(
      PlayerEvent(
        session: app.engine.loaded!.session,
        seek: app.engine.loaded!.seek,
        state: PlayerState.ready,
        playing: false,
        index: 0,
        offsetUs: 4000000,
      ),
    );
    await app.io(4);
    expect(find.text('0:04.0 / 0:16.0'), findsOneWidget);
    await app.tap(find.text('Split'));
    expect(clips(), 3);
    expect(app.engine.loaded!.clips[0].endUs, 4000000);
    expect(app.engine.loaded!.clips[1].startUs, 4000000);

    await selectFirst(app);
    await app.tap(find.text('Later'));
    expect(app.engine.loaded!.clips[0].startUs, 4000000);
    await app.tap(find.text('Duplicate'));
    expect(clips(), 4);
    await app.tap(find.text('Delete'));
    expect(clips(), 3);
    for (var i = 0; i < 4; i++) {
      await app.tap(tip('Undo'));
    }
    expect(clips(), 2);
    await app.tap(tip('Redo'));
    expect(clips(), 3);
  });

  testWidgets('framing is previewed without reloading the player', (
    tester,
  ) async {
    final (app, _) = await workspace(tester);
    final session = app.engine.loaded!.session;
    await selectFirst(app);
    await app.tap(find.text('Crop'));
    await app.tap(find.text('1:1'));
    await app.tap(find.text('Rotate 90°'));
    await app.tap(tip('Close'));
    await app.tap(find.text('Format'));
    await app.tap(find.text('9:16'));
    await app.tap(find.text('Fill'));
    expect(app.engine.loaded!.session, session);
    await app.until(() => app.saved.video!.canvas.aspect == VideoAspect.tall);
    await app.until(() => app.saved.video!.canvas.fill);
    final look = app.saved.video!.clips.first.look;
    expect(look.quarterTurns, 1);
    expect(look.crop.width, closeTo(9 / 16, .001));
  });

  testWidgets('muting reaches the player', (tester) async {
    final (app, _) = await workspace(tester);
    await selectFirst(app);
    await app.tap(find.text('Volume'));
    await app.tap(find.text('Mute clip'));
    expect(app.engine.loaded!.clips[0].gain, 0);
    expect(app.engine.loaded!.clips[1].gain, 1);
  });

  testWidgets('a trim handle drag is one undo step', (tester) async {
    final (app, _) = await workspace(tester);
    await selectFirst(app);
    final loads = app.engine.calls.where((c) => c.startsWith('load')).length;
    await tester.drag(
      find.byKey(const ValueKey('trim-start')),
      const Offset(48 + 20, 0),
    );
    await app.io(4);
    expect(app.engine.loaded!.clips[0].startUs, greaterThan(500000));
    expect(
      app.engine.calls.where((c) => c.startsWith('load')).length,
      loads + 1,
    );
    await app.tap(tip('Undo'));
    expect(app.engine.loaded!.clips[0].startUs, 0);
  });

  testWidgets('adding a clip copies it into the project', (tester) async {
    final (app, project) = await workspace(tester);
    await app.tap(find.text('Add clip'));
    await app.tap(find.text('Video gallery'));
    await app.tap(find.text('Add to timeline'));
    await app.until(() => app.engine.loaded!.clips.length == 3);
    final path = app.engine.loaded!.clips.last.path;
    expect(path, contains(project.id));
    expect(File(path).existsSync(), isTrue);
  });

  testWidgets('a double tap opens one screen and the preview returns', (
    tester,
  ) async {
    final (app, _) = await workspace(tester);
    for (final (button, screen) in [
      (tip('Export'), VideoExportScreen),
      (find.text('Add clip'), VideoImportScreen),
    ]) {
      await tester.ensureVisible(button);
      // Releasing a decoder takes a moment.
      app.engine.closeGate = Completer();
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(button, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      app.engine.closeGate!.complete();
      app.engine.closeGate = null;
      await app.io();
      expect(find.byType(screen, skipOffstage: false), findsOneWidget);
      app.engine.calls.clear();
      await app.tap(tip('Back'));
      await app.io();
      expect(find.byType(screen), findsNothing);
      expect(app.engine.calls.where((c) => c == 'open'), hasLength(1));
      expect(app.engine.calls.last, startsWith('load'));
    }
  });

  testWidgets('a hidden app holds no decoder', (tester) async {
    final (app, _) = await workspace(tester);
    app.engine.calls.clear();
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await app.io(3);
    expect(app.engine.calls, containsAll(['close', 'closeFrames']));
    app.engine.calls.clear();
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await app.io(3);
    expect(app.engine.calls, contains('open'));
    expect(app.engine.calls.last, isNot('close'));
  });

  testWidgets('a full project says so before anything is copied', (
    tester,
  ) async {
    final big = VideoAsset(
      id: vid(1),
      name: 'big',
      info: VideoInfo.fromPlatform({
        ...probe(),
        'byteSize': VideoLimits.maxProjectBytes,
      }),
    );
    final (app, _) = await workspace(
      tester,
      data: videoData([big], [clip(10, big)]),
    );
    await app.tap(find.text('Add clip'));
    expect(find.byType(VideoImportScreen), findsNothing);
    expect(find.textContaining('8 GB'), findsOneWidget);
  });

  testWidgets('a failed review picture gives its decoder back', (tester) async {
    final app = VideoApp(tester);
    await app.open(twoClips());
    app.engine.failingFrames.add(0);
    await app.show(const VideoImportScreen());
    await app.tap(find.text('Files'));
    expect(find.text('Check the video'), findsOneWidget);
    expect(app.engine.calls, contains('closeFrames'));
  });

  group('duplicating', () {
    Future<VideoApp> actions(WidgetTester tester) async {
      final app = VideoApp(tester);
      final project = await app.open(twoClips());
      await app.show(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showProjectActions(context, project),
              child: const Text('Actions'),
            ),
          ),
        ),
      );
      return app;
    }

    testWidgets('makes a second project', (tester) async {
      final app = await actions(tester);
      await app.tap(find.text('Actions'));
      await app.tap(find.text('Duplicate'));
      await app.until(() => app.library.projects.length == 2);
      await app.io();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('shows what it does and can be stopped', (tester) async {
      final app = await actions(tester);
      app.exports.resourcesGate = Completer();
      await app.tap(find.text('Actions'));
      await app.tap(find.text('Duplicate'));
      expect(find.text('Copying project…'), findsWidgets);
      await app.until(
        () => find.textContaining('Copied 0 B of 78 B').evaluate().isNotEmpty,
      );
      await app.tap(find.text('Cancel'));
      app.exports.resourcesGate!.complete();
      await app.until(() => find.byType(AlertDialog).evaluate().isEmpty);
      expect(find.textContaining('Copying stopped'), findsOneWidget);
      expect(app.library.projects, hasLength(1));
    });

    testWidgets('needs room for the copy', (tester) async {
      final app = await actions(tester);
      app.exports.free = VideoLimits.storageReserve;
      await app.tap(find.text('Actions'));
      await app.tap(find.text('Duplicate'));
      await app.io();
      expect(app.library.projects, hasLength(1));
      expect(find.textContaining('free space'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  testWidgets('a failed save asks before losing edits', (tester) async {
    final (app, project) = await workspace(tester);
    // A folder where the manifest belongs makes every save fail.
    final manifest = File(
      '${app.library.projectDir(project.id).path}/project.json',
    );
    manifest.deleteSync();
    Directory('${manifest.path}/blocked').createSync(recursive: true);
    await app.tap(find.text('Format'));
    await app.tap(find.text('1:1'));
    await app.tap(tip('Back'));
    await app.until(() => find.text('Keep editing').evaluate().isNotEmpty);
    await app.tap(find.text('Keep editing'));
    expect(find.byType(VideoWorkspace), findsOneWidget);
    expect(tip('Try saving again'), findsOneWidget);
    Directory(manifest.path).deleteSync(recursive: true);
    await app.tap(tip('Back'));
    await app.until(() => find.byType(VideoWorkspace).evaluate().isEmpty);
    final json = jsonDecode(manifest.readAsStringSync()) as Map;
    expect(jsonEncode(json), contains('square'));
  });

  testWidgets('a lost decoder is explained and can be retried', (tester) async {
    final (app, _) = await workspace(tester);
    app.engine.player!(
      PlayerEvent(
        session: app.engine.loaded!.session,
        seek: app.engine.loaded!.seek,
        state: PlayerState.idle,
        playing: false,
        index: 0,
        offsetUs: 0,
        error: 'decode',
      ),
    );
    await app.io(2);
    expect(find.textContaining('couldn’t play the clip'), findsOneWidget);
    final loads = app.engine.calls.length;
    await app.tap(find.text('Try again'));
    expect(app.engine.calls.length, greaterThan(loads));
    expect(find.textContaining('couldn’t play the clip'), findsNothing);
  });

  group('export', () {
    Future<VideoApp> start(WidgetTester tester) async {
      final app = VideoApp(tester);
      final project = await app.open(twoClips());
      app.engine
        ..exported = movie([
          track(kind: 'vide', mediaMs: 16000),
          track(kind: 'soun', mediaMs: 16000),
        ])
        ..reply = probe(durationUs: 16000000);
      await app.show(VideoExportScreen(projectId: project.id));
      await app.tap(find.widgetWithText(FilledButton, 'Export video'));
      await app.until(() => app.engine.export != null);
      return app;
    }

    void send(VideoApp app, MediaJobState state, [double? progress]) =>
        app.engine.export!(
          ExportEvent(
            job: app.engine.command!.job,
            state: state,
            progress: progress,
          ),
        );

    testWidgets('reports progress, then saves and shares the file', (
      tester,
    ) async {
      final app = await start(tester);
      send(app, MediaJobState.running, .42);
      await app.io(2);
      expect(find.text('42%'), findsOneWidget);
      send(app, MediaJobState.completed);
      await app.until(
        () => find.text('Your video is ready').evaluate().isNotEmpty,
      );
      await app.tap(find.text('Save to gallery'));
      expect(app.exports.calls, ['gallery Trip.mp4 mp4']);
      await app.tap(find.text('Share'));
      expect(app.exports.calls.last, 'share mp4');
      await app.until(() => app.saved.exports.single.savedToGallery);
    });

    testWidgets('cancelling keeps nothing', (tester) async {
      final app = await start(tester);
      send(app, MediaJobState.running, .42);
      await app.io(2);
      await app.tap(find.text('Cancel'));
      expect(app.engine.calls, contains('cancel'));
      send(app, MediaJobState.cancelled);
      await app.io();
      expect(find.text('Resolution'), findsOneWidget);
      expect(
        app.projects.exportsDir.listSync(recursive: true).whereType<File>(),
        isEmpty,
      );
      expect(app.saved.exports, isEmpty);
    });

    testWidgets('settings the device cannot encode are not started', (
      tester,
    ) async {
      final app = VideoApp(tester);
      final project = await app.open(twoClips());
      app.engine.encoder = false;
      await app.show(VideoExportScreen(projectId: project.id));
      expect(
        find.textContaining('can’t encode these settings'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Export video'),
            )
            .onPressed,
        isNull,
      );
    });
  });

  testWidgets('the playhead, clips and handles are usable by TalkBack', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final (app, _) = await workspace(tester);
    await selectFirst(app);
    expect(find.bySemanticsLabel('Playhead'), findsOneWidget);
    expect(find.bySemanticsLabel('Clip start'), findsOneWidget);
    tester.semantics.increase(find.semantics.byLabel('Playhead'));
    await app.io(3);
    expect(app.engine.calls, contains('seek 1 0+1000000'));
    tester.semantics.increase(find.semantics.byLabel('Clip start'));
    await app.io(3);
    expect(app.engine.loaded!.clips[0].startUs, 100000);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    // Further clips are built when the playhead gets near them.
    app.engine.player!(
      PlayerEvent(
        session: app.engine.loaded!.session,
        seek: app.engine.loaded!.seek,
        state: PlayerState.ready,
        playing: false,
        index: 1,
        offsetUs: 0,
      ),
    );
    await app.io(3);
    expect(find.bySemanticsLabel(RegExp('^Clip 2 of 2, clip 2')), findsWidgets);
    handle.dispose();
  });

  test('limits are the documented ones', () {
    expect(VideoLimits.maxClips, 50);
    expect(VideoLimits.maxDurationUs, 30 * 60 * 1000000);
    expect(VideoLimits.maxAssets, 50);
    expect(VideoLimits.maxProjectBytes, 8 << 30);
  });
}
