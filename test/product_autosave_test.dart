import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_import.dart';
import 'package:lumora/product/product_autosave.dart';
import 'package:lumora/product/product_composition.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_mask_store.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/product/product_session.dart';
import 'package:lumora/projects/project_autosave.dart' show SaveStatus;
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';

import 'support/fixture_picker.dart';

class _FlakyStore extends ProjectStore {
  _FlakyStore(super.root);
  bool fail = false;

  @override
  Future<void> save(Project project) async {
    if (fail) throw const FileSystemException('disk full');
    await super.save(project);
  }
}

MaskStroke _stroke(double x) => MaskStroke(
  mode: MaskBrushMode.erase,
  points: [MaskPoint(x, 0.5)],
  radius: 0.1,
  hardness: 1,
);

void main() {
  late Directory root;
  late _FlakyStore store;
  late ProjectLibrary library;
  late FixturePicker picker;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('lumora_product_autosave');
    store = _FlakyStore(Directory('${root.path}/projects'));
    library = ProjectLibrary.withStore(store);
    await library.load();
    picker = FixturePicker('product_alpha.png');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<(ProductSession, ProductAutosaver, ImportedMedia)> start() async {
    final media = await MediaImporter(picker)
        .importImage(MediaSource.photoPicker);
    final session = ProductSession(
      initial: ProductState(
        edit: ProductEdit.initial,
        mask: MaskDocument(initialCoverage()),
      ),
    );
    final saver = ProductAutosaver(
      session: session,
      library: library,
      media: media,
      title: 'Perfume',
      initialization: MaskInitialization.sourceAlpha,
      debounce: const Duration(milliseconds: 20),
      retryDelays: const [Duration(milliseconds: 20)],
    );
    return (session, saver, media);
  }

  List<String> projectFiles(String id) =>
      store
          .projectDir(id)
          .listSync()
          .map((e) => e.uri.pathSegments.last)
          .toList()
        ..sort();

  testWidgets('a save during a slow thumbnail render still gets a thumbnail '
      'of the latest state', (tester) async {
    await tester.runAsync(() async {
      final media = await MediaImporter(picker)
          .importImage(MediaSource.photoPicker);
      final session = ProductSession(
        initial: ProductState(
          edit: ProductEdit.initial,
          mask: MaskDocument(initialCoverage()),
        ),
      );
      final rendered = <ProductState>[];
      final gate = Completer<void>();
      final saver = ProductAutosaver(
        session: session,
        library: library,
        media: media,
        title: 'Perfume',
        initialization: MaskInitialization.sourceAlpha,
        debounce: const Duration(milliseconds: 20),
        retryDelays: const [Duration(milliseconds: 20)],
        thumbnail: (state) async {
          rendered.add(state);
          if (rendered.length == 1) await gate.future;
          return Uint8List.fromList([rendered.length]);
        },
      );
      session.addStroke(_stroke(0.3));
      expect(await saver.flush(), isTrue);
      session.addStroke(_stroke(0.6));
      expect(await saver.flush(), isTrue);
      gate.complete();
      final id = library.projects.single.id;
      for (var i = 0; i < 50 && rendered.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(rendered.last.mask, same(session.mask));
      expect(library.thumbnailFile(id).readAsBytesSync(), [2]);
      saver.dispose();
      await media.release();
    });
  });

  testWidgets('an untouched import creates no project', (tester) async {
    await tester.runAsync(() async {
      final (_, saver, media) = await start();
      expect(await saver.flush(), isTrue);
      expect(library.projects, isEmpty);
      saver.dispose();
      await media.release();
      expect(picker.privateFiles, isEmpty);
    });
  });

  testWidgets('the first edit creates a product project that owns the source '
      'and a mask revision', (tester) async {
    await tester.runAsync(() async {
      final (session, saver, media) = await start();
      session.addStroke(_stroke(0.3));
      expect(saver.status, SaveStatus.unsaved);
      expect(await saver.flush(), isTrue);
      final project = library.projects.single;
      expect(project.studio, ProjectStudio.product);
      expect(project.product!.initialization, MaskInitialization.sourceAlpha);
      final masks = ProductMaskStore(store.root);
      final saved = await masks.readDocument(
        project.id,
        project.product!.maskFile,
      );
      expect(saved.render(10, 10), session.mask.render(10, 10));
      expect(media.isTransferred, isTrue);
      await media.release();
      expect(store.sourceFile(project.id).existsSync(), isTrue);
      saver.dispose();
    });
  });

  testWidgets('a new mask revision is published before the manifest and old '
      'revisions are removed afterwards', (tester) async {
    await tester.runAsync(() async {
      final (session, saver, _) = await start();
      session.addStroke(_stroke(0.3));
      await saver.flush();
      final first = library.projects.single.product!.maskFile;

      session.commit(
        session.edit.copyWith(transform: const ProductTransform(scale: 0.5)),
        ProductOperation.transform,
      );
      await saver.flush();
      expect(
        library.projects.single.product!.maskFile,
        first,
        reason: 'an edit-only change keeps the mask revision',
      );

      session.addStroke(_stroke(0.6));
      await saver.flush();
      final project = library.projects.single;
      final second = project.product!.maskFile;
      expect(second, isNot(first));
      expect(project.product!.edit.transform.scale, 0.5);
      expect(projectFiles(project.id), [
        'editing',
        second,
        'project.json',
        'source.media',
      ]);
      saver.dispose();
    });
  });

  testWidgets(
    'an interrupted manifest write keeps a consistent mask reference',
    (tester) async {
      await tester.runAsync(() async {
        final (session, saver, _) = await start();
        session.addStroke(_stroke(0.3));
        await saver.flush();
        final id = library.projects.single.id;
        final first = library.projects.single.product!.maskFile;

        store.fail = true;
        session.addStroke(_stroke(0.7));
        expect(await saver.flush(), isFalse);
        expect(saver.status, SaveStatus.failed);
        final onDisk = (await ProjectStore(
          store.root,
        ).loadAll()).projects.single;
        expect(onDisk.product!.maskFile, first);
        expect(
          File('${store.projectDir(id).path}/$first').existsSync(),
          isTrue,
        );

        store.fail = false;
        expect(await saver.flush(), isTrue);
        final recovered = (await ProjectStore(
          store.root,
        ).loadAll()).projects.single;
        final masks = ProductMaskStore(store.root);
        final saved = await masks.readDocument(id, recovered.product!.maskFile);
        expect(saved.activeStrokes, hasLength(2));
        saver.dispose();
      });
    },
  );

  testWidgets('rapid edits during a save end with the latest state saved', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final (session, saver, _) = await start();
      for (var i = 0; i < 6; i++) {
        session.addStroke(_stroke(i / 10));
        saver.flush().ignore();
      }
      expect(await saver.flush(), isTrue);
      final project = library.projects.single;
      final saved = await ProductMaskStore(store.root)
          .readDocument(project.id, project.product!.maskFile);
      expect(saved.activeStrokes, hasLength(6));
      expect(projectFiles(project.id).where((f) => f.startsWith('mask-')), [
        project.product!.maskFile,
      ]);
      saver.dispose();
    });
  });

  testWidgets('an adopted background belongs to the project and cleanup keeps '
      'files that history still references', (tester) async {
    await tester.runAsync(() async {
      final (session, saver, _) = await start();
      final backgroundPicker = FixturePicker('landscape.png');
      final background = await MediaImporter(backgroundPicker)
          .importImage(MediaSource.photoPicker);
      final name = await saver.adoptBackground(background);
      expect(isBackgroundFileName(name), isTrue);
      expect(background.isTransferred, isTrue);
      await background.release();
      session.commit(
        session.edit.copyWith(background: ProductBackgroundSpec.image(name)),
        ProductOperation.background,
      );
      session.commit(
        session.edit.copyWith(
          background: const ProductBackgroundSpec.solid(0xFFFFFFFF),
        ),
        ProductOperation.background,
      );
      expect(await saver.end(), isTrue);
      final id = library.projects.single.id;
      expect(projectFiles(id), contains(name), reason: 'undo can return to it');

      saver.dispose();
      session.resetEdit();
      final fresh = ProductSession(initial: session.committed);
      final next = ProductAutosaver(
        session: fresh,
        library: library,
        media: null,
        title: 'Perfume',
        initialization: MaskInitialization.sourceAlpha,
        project: library.projects.single,
      );
      expect(await next.end(), isTrue);
      expect(projectFiles(id), isNot(contains(name)));
      next.dispose();
    });
  });
}
