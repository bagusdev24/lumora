import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_mask_store.dart';
import 'package:lumora/projects/project_store.dart';

void main() {
  group('mask documents', _documentTests);
  late Directory root;
  late ProductMaskStore store;
  late String id;

  setUp(() {
    root = Directory.systemTemp.createTempSync('lumora_product_mask');
    store = ProductMaskStore(root);
    id = ProjectStore.newId();
    Directory('${root.path}/$id').createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  test(
    'original and refined masks round-trip as project-owned files',
    () async {
      final original = ProductMask(2, 2, Uint8List.fromList([255, 128, 64, 0]));
      final refined = ProductMask(2, 2, Uint8List.fromList([255, 0, 64, 0]));
      await store.save(id, original: original, refined: refined);

      expect(MaskDocument(await store.readOriginal(id)).render(2, 2), [
        255,
        128,
        64,
        0,
      ]);
      expect(MaskDocument(await store.readRefined(id)).render(2, 2), [
        255,
        0,
        64,
        0,
      ]);
      expect(await store.readOriginal(id), isNotNull);
    },
  );

  test('corrupt mask is reported without replacing its bytes', () async {
    final original = ProductMask(1, 1, Uint8List.fromList([255]));
    await store.save(id, original: original, refined: original);
    final file = store.originalFile(id);
    final damaged = file.readAsBytesSync()..last = 0;
    file.writeAsBytesSync(damaged);

    await expectLater(store.readOriginal(id), throwsFormatException);
    expect(file.readAsBytesSync(), damaged);
  });

  test('invalid project IDs cannot access files', () async {
    expect(() => store.originalFile('../outside'), throwsArgumentError);
  });

  test(
    'linked mask destination cannot redirect a write outside the project',
    () async {
      final outside = File('${root.path}/outside.bin')
        ..writeAsStringSync('safe');
      Link(store.originalFile(id).path).createSync(outside.path);
      final mask = ProductMask(1, 1, Uint8List.fromList([255]));
      await expectLater(
        store.save(id, original: mask, refined: mask),
        throwsA(isA<FileSystemException>()),
      );
      expect(outside.readAsStringSync(), 'safe');
    },
  );
}

void _documentTests() {
  late Directory root;
  late ProductMaskStore store;
  late String id;

  setUp(() {
    root = Directory.systemTemp.createTempSync('lumora_mask_doc');
    store = ProductMaskStore(root);
    id = ProjectStore.newId();
    Directory('${root.path}/$id').createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  MaskDocument edited() {
    var document = MaskDocument(
      ProductMask(1, 1, Uint8List.fromList([255])),
      workingWidth: 24,
      workingHeight: 16,
    );
    for (var i = 0; i < MaskDocument.maxStrokes + 3; i++) {
      document = document.apply(
        MaskStroke(
          mode: i.isEven ? MaskBrushMode.erase : MaskBrushMode.restore,
          points: [MaskPoint(i / 120, 0.5), const MaskPoint(0.9, 0.1)],
          radius: 0.05 + (i % 5) / 50,
          hardness: (i % 3) / 2,
        ),
      );
    }
    return document.undo();
  }

  test(
    'a mask document round-trips with base, strokes, and working size',
    () async {
      final document = edited();
      final name = await store.writeDocument(id, document);
      expect(ProductMaskStore.isMaskFileName(name), isTrue);
      final read = await store.readDocument(id, name);
      expect(read.base, isNotNull);
      expect(read.canUndo, isTrue);
      expect(read.canRedo, isFalse);
      expect(read.workingWidth, 24);
      expect(read.activeStrokes.length, document.activeStrokes.length);
      expect(read.render(31, 17), document.render(31, 17));
    },
  );

  test(
    'each write uses a new revision and cleanup keeps the referenced one',
    () async {
      final first = await store.writeDocument(id, edited());
      final second = await store.writeDocument(id, edited().undo());
      expect(first, isNot(second));
      File('${root.path}/$id/mask-${'f' * 32}.lmsk.tmp').writeAsStringSync('x');
      await store.removeUnreferenced(id, keep: {second});
      final names = Directory('${root.path}/$id')
          .listSync()
          .map((e) => e.uri.pathSegments.last)
          .toSet();
      expect(names, {second});
    },
  );

  test(
    'a corrupt or truncated document is rejected and left untouched',
    () async {
      final name = await store.writeDocument(id, edited());
      final file = File('${root.path}/$id/$name');
      final bytes = file.readAsBytesSync();
      final damaged = Uint8List.fromList(bytes)..[bytes.length - 3] ^= 0xff;
      file.writeAsBytesSync(damaged);
      await expectLater(store.readDocument(id, name), throwsFormatException);
      expect(file.readAsBytesSync(), damaged);
      file.writeAsBytesSync(bytes.sublist(0, bytes.length - 9));
      await expectLater(store.readDocument(id, name), throwsFormatException);
    },
  );

  test('document names outside the revision pattern are refused', () async {
    expect(
      () => store.readDocument(id, '../$id/mask.lmsk'),
      throwsArgumentError,
    );
  });

  test('a linked document is never followed', () async {
    final name = await store.writeDocument(id, edited());
    final path = '${root.path}/$id/$name';
    final outside = File('${root.path}/outside.lmsk')
      ..writeAsBytesSync(File(path).readAsBytesSync());
    File(path).deleteSync();
    Link(path).createSync(outside.path);
    await expectLater(
      store.readDocument(id, name),
      throwsA(isA<FileSystemException>()),
    );
  });
}
