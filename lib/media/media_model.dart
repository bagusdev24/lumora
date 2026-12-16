/// Typed media boundaries shared by import, preview, and editing.
///
/// Source metadata, preview representations, and editor operations are kept
/// separate. Only image import is implemented; the other kinds mark future
/// capability boundaries and are rejected by the importer.
library;

enum MediaKind { image, video, audio, designDocument }

/// Image encodings verified end to end in this phase.
enum ImageFormat {
  jpeg('image/jpeg', 'JPEG'),
  png('image/png', 'PNG'),
  webp('image/webp', 'WebP');

  const ImageFormat(this.mimeType, this.label);
  final String mimeType;
  final String label;
}

/// Whether the importer accepts a media kind today.
const supportedImportKinds = {MediaKind.image};

/// Resource limits applied before and during import.
///
/// The defaults favor low- and mid-range Android devices. PNG has a lower pixel
/// limit because its decoder cannot downscale while decoding, so a preview
/// briefly needs a full-resolution RGBA buffer.
class MediaImportLimits {
  const MediaImportLimits({
    this.maxBytes = 64 * 1024 * 1024,
    this.maxPixels = 50000000,
    this.maxPngPixels = 24000000,
    this.maxEdge = 16384,
    this.previewLongEdge = 3072,
  });

  final int maxBytes;
  final int maxPixels;
  final int maxPngPixels;
  final int maxEdge;

  /// Upper bound for the in-memory preview's long edge, in pixels.
  final int previewLongEdge;

  int pixelLimitFor(ImageFormat format) =>
      format == ImageFormat.png ? maxPngPixels : maxPixels;
}

enum MediaImportError {
  cancelled,
  unsupportedFormat,
  invalidMedia,
  corrupted,
  permissionDenied,
  inaccessible,
  insufficientStorage,
  fileTooLarge,
  dimensionsTooLarge,
  previewFailed,
  interrupted,
  pickerUnavailable,
  processingFailed,
}

class MediaImportException implements Exception {
  const MediaImportException(this.error, [this.detail]);
  final MediaImportError error;

  /// Diagnostic detail for logs. Never shown to the user.
  final String? detail;

  @override
  String toString() => 'MediaImportException(${error.name}, $detail)';
}

/// Metadata of an imported source. Only successfully extracted values are set.
class SourceMedia {
  const SourceMedia({
    required this.id,
    required this.kind,
    required this.format,
    required this.byteSize,
    required this.pixelWidth,
    required this.pixelHeight,
    required this.importedAt,
    required this.internalPath,
    this.displayName,
    this.exifOrientation,
  });

  /// Unique internal identifier, independent of the original filename.
  final String id;
  final MediaKind kind;
  final ImageFormat format;
  final String? displayName;
  final int byteSize;

  /// Display dimensions after EXIF orientation.
  final int pixelWidth;
  final int pixelHeight;

  /// EXIF orientation value 1–8 when present and valid.
  final int? exifOrientation;
  final DateTime importedAt;

  /// Application-private working copy. Never the user's original.
  final String internalPath;

  String get mimeType => format.mimeType;
  int get pixelCount => pixelWidth * pixelHeight;
}
