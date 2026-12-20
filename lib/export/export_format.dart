/// Output encodings offered by export. Image screens list [images]; only
/// encoders verified end to end are there, and WebP decoding support does not imply WebP encoding.
enum ExportFormat {
  jpeg('image/jpeg', 'jpg', 'JPEG'),
  png('image/png', 'png', 'PNG'),

  /// Video Studio only.
  mp4('video/mp4', 'mp4', 'MP4');

  const ExportFormat(this.mimeType, this.extension, this.label);

  static const images = [jpeg, png];

  final String mimeType;
  final String extension;
  final String label;

  /// Whether the encoded file can keep transparency.
  bool get supportsAlpha => this == png;
}
