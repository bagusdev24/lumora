enum DiscoveryArtwork {
  glacier,
  film,
  sunset,
  cafe,
  night,
  meadow,
  perfume,
  train,
  flowers,
  mono,
  food,
  car,
  ice,
  studioTable;

  String get asset => switch (this) {
    DiscoveryArtwork.glacier => 'assets/images/glacier.webp',
    DiscoveryArtwork.studioTable => 'assets/images/studio_table.webp',
    _ => 'assets/images/catalog/$name.webp',
  };

  // All bundled images are original editorial artwork generated for Lumora.
  String get licenseRecord => 'docs/ASSET_LICENSES.md';
}
