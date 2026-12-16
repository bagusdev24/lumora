import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_import.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/projects/project_autosave.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';
import 'package:lumora/workspace/editor_session.dart';

import 'support/fixture_picker.dart';

/// A store whose manifest writes can be made to fail or to stall.
class _FlakyStore extends ProjectStore {
  _FlakyStore(super.root);
  bool fail = false;
  int saves = 0;

  @override
  Future<void> save(project) async {
    saves++;
    if (fail) throw const FileSystemException('disk full');
    await super.save(project);
  }
}

void main() {
  late Directory root;
  late _FlakyStore store;
  late ProjectLibrary library;
  late FixturePicker picker;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('lumora_autosave');
    store = _FlakyStore(Directory('${root.path}/projects'));
    library = ProjectLibrary.withStore(store);
    await library.load();
    picker = FixturePicker('landscape.jpg');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<EditorSession> session() async {
    final media = await MediaImporter(picker)
        .importImage(MediaSource.photoPicker);
    return EditorSession(media: media, profile: WorkspaceProfile.photo);
  }

  ProjectAutosaver saver(EditorSession s) => ProjectAutosaver(
    session: s,
    library: library,
    title: 'Glacier',
    debounce: const Duration(milliseconds: 30),
    retryDelays: const [Duration(milliseconds: 30)],
  );

  testWidgets('an untouched import creates no project', (tester) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      expect(autosave.status, SaveStatus.idle);
      expect(await autosave.flush(), isTrue);
      expect(library.projects, isEmpty);
      autosave.dispose();
      await s.close();
      expect(picker.privateFiles, isEmpty);
    });
  });

  testWidgets('the first edit creates a project that owns the source', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.exposure, 0.5);
      expect(autosave.status, SaveStatus.unsaved);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(autosave.status, SaveStatus.saved);
      final project = library.projects.single;
      expect(project.edit, s.state);
      expect(project.title, 'Glacier');
      expect(store.sourceFile(project.id).existsSync(), isTrue);

      // Closing the session must not delete project-owned media.
      autosave.dispose();
      await s.close();
      expect(store.sourceFile(project.id).existsSync(), isTrue);
      expect(picker.privateFiles, isEmpty);
    });
  });

  testWidgets('drags save once, after they are committed', (tester) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.exposure, 0.2);
      await autosave.flush();
      final before = store.saves;
      for (var i = 1; i <= 10; i++) {
        s.setAdjustment(Adjustment.contrast, i * 5.0, commit: false);
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(store.saves, before, reason: 'drafts are never written');
      s.commitDraft(AdjustOperation.light);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(store.saves, before + 1);
      expect(library.projects.single.edit, s.committed);
      autosave.dispose();
      await s.close();
    });
  });

  testWidgets('edits made during a save are saved afterwards', (tester) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.exposure, 0.2);
      final first = autosave.flush();
      s.setAdjustment(Adjustment.exposure, 0.9);
      await first;
      await autosave.flush();
      expect(autosave.status, SaveStatus.saved);
      expect(library.projects.single.edit.manual[Adjustment.exposure], 0.9);
      autosave.dispose();
      await s.close();
    });
  });

  testWidgets('failures are reported, never shown as saved, and retried', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.exposure, 0.2);
      await autosave.flush();
      store.fail = true;
      s.setAdjustment(Adjustment.exposure, 0.6);
      expect(await autosave.flush(), isFalse);
      expect(autosave.status, SaveStatus.failed);
      store.fail = false;
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(autosave.status, SaveStatus.saved);
      expect(library.projects.single.edit.manual[Adjustment.exposure], 0.6);
      autosave.dispose();
      await s.close();
    });
  });

  testWidgets('a reopened project restores its edit as the baseline', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.vibrance, 30);
      await autosave.flush();
      final saved = library.projects.single;
      autosave.dispose();
      await s.close();

      final reloaded = ProjectLibrary.withStore(ProjectStore(store.root));
      await reloaded.load();
      expect(reloaded.recoverable, {saved.id}, reason: 'closed without end');
      final media = await MediaImporter(picker)
          .openOwned(store.sourceFile(saved.id).path);
      final restored = EditorSession(
        media: media,
        profile: WorkspaceProfile.photo,
        initial: reloaded.projects.single.edit,
      );
      expect(restored.state, s.committed);
      expect(restored.hasUnsavedChanges, isFalse);
      await restored.close();
      expect(store.sourceFile(saved.id).existsSync(), isTrue);
    });
  });

  testWidgets('ending a session clears its recovery marker', (tester) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.vibrance, 30);
      await autosave.flush();
      await autosave.end();
      final reloaded = ProjectLibrary.withStore(store);
      await reloaded.load();
      expect(reloaded.recoverable, isEmpty);
      autosave.dispose();
      await s.close();
    });
  });

  testWidgets('saves keep a rename made while the project is open', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final s = await session();
      final autosave = saver(s);
      s.setAdjustment(Adjustment.exposure, 0.5);
      expect(await autosave.flush(), isTrue);
      final created = library.projects.single;
      await library.rename(created, 'Renamed');
      s.setAdjustment(Adjustment.exposure, 0.2);
      expect(await autosave.flush(), isTrue);
      final reloaded = ProjectLibrary.withStore(ProjectStore(store.root));
      await reloaded.load();
      expect(reloaded.projects.single.title, 'Renamed');
      expect(
        reloaded.projects.single.edit.manual[Adjustment.exposure],
        closeTo(0.2, 1e-9),
      );
      autosave.dispose();
      await s.close();
    });
  });
}
