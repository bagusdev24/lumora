/// Original, versioned Product Studio compositions. IDs do not overlap with
/// the photo preset catalog. Every definition uses executable pixel operations.
library;

import 'dart:typed_data';

import '../processing/pixel_renderer.dart';
import 'product_composition.dart';

const productTemplateSchemaVersion = 1;

class ProductTemplate {
  const ProductTemplate({
    required this.id,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.background,
    this.transform = const ProductTransform(scale: 0.78),
    this.shadow = const ProductShadow(
      opacity: 0.22,
      offsetY: 0.035,
      softness: 0.018,
    ),
  });

  final String id;
  int get schemaVersion => productTemplateSchemaVersion;
  final int canvasWidth;
  final int canvasHeight;
  final ProductBackground background;
  final ProductTransform transform;
  final ProductShadow shadow;

  RgbaBuffer renderPreview({
    required RgbaBuffer foreground,
    required Uint8List mask,
    required int width,
    required int height,
  }) => composeProduct(
    foreground: foreground,
    mask: mask,
    canvasWidth: width,
    canvasHeight: height,
    background: background,
    transform: transform,
    shadow: shadow,
  );
}

const productTemplates = <ProductTemplate>[
  ProductTemplate(
    id: 'product.clean_commerce',
    canvasWidth: 2000,
    canvasHeight: 2000,
    background: ProductBackground.solid(0xFFFFFFFF),
    transform: ProductTransform(),
    shadow: ProductShadow(),
  ),
  ProductTemplate(
    id: 'product.luxury_noir',
    canvasWidth: 1080,
    canvasHeight: 1350,
    background: ProductBackground.linearGradient(0xFF242426, 0xFF09090B),
    shadow: ProductShadow(opacity: 0.42, offsetY: 0.04, softness: 0.02),
  ),
  ProductTemplate(
    id: 'product.glacier_product',
    canvasWidth: 1080,
    canvasHeight: 1080,
    background: ProductBackground.linearGradient(0xFFEAF6FF, 0xFFB9DEFF),
  ),
  ProductTemplate(
    id: 'product.soft_pastel',
    canvasWidth: 1080,
    canvasHeight: 1350,
    background: ProductBackground.linearGradient(0xFFFFF3F5, 0xFFE9E4F7),
  ),
  ProductTemplate(
    id: 'product.natural_essence',
    canvasWidth: 1080,
    canvasHeight: 1080,
    background: ProductBackground.linearGradient(0xFFF6F3E9, 0xFFDDE7D6),
  ),
  ProductTemplate(
    id: 'product.minimal_studio',
    canvasWidth: 1080,
    canvasHeight: 1080,
    background: ProductBackground.solid(0xFFF3F3F1),
  ),
  ProductTemplate(
    id: 'product.premium_beauty',
    canvasWidth: 1080,
    canvasHeight: 1350,
    background: ProductBackground.linearGradient(0xFFFFF1EB, 0xFFEBD2C9),
    transform: ProductTransform(scale: 0.7),
  ),
  ProductTemplate(
    id: 'product.food_catalog',
    canvasWidth: 2000,
    canvasHeight: 2000,
    background: ProductBackground.solid(0xFFFFF8EA),
    transform: ProductTransform(scale: 0.83),
  ),
  ProductTemplate(
    id: 'product.modern_technology',
    canvasWidth: 1920,
    canvasHeight: 1080,
    background: ProductBackground.linearGradient(0xFF273748, 0xFF101821),
    transform: ProductTransform(scale: 0.72),
    shadow: ProductShadow(opacity: 0.38, offsetY: 0.05, softness: 0.025),
  ),
  ProductTemplate(
    id: 'product.fashion_catalog',
    canvasWidth: 1080,
    canvasHeight: 1350,
    background: ProductBackground.solid(0xFFEAE6E0),
    transform: ProductTransform(scale: 0.85),
  ),
  ProductTemplate(
    id: 'product.warm_lifestyle',
    canvasWidth: 1080,
    canvasHeight: 1350,
    background: ProductBackground.linearGradient(0xFFF4E8D9, 0xFFC8A78C),
  ),
  ProductTemplate(
    id: 'product.bold_campaign',
    canvasWidth: 1080,
    canvasHeight: 1920,
    background: ProductBackground.linearGradient(0xFFE44C58, 0xFF7B1938),
    transform: ProductTransform(centerY: 0.46, scale: 0.7),
    shadow: ProductShadow(opacity: 0.35, offsetY: 0.045, softness: 0.023),
  ),
];
