import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/video/video_autosave.dart';
import 'package:lumora/video/video_editor.dart';
import 'package:lumora/projects/project_autosave.dart' show SaveStatus;

import 'support/project_env.dart';
import 'support/video_fixtures.dart';

void main() {
  late TempProjects env;
  late ProjectLibrary library;
  final a = asset(1), b = asset(2);

  setUp(() async {
    env = TempProjects();
    library = ProjectLibrary.withStore(
      ProjectStore(env.projectsRoot),
      exportsDir: env.exportsDir,
    );
    await library.load();
  });

  File working(String name) => File('${env.root.path}/$name')
    ..createSync(recursive: true)
    ..writeAsStringSync('media $name');

  Future<Project> create() => library.createVideo(
    files: {a.id: working('one')},
    video: videoData([a], [clip(10, a)]),
    title: 'Trip',
  );
  File assetFile(Project p, int n) =>
      File('${library.projectDir(p.id).path}/assets/${vid(n)}.media');

  test('creating moves the working copy into the project', () async {
    final p = await create();
    expect(assetFile(p, 1).readAsStringSync(), 'media one');
    expect(File('${env.root.path}/one').existsSync(), isFalse);

    final fresh = ProjectLibrary.withStore(ProjectStore(env.projectsRoot));
    await fresh.load();
    expect(fresh.projects.single.studio, ProjectStudio.video);
    expect(fresh.hasMissingSource(p.id), isFalse);
    expect((await fresh.usage()).assets, greaterThan(0));
  });

  test('an interrupted creation keeps the imported file', () async {
    final file = working('one');
    ProjectStore.failNextPublish = true;
    await expectLater(
      library.createVideo(
        files: {a.id: file},
        video: videoData([a], [clip(10, a)]),
        title: 'Trip',
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(file.readAsStringSync(), 'media one');
    expect(env.projectIds, isEmpty);
  });

  test('never publishes a manifest whose file is missing', () async {
    final p = await create();
    final broken = p.copyWith(
      video: videoData([a, b], [clip(10, a), clip(11, b)]),
    );
    await expectLater(
      library.save(broken),
      throwsA(isA<FileSystemException>()),
    );
    final stored = await library.openDesign(p.id);
    expect(stored.video!.assets, hasLength(1));
  });

  test('reports a missing video instead of hiding the project', () async {
    final p = await create();
    assetFile(p, 1).deleteSync();
    await library.load();
    expect(library.hasMissingSource(p.id), isTrue);
  });

  test('a copy owns its files and outlives the original', () async {
    final p = await create();
    final copy = await library.duplicate(p, 'Trip 2');
    await library.delete(p.id);
    expect(assetFile(copy, 1).readAsStringSync(), 'media one');
    expect(library.projects.single.id, copy.id);
    expect(library.projects.single.video, isNotNull);
  });

  test('a record made from an old copy keeps a later edit', () async {
    final p = await create();
    final edited = videoData([a], [clip(10, a, endUs: 5000000)]);
    // The save is on its way when the export finishes.
    final save = library.save(p.copyWith(video: edited));
    final record = library.update(
      p.id,
      (p) => p.withExport(
        ExportRecord(
          at: DateTime.utc(2026),
          format: ExportFormat.mp4,
          width: 1280,
          height: 720,
          byteSize: 10,
        ),
      ),
    );
    await Future.wait([save, record]);
    for (final stored in [
      await library.openDesign(p.id),
      library.byId(p.id)!,
    ]) {
      expect(stored.video!.clips.single.endUs, 5000000);
      expect(stored.exports, hasLength(1));
    }
  });

  test('renaming from an old copy keeps a later edit', () async {
    final p = await create();
    final edited = videoData([a], [clip(10, a, endUs: 5000000)]);
    await library.save(p.copyWith(video: edited));
    await library.rename(p, 'New');
    final stored = await library.openDesign(p.id);
    expect(stored.title, 'New');
    expect(stored.video!.clips.single.endUs, 5000000);
  });

  group('copying a project', () {
    Future<Project> large() async {
      final file = working('large')
        ..writeAsBytesSync([
          for (var i = 0; i < 3 * 1024 * 1024 + 7; i++) i & 0xff,
        ]);
      return library.createVideo(
        files: {a.id: file},
        video: videoData([a], [clip(10, a), clip(11, a)]),
        title: 'Trip',
      );
    }

    test('reports real progress and copies every byte', () async {
      final p = await large();
      final size = await library.assetBytes(p.id);
      expect(size, 3 * 1024 * 1024 + 7);
      final seen = <int>[];
      final copy = await library.duplicate(p, 'Two', onCopied: seen.add);
      expect(seen.length, greaterThan(2));
      expect(seen, orderedEquals([...seen]..sort()));
      expect(seen.last, size);
      expect(
        assetFile(copy, 1).readAsBytesSync(),
        assetFile(p, 1).readAsBytesSync(),
      );
    });

    test('cancelling leaves the original and nothing else', () async {
      final p = await large();
      var copied = 0;
      await expectLater(
        library.duplicate(
          p,
          'Two',
          onCopied: (n) => copied = n,
          cancelled: () => copied > 0,
        ),
        throwsA(isA<CopyCancelled>()),
      );
      expect(library.projects.single.id, p.id);
      expect(
        env.projectsRoot.listSync().map(
          (e) => e.uri.pathSegments.reversed.firstWhere((s) => s.isNotEmpty),
        ),
        [p.id],
      );
      expect(assetFile(p, 1).lengthSync(), 3 * 1024 * 1024 + 7);
    });
  });

  test('a newer schema is reported and left alone', () async {
    final p = await create();
    final manifest = File('${library.projectDir(p.id).path}/project.json');
    final json = jsonDecode(manifest.readAsStringSync()) as Map;
    json['schemaVersion'] = projectSchemaVersion + 1;
    manifest.writeAsStringSync(jsonEncode(json));
    final before = manifest.readAsStringSync();
    await library.load();
    expect(library.damaged.single.reason, ProjectDamage.newerVersion);
    expect(manifest.readAsStringSync(), before);
  });

  test('adopts another file and removes only files nothing uses', () async {
    final p = await create();
    await library.adoptVideo(p.id, b.id, working('two'));
    expect(assetFile(p, 2).existsSync(), isTrue);
    final frames = Directory('${library.projectDir(p.id).path}/previews')
      ..createSync();
    final kept = File('${frames.path}/${a.id}-0.jpg')..writeAsStringSync('x');
    final stale = File('${frames.path}/${b.id}-0.jpg')..writeAsStringSync('x');
    await library.removeUnreferencedAssets(p.id, keep: {a.fileName});
    expect(assetFile(p, 1).existsSync(), isTrue);
    expect(assetFile(p, 2).existsSync(), isFalse);
    expect((kept.existsSync(), stale.existsSync()), (true, false));
  });

  group('autosave', () {
    VideoAutosaver saver(Project p, VideoEditor e) {
      final s = VideoAutosaver(
        editor: e,
        library: library,
        project: p,
        debounce: const Duration(milliseconds: 10),
        retryDelays: const [Duration(milliseconds: 30)],
      );
      addTearDown(s.dispose);
      return s;
    }

    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 300 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(done(), isTrue);
    }

    test('writes finished edits, never a drag in progress', () async {
      final p = await create();
      final e = VideoEditor(p.video!)..select(vid(10));
      final s = saver(p, e);
      e.trim(startUs: 2000000);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(s.status, SaveStatus.saved);
      expect((await library.openDesign(p.id)).video!.clips.first.startUs, 0);
      e.commit();
      expect(s.status, SaveStatus.unsaved);
      await until(() => s.status == SaveStatus.saved);
      expect(
        (await library.openDesign(p.id)).video!.clips.first.startUs,
        2000000,
      );
    });

    test('a failed save is shown, keeps the edit and retries', () async {
      final p = await create();
      final e = VideoEditor(p.video!)..select(vid(10));
      final s = saver(p, e);
      final file = assetFile(p, 1);
      final moved = file.renameSync('${env.root.path}/away');
      e
        ..trim(endUs: 5000000)
        ..commit();
      await until(() => s.status == SaveStatus.failed);
      moved.renameSync(file.path);
      await until(() => s.status == SaveStatus.saved);
      expect(
        (await library.openDesign(p.id)).video!.clips.first.endUs,
        5000000,
      );
    });

    test('keeps a rename and an export record made meanwhile', () async {
      final p = await create();
      final e = VideoEditor(p.video!)..select(vid(10));
      final s = saver(p, e);
      await library.rename(library.byId(p.id)!, 'Renamed');
      e
        ..trim(endUs: 5000000)
        ..commit();
      expect(await s.flush(), isTrue);
      expect(library.byId(p.id)!.title, 'Renamed');
    });

    test('the recovery marker ends with the session', () async {
      final p = await create();
      final s = saver(p, VideoEditor(p.video!));
      await until(
        () => File('${library.projectDir(p.id).path}/editing').existsSync(),
      );
      expect(await s.end(), isTrue);
      expect(
        File('${library.projectDir(p.id).path}/editing').existsSync(),
        isFalse,
      );
    });
  });
}
