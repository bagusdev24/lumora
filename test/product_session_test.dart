import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/product/product_composition.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/product/product_session.dart';
import 'package:lumora/product/product_templates.dart';

MaskStroke _stroke([double x = 0.5]) => MaskStroke(
  mode: MaskBrushMode.erase,
  points: [MaskPoint(x, 0.5)],
  radius: 0.1,
  hardness: 1,
);

ProductSession _session() => ProductSession(
  initial: ProductState(
    edit: ProductEdit.initial,
    mask: MaskDocument(initialCoverage(), workingWidth: 64, workingHeight: 64),
  ),
);

void main() {
  test(
    'worker consolidation is undoable and never replaces a newer edit',
    () async {
      final session = _session();
      for (var i = 0; i < 100; i++) {
        session.addStroke(_stroke(i / 100));
      }
      final full = session.mask;
      final pending = session.consolidateStroke(_stroke());
      session.undo();
      expect(await pending, isFalse);
      expect(session.mask.activeStrokes, hasLength(99));
      session.redo();
      expect(await session.consolidateStroke(_stroke()), isTrue);
      expect(session.mask.render(64, 64), full.apply(_stroke()).render(64, 64));
      session.undo();
      expect(session.mask, same(full));
    },
  );
  test('edits and strokes share one undo history', () {
    final session = _session();
    session.commit(
      ProductEdit.initial.copyWith(
        background: const ProductBackgroundSpec.solid(0xFFFFFFFF),
      ),
      ProductOperation.background,
    );
    session.addStroke(_stroke());
    expect(session.mask.activeStrokes, hasLength(1));
    expect(session.undoOperation, ProductOperation.mask);

    session.undo();
    expect(session.mask.activeStrokes, isEmpty);
    expect(session.edit.background.kind, ProductBackgroundKind.solid);
    session.undo();
    expect(session.edit, ProductEdit.initial);
    expect(session.canUndo, isFalse);
    session.redo();
    session.redo();
    expect(session.mask.activeStrokes, hasLength(1));
    expect(session.canRedo, isFalse);
  });

  test('slider drafts preview without entering history until committed', () {
    final session = _session();
    var notified = 0;
    session.addListener(() => notified++);
    for (final scale in [0.5, 0.6, 0.7]) {
      session.draft(
        session.committed.edit.copyWith(
          transform: ProductTransform(scale: scale),
        ),
      );
    }
    expect(session.edit.transform.scale, 0.7);
    expect(session.committed.edit, ProductEdit.initial);
    expect(session.isDragging, isTrue);
    expect(session.canUndo, isFalse);
    session.commitDraft(ProductOperation.transform);
    expect(session.isDragging, isFalse);
    expect(session.committed.edit.transform.scale, 0.7);
    session.undo();
    expect(session.edit.transform.scale, ProductEdit.defaultScale);
    expect(notified, greaterThanOrEqualTo(5));
  });

  test('committing an unchanged state adds no history entry', () {
    final session = _session();
    session.commit(ProductEdit.initial, ProductOperation.transform);
    expect(session.canUndo, isFalse);
  });

  test('history stays bounded and keeps the newest states', () {
    final session = _session();
    for (var i = 0; i < ProductSession.maxHistory + 20; i++) {
      session.addStroke(_stroke(i / 200));
    }
    var undos = 0;
    while (session.canUndo) {
      session.undo();
      undos++;
    }
    expect(undos, ProductSession.maxHistory);
  });

  test('template application, customization, and reset are undoable', () {
    final session = _session();
    final template = productTemplates.last;
    session.applyTemplate(template);
    expect(session.edit.template?.id, template.id);
    session.commit(
      session.edit.copyWith(shadow: const ProductShadow(opacity: 0.8)),
      ProductOperation.shadow,
    );
    expect(session.edit.isTemplateModified, isTrue);
    session.resetToTemplate();
    expect(session.edit.isTemplateModified, isFalse);
    session.resetEdit();
    expect(session.edit, ProductEdit.initial);
    session.undo();
    expect(session.edit.template?.id, template.id);
  });

  test('mask reset keeps the composition and can be undone', () {
    final session = _session()..addStroke(_stroke());
    session.commit(
      session.edit.copyWith(transform: const ProductTransform(scale: 0.4)),
      ProductOperation.transform,
    );
    session.resetMask();
    expect(session.mask.activeStrokes, isEmpty);
    expect(session.edit.transform.scale, 0.4);
    session.undo();
    expect(session.mask.activeStrokes, hasLength(1));
  });
}
