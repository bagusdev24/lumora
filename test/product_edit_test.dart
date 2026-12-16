import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_composition.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/product/product_templates.dart';

void main() {
  group('mask initialization and capability', () {
    test('an opaque source starts fully visible from manual coverage', () {
      final opaque = RgbaBuffer(
        2,
        1,
        Uint8List.fromList([10, 20, 30, 255, 40, 50, 60, 255]),
      );
      expect(maskInitializationFor(opaque), MaskInitialization.fullCoverage);
      final coverage = initialCoverage();
      expect(coverage.sample(0, 0), 255);
      expect(coverage.sample(1, 1), 255);
    });

    test('a transparent PNG keeps its own alpha as the starting cutout', () {
      final cutout = RgbaBuffer(
        2,
        1,
        Uint8List.fromList([10, 20, 30, 0, 40, 50, 60, 128]),
      );
      expect(maskInitializationFor(cutout), MaskInitialization.sourceAlpha);
    });

    test('automatic background removal is unavailable in this build', () {
      expect(productSegmentation.status, AutoSegmentationStatus.unavailable);
      expect(productSegmentation.canSegment, isFalse);
      expect(
        () => productSegmentation.segment(
          RgbaBuffer(1, 1, Uint8List.fromList([0, 0, 0, 255])),
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('ProductEdit', () {
    final custom = ProductEdit.initial.copyWith(
      canvasWidth: 1080,
      canvasHeight: 1350,
      background: const ProductBackgroundSpec.gradient(
        0xFFEAF6FF,
        0xFF1579E6,
        axis: GradientAxis.horizontal,
      ),
      transform: const ProductTransform(
        centerX: 0.4,
        centerY: 0.6,
        scale: 0.7,
        rotationRadians: 0.3,
      ),
      shadow: const ProductShadow(
        opacity: 0.3,
        offsetX: 0.01,
        offsetY: 0.04,
        softness: 0.02,
      ),
      adjustments: Adjustments.neutral
          .withValue(Adjustment.exposure, 0.5)
          .withValue(Adjustment.saturation, 20),
    );

    test('round-trips through JSON with equal value semantics', () {
      final decoded = ProductEdit.fromJson(
        jsonDecode(jsonEncode(custom.toJson())),
      );
      expect(decoded, custom);
      expect(decoded.hashCode, custom.hashCode);
      expect(decoded == ProductEdit.initial, isFalse);
    });

    test('an image background keeps only a project-owned file reference', () {
      final edit = custom.copyWith(
        background: ProductBackgroundSpec.image(
          'background-${'a' * 32}.media',
          imageTransform: const ProductTransform(centerX: 0.3, scale: 1.5),
        ),
      );
      expect(ProductEdit.fromJson(jsonDecode(jsonEncode(edit.toJson()))), edit);
      final json = edit.toJson();
      (json['background'] as Map)['imageFile'] = '../../outside.media';
      expect(() => ProductEdit.fromJson(json), throwsFormatException);
    });

    test('rejects out-of-range and unknown values', () {
      Map<String, Object?> json() =>
          jsonDecode(jsonEncode(custom.toJson())) as Map<String, Object?>;
      for (final mutate in <void Function(Map<String, Object?>)>[
        (j) => j['canvasWidth'] = 0,
        (j) => j['canvasHeight'] = 100000,
        (j) => (j['transform'] as Map)['scale'] = 0,
        (j) => (j['transform'] as Map)['centerX'] = 2,
        (j) => (j['shadow'] as Map)['softness'] = 0.5,
        (j) => (j['background'] as Map)['kind'] = 'hologram',
        (j) => j['version'] = 99,
      ]) {
        final data = json();
        mutate(data);
        expect(() => ProductEdit.fromJson(data), throwsFormatException);
      }
    });

    test('applying a template stores an immutable snapshot of its values', () {
      final template = productTemplates.firstWhere(
        (t) => t.id == 'product.luxury_noir',
      );
      final applied = custom.applyTemplate(template);
      expect(applied.canvasWidth, template.canvasWidth);
      expect(applied.canvasHeight, template.canvasHeight);
      expect(applied.transform, template.transform);
      expect(applied.shadow, template.shadow);
      expect(applied.adjustments, custom.adjustments);
      final snapshot = applied.template!;
      expect(snapshot.id, 'product.luxury_noir');
      expect(snapshot.schemaVersion, productTemplateSchemaVersion);
      expect(snapshot.background, applied.background);
      final decoded = ProductEdit.fromJson(
        jsonDecode(jsonEncode(applied.toJson())),
      );
      expect(decoded.template, snapshot);
      expect(decoded.isTemplateModified, isFalse);
      expect(
        decoded
            .copyWith(shadow: const ProductShadow(opacity: 0.9))
            .isTemplateModified,
        isTrue,
      );
    });
  });
}
