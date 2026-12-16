/// Output encodings offered by export. Only encoders verified end to end
/// are listed; WebP decoding support does not imply WebP encoding.
enum ExportFormat {
  jpeg('image/jpeg', 'jpg', 'JPEG'),
  png('image/png', 'png', 'PNG');

  const ExportFormat(this.mimeType, this.extension, this.label);
  final String mimeType;
  final String extension;
  final String label;

  /// Whether the encoded file can keep transparency.
  bool get supportsAlpha => this == png;
}
