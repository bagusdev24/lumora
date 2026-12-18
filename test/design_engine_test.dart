import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_editor.dart';
import 'package:lumora/design/design_geometry.dart';
import 'package:lumora/design/design_renderer.dart';

DesignLayer box({
  double x = .5,
  double y = .5,
  double w = .2,
  double h = .2,
  int color = 0xffff0000,
}) => DesignLayer(
  kind: LayerKind.shape,
  x: x,
  y: y,
  width: w,
  height: h,
  color: color,
);

DesignDocument page(List<DesignLayer> layers, {bool transparent = false}) =>
    DesignDocument(
      format: DesignFormat.post,
      background: 0xffffffff,
      transparent: transparent,
      layers: layers,
    );

Future<int> pixel(DesignDocument doc, int x, int y) async {
  final image = await DesignRenderer(doc, null, {}).render();
  try {
    final data = (await image.toByteData())!;
    return data.getUint32(4 * (y * image.width + x));
  } finally {
    image.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('layers get stable unique ids that survive JSON', () {
    final doc = page([box(), box()]);
    final ids = doc.layers.map((l) => l.id).toList();
    expect(ids.toSet(), hasLength(2));
    expect(ids, isNot(contains('')));
    final again = DesignDocument.fromJson(jsonDecode(jsonEncode(doc)));
    expect(again.layers.map((l) => l.id), ids);
  });

  test('only new features need the newer design schema', () {
    expect(page([box()]).extended, isFalse);
    expect(page([box().copyWith(opacity: .5)]).extended, isTrue);
    expect(page([box()], transparent: true).extended, isTrue);
    expect(
      DesignDocument(
        format: DesignFormat.landscape,
        background: 0xffffffff,
        layers: const [],
      ).extended,
      isTrue,
    );
  });

  test('custom size is validated and round trips', () {
    final doc = DesignDocument.sized(1234, 800);
    expect(doc.size, const Size(1234, 800));
    expect(DesignDocument.fromJson(jsonDecode(jsonEncode(doc))).size, doc.size);
    expect(() => DesignDocument.sized(100, 800), throwsFormatException);
    expect(() => DesignDocument.sized(4096, 4096), throwsFormatException);
  });

  test('invalid layer values are rejected', () {
    expect(() => box().copyWith(opacity: 2), throwsFormatException);
    expect(
      () => box().copyWith(crop: const Rect.fromLTRB(.5, 0, .5, 1)),
      throwsFormatException,
    );
    expect(
      () => page(List.generate(DesignDocument.limit + 1, (_) => box())),
      throwsFormatException,
    );
  });

  test('locked layers cannot be moved, deleted or restyled', () {
    final editor = DesignEditor(page([box()]));
    final id = editor.page.layers.single.id;
    editor.select(id);
    editor.setLocked(id, true);
    editor.nudge(const Offset(100, 0));
    editor.delete();
    editor.update(id, (l) => l.copyWith(color: 0xff00ff00));
    final layer = editor.page.layers.single;
    expect(layer.x, .5);
    expect(layer.color, 0xffff0000);
    editor.setLocked(id, false);
    editor.delete();
    expect(editor.page.layers, isEmpty);
    editor.undo();
    expect(editor.page.layers, hasLength(1));
  });

  test('arrange moves layers front, back, forward and backward', () {
    final editor = DesignEditor(page([box(), box(), box()]));
    final ids = editor.page.layers.map((l) => l.id).toList();
    List<String> order() => editor.page.layers.map((l) => l.id).toList();
    editor.select(ids[0]);
    editor.arrange(Arrange.front);
    expect(order(), [ids[1], ids[2], ids[0]]);
    editor.arrange(Arrange.back);
    expect(order(), ids);
    editor.arrange(Arrange.forward);
    expect(order(), [ids[1], ids[0], ids[2]]);
    editor.arrange(Arrange.backward);
    expect(order(), ids);
  });

  test('grouped layers select, move, duplicate and ungroup together', () {
    final editor = DesignEditor(page([box(x: .2), box(x: .6), box(x: .8)]));
    final ids = editor.page.layers.map((l) => l.id).toList();
    editor.select(ids[0]);
    editor.toggle(ids[1]);
    editor.group();
    editor.select(ids[2]);
    editor.select(ids[1]);
    expect(editor.selection, {ids[0], ids[1]});
    editor.nudge(const Offset(108, 0));
    expect(editor.page.layers[0].x, closeTo(.3, 1e-9));
    expect(editor.page.layers[1].x, closeTo(.7, 1e-9));
    expect(editor.page.layers[2].x, .8);
    editor.duplicate();
    expect(editor.page.layers, hasLength(5));
    final copies = editor.selected;
    expect(copies.map((l) => l.group).toSet(), hasLength(1));
    expect(copies.first.group, isNot(editor.page.layers[0].group));
    editor.ungroup();
    expect(editor.selected.map((l) => l.group), everyElement(isNull));
  });

  test('group rotation turns members about the shared center', () {
    final doc = page([box(x: .3), box(x: .7)]);
    final turned = transformLayers(
      doc,
      doc.layers.map((l) => l.id).toSet(),
      angle: math.pi / 2,
    );
    expect(turned.layers[0].x, closeTo(.5, 1e-9));
    expect(turned.layers[0].y, closeTo(.3, 1e-9));
    expect(turned.layers[1].y, closeTo(.7, 1e-9));
    expect(turned.layers[0].angle, closeTo(math.pi / 2, 1e-9));
  });

  test('align and distribute use rotated bounds', () {
    final editor = DesignEditor(page([box(x: .5, w: .4, h: .1)]));
    editor.select(editor.page.layers.single.id);
    editor.update(
      editor.selection.single,
      (l) => l.copyWith(angle: math.pi / 2),
    );
    editor.align(Align2.left);
    // Turned a quarter, the .1 height is now the horizontal extent.
    expect(editor.page.layers.single.x, closeTo(.05, 1e-9));

    final three = DesignEditor(page([box(x: .1), box(x: .2), box(x: .9)]));
    three.selectAll();
    three.distribute(horizontal: true);
    expect(three.page.layers[1].x, closeTo(.5, 1e-9));
  });

  test('snapping pulls to canvas center only within the threshold', () {
    const canvas = Size(1000, 1000);
    final near = snap(
      const Rect.fromLTWH(403, 100, 200, 100),
      const [],
      canvas,
      8,
    );
    expect(near.offset, const Offset(-3, 0));
    expect(near.vertical, [500]);
    final far = snap(
      const Rect.fromLTWH(420, 130, 200, 100),
      const [],
      canvas,
      8,
    );
    expect(far.offset, Offset.zero);
    expect(far.vertical, isEmpty);
    final edge = snap(
      const Rect.fromLTWH(296, 130, 50, 50),
      const [Rect.fromLTWH(300, 500, 100, 100)],
      canvas,
      8,
    );
    expect(edge.offset.dx, 4);
  });

  test('hidden layers are not painted and opacity blends', () async {
    expect(await pixel(page([box()]), 540, 540), 0xff0000ff);
    expect(
      await pixel(page([box().copyWith(visible: false)]), 540, 540),
      0xffffffff,
    );
    final half = await pixel(page([box().copyWith(opacity: .5)]), 540, 540);
    expect((half >> 24) & 0xff, 255);
    expect((half >> 16) & 0xff, inInclusiveRange(126, 129));
  });

  test('transparent page keeps alpha and gradient changes color', () async {
    expect(await pixel(page(const [], transparent: true), 10, 10), 0);
    final doc = DesignDocument(
      format: DesignFormat.post,
      background: 0xff000000,
      gradient: 0xffffffff,
      gradientAngle: 0,
      layers: const [],
    );
    expect(await pixel(doc, 2, 540) >> 24, lessThan(8));
    expect(await pixel(doc, 1077, 540) >> 24, greaterThan(247));
  });

  test('ellipse, triangle and stroke follow their geometry', () async {
    final circle = page([box(w: .5, h: .5).copyWith(shape: ShapeKind.ellipse)]);
    expect(await pixel(circle, 540, 540), 0xff0000ff);
    expect(await pixel(circle, 280, 280), 0xffffffff);
    final triangle = page([
      box(w: .5, h: .5).copyWith(shape: ShapeKind.triangle),
    ]);
    expect(await pixel(triangle, 290, 290), 0xffffffff);
    expect(await pixel(triangle, 540, 700), 0xff0000ff);
    final outlined = page([
      box(
        w: .5,
        h: .5,
      ).copyWith(filled: false, stroke: 0xff0000ff, strokeWidth: 20),
    ]);
    expect(await pixel(outlined, 540, 540), 0xffffffff);
    expect(await pixel(outlined, 275, 540), 0x0000ffff);
  });

  test('styled text wraps inside its box and keeps its JSON style', () async {
    final text = DesignLayer(
      kind: LayerKind.text,
      text:
          'Selamat datang di toko kami ☕ '
          'supercalifragilisticexpialidocious',
      width: .5,
      height: .8,
      color: 0xff000000,
      style: const TextSpec(size: 72, align: TextAlignment.left),
    );
    final doc = page([text]);
    final again = DesignDocument.fromJson(jsonDecode(jsonEncode(doc)));
    expect(again.layers.single.style, text.style);
    final image = await DesignRenderer(again, null, {}).render();
    final data = (await image.toByteData())!;
    var inked = 0, outside = 0;
    for (var y = 0; y < 1080; y += 3) {
      for (var x = 0; x < 1080; x += 3) {
        if (data.getUint32(4 * (y * 1080 + x)) != 0xffffffff) {
          inked++;
          if (x < 260 || x > 820) outside++;
        }
      }
    }
    image.dispose();
    expect(inked, greaterThan(100));
    expect(outside, 0);
  });
}
