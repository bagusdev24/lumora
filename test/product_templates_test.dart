import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_templates.dart';

void main() {
  test('twelve versioned product templates have distinct stable IDs', () {
    expect(productTemplates.length, 12);
    expect(productTemplates.map((t) => t.id).toSet().length, 12);
    expect(productTemplates.every((t) => t.schemaVersion == 1), isTrue);
    expect(
      productTemplates.map((t) => t.id),
      contains('product.clean_commerce'),
    );
  });

  test(
    'Clean Commerce renders the user product over its actual white canvas',
    () {
      final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
      final template = productTemplates.firstWhere(
        (item) => item.id == 'product.clean_commerce',
      );
      final result = template.renderPreview(
        foreground: foreground,
        mask: Uint8List.fromList([255]),
        width: 3,
        height: 1,
      );
      expect(result.pixels.sublist(0, 4), [255, 255, 255, 255]);
      expect(result.pixels.sublist(4, 8), [255, 0, 0, 255]);
    },
  );

  test('every template executes the same real-pixel composition contract', () {
    final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
    for (final template in productTemplates) {
      final result = template.renderPreview(
        foreground: foreground,
        mask: Uint8List.fromList([255]),
        width: 9,
        height: 9,
      );
      expect(result.pixels.length, 9 * 9 * 4, reason: template.id);
      expect(result.pixels[3], 255, reason: template.id);
    }
  });
}
