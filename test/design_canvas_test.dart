import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_renderer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'one drag is one undo and normalized layers survive story resize and JSON',
    () {
      final start = DesignDocument.post();
      final session = DesignHistory(start);
      final shape = DesignLayer(
        kind: LayerKind.shape,
        x: .25,
        y: .75,
        width: .25,
        height: .2,
        color: 0xffcc5500,
      );
      session.commit(start.add(shape));
      session.commit(
        session.current.replace(1, shape.copyWith(x: .4, angle: 1)),
      );
      session.undo();
      expect(session.current.layers.last.x, .25);
      session.redo();
      final story = session.current.copyWith(format: DesignFormat.story);
      final saved = DesignDocument.fromJson(jsonDecode(jsonEncode(story)));
      expect(saved.layers.last.x, .4);
      expect(saved.layers.last.angle, 1);
      expect(saved.format.size, const Size(1080, 1920));
      session.undo();
      session.commit(start.copyWith(format: DesignFormat.thumbnail));
      expect(session.canRedo, isFalse);
      expect(session.current.format.size, const Size(1280, 720));
    },
  );

  test('preview and export place the same top layer over a story', () async {
    final page = DesignDocument(
      format: DesignFormat.story,
      background: 0xff009900,
      layers: [
        DesignLayer(
          kind: LayerKind.shape,
          width: .4,
          height: .3,
          color: 0xffcc5500,
          angle: .3,
        ),
        DesignLayer(
          kind: LayerKind.text,
          text: 'Lumora',
          y: .2,
          height: .1,
          width: .8,
        ),
      ],
    );
    for (final edge in [384, 1920]) {
      final image = await DesignRenderer(page, null, {}).render(edge);
      try {
        expect(image.width, edge * 9 ~/ 16);
        final bytes = (await image.toByteData())!;
        expect(bytes.getUint32(0), 0x009900ff);
        expect(
          bytes.getUint32(
            4 * (image.height ~/ 2 * image.width + image.width ~/ 2),
          ),
          0xcc5500ff,
        );
      } finally {
        image.dispose();
      }
    }
  });
}
