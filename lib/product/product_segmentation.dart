/// The replaceable boundary between Product Studio and automatic foreground
/// segmentation.
///
/// Alpha semantics: the effective product alpha is
/// `sourceAlpha × coverage / 255`. The source alpha always comes from the
/// original pixels; a coverage mask never contains it, so it is applied once.
/// Manual editing and a transparent PNG both start from full coverage, and
/// restore returns to that coverage, so it can never reveal pixels the source
/// itself marks as transparent. A future provider supplies a coverage mask
/// instead of full coverage; nothing else in Product Studio changes.
library;

import 'dart:typed_data';

import '../processing/pixel_renderer.dart';
import 'product_mask.dart';

/// How a product's starting coverage was obtained.
enum MaskInitialization {
  /// An opaque photo: everything visible, background removed by hand.
  fullCoverage,

  /// A transparent image: its own alpha is the starting cutout.
  sourceAlpha,

  /// A segmentation provider produced the starting coverage.
  automatic,
}

/// Availability of automatic background removal.
enum AutoSegmentationStatus {
  /// No model ships with this build.
  unavailable,

  /// Internal technical testing only; never in a distributed build.
  experimental,

  /// A licensed, verified on-device model.
  production,
}

abstract interface class SegmentationProvider {
  AutoSegmentationStatus get status;

  /// Whether the user may run automatic segmentation in this build.
  bool get canSegment;

  /// Returns a coverage mask for [source]. Throws [UnsupportedError] when
  /// [canSegment] is false.
  Future<ProductMask> segment(RgbaBuffer source);
}

/// The production build: no model, no runtime, no network.
class UnavailableSegmentation implements SegmentationProvider {
  const UnavailableSegmentation();

  @override
  AutoSegmentationStatus get status => AutoSegmentationStatus.unavailable;

  @override
  bool get canSegment => false;

  @override
  Future<ProductMask> segment(RgbaBuffer source) =>
      throw UnsupportedError('Automatic background removal is unavailable');
}

/// The provider used by the app. Model research stays outside the app until
/// the licensing and Android gates in docs/PRODUCT_STUDIO_MODEL_RESEARCH.md
/// pass.
const SegmentationProvider productSegmentation = UnavailableSegmentation();

/// Full coverage at any output size.
ProductMask initialCoverage() => ProductMask(1, 1, Uint8List.fromList([255]));

MaskInitialization maskInitializationFor(RgbaBuffer source) {
  final pixels = source.pixels;
  for (var i = 3; i < pixels.length; i += 4) {
    if (pixels[i] != 255) return MaskInitialization.sourceAlpha;
  }
  return MaskInitialization.fullCoverage;
}
