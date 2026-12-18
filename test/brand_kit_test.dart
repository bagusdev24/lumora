import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/brand_kit.dart';
import 'package:lumora/design/design_asset.dart';
import 'package:lumora/design/design_document.dart';

void main() {
  test('local brands survive restart, duplication, editing and deletion without changing designs', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = BrandStore(dir);
    final kit = BrandKit(
      name: 'Aurora',
      palette: [0xff112233, 0xffeeeeee],
      bold: false,
    );
    await store.save(kit);
    final page = kit.apply(
      DesignDocument.post().add(
        DesignLayer(kind: LayerKind.text, text: 'Winter'),
      ),
    );
    final copy = await store.duplicate(kit);
    await store.save(
      BrandKit(id: kit.id, name: 'Spring', palette: [0xff111111, 0xffffffff]),
    );
    final reopened = await BrandStore(dir).load();
    expect(reopened.map((k) => k.name), contains('Spring'));
    expect(reopened, hasLength(2));
    await store.delete(copy.id);
    expect((await store.load()).single.name, 'Spring');
    expect(page.layers.last.color, 0xffeeeeee);
    expect(page.layers.last.bold, isFalse);
    expect(page.background, 0xff112233);
    expect(() => store.delete('../x'), throwsFormatException);
  });

  test('embedded assets survive deletion of both brand profiles', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = BrandStore(dir);
    final logo = base64Encode(
      File('test/fixtures/media/product_alpha.png').readAsBytesSync(),
    );
    final other = base64Encode(
      File('test/fixtures/media/landscape.png').readAsBytesSync(),
    );
    final kit = BrandKit(
      name: 'Studio',
      palette: [0xff112233, 0xffeeddcc],
      primary: logo,
      secondary: other,
      assets: [logo],
    );
    await store.save(kit);
    final copy = await store.duplicate((await store.load()).single);
    final snapshot = jsonEncode(
      DesignDocument.post().add(
        DesignLayer(kind: LayerKind.asset, asset: copy.primary),
      ),
    );
    await store.delete(kit.id);
    await store.delete(copy.id);
    final restored = DesignDocument.fromJson(jsonDecode(snapshot));
    expect(restored.layers.last.asset, logo);
    expect(copy.secondary, other);
    expect(copy.assets.single, logo);
    expect(
      () => DesignAsset.bytes(
        base64Encode(
          File('test/fixtures/media/dimension_bomb.png').readAsBytesSync(),
        ),
      ),
      throwsFormatException,
    );
  });
}
