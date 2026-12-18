import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/brand_kit.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/design/design_templates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every template is valid, distinct, round trips and renders', () async {
    expect(designTemplates.length, greaterThanOrEqualTo(24));
    expect(
      designTemplates.map((t) => t.id).toSet(),
      hasLength(designTemplates.length),
    );
    expect(
      designTemplates.map((t) => t.category).toSet(),
      TemplateCategory.values.toSet(),
    );
    for (final template in designTemplates) {
      for (final language in ['en', 'id']) {
        final doc = template.build(language);
        expect(doc.template, '${template.id}@1');
        expect(doc.layers.length, inInclusiveRange(3, DesignDocument.limit));
        final again = DesignDocument.fromJson(jsonDecode(jsonEncode(doc)));
        expect(jsonEncode(again), jsonEncode(doc), reason: template.id);
        final image = await DesignRenderer(
          doc,
          null,
          {},
          placeholders: true,
        ).render(128);
        image.dispose();
      }
    }
  });

  test('brand roles recolor templates but keep colors the person chose', () {
    final kit = BrandKit(
      name: 'Roles',
      palette: [0xff101010, 0xff202020, 0xff303030],
      roles: const {DesignRole.accent: 0xff404040},
    );
    final page = templateById('product-promo')!.build('en');
    final custom = page.layers.lastWhere((l) => l.kind == LayerKind.text);
    final edited = page.copyWith(
      layers: [
        for (final l in page.layers)
          l.id == custom.id
              ? l.copyWith(color: 0xffabcdef, role: DesignRole.custom)
              : l,
      ],
    );
    final applied = kit.apply(edited);
    expect(applied.background, 0xff101010);
    expect(
      applied.layers.firstWhere((l) => l.role == DesignRole.accent).color,
      0xff404040,
    );
    expect(
      applied.layers.firstWhere((l) => l.role == DesignRole.text).color,
      0xff202020,
    );
    expect(
      applied.layers.firstWhere((l) => l.id == custom.id).color,
      0xffabcdef,
    );
  });

  test('a brand logo fills the template logo slot', () {
    final logo = base64Encode(
      File('test/fixtures/media/product_alpha.png').readAsBytesSync(),
    );
    final kit = BrandKit(
      name: 'Logo',
      palette: [0xff101010, 0xffffffff],
      primary: logo,
    );
    final applied = kit.apply(templateById('brand-intro')!.build('en'));
    final slot = applied.layers.singleWhere((l) => l.name == logoSlot);
    expect(slot.kind, LayerKind.asset);
    expect(slot.asset, logo);
  });
}
