import '../discovery/artwork.dart';
import '../studios/studio_registry.dart';

enum PresetCategory {
  cinematic,
  glacierBlue,
  korean,
  analog,
  vintage,
  luxury,
  moody,
  natural,
  travel,
  wedding,
  food,
  automotive,
  monochrome,
}

enum CollectionId {
  glacier,
  goldenHour,
  analogStories,
  softSeoul,
  afterDark,
  naturalEssentials,
  luxuryEditorial,
  urbanCinema,
  weddingMemories,
  monoNoir,
  foodEditorial,
  automotiveSignature,
}

enum PresetId {
  glacialLight,
  alpineAir,
  amberTerrace,
  lastSun,
  contactPrint,
  paperFade,
  linenLight,
  peachMilk,
  neonRain,
  nightDialogue,
  softMeadow,
  daylightBalance,
  amberGlass,
  stoneAndLight,
  cityFrame,
  bluePlatform,
  ivoryVows,
  silkBouquet,
  concreteStudy,
  silverGrain,
  marketTable,
  herbAndSalt,
  graphiteDrive,
  showroomSteel,
}

enum PresetAvailability {
  inDevelopment,

  /// Some presets in a collection can be applied in Photo Studio.
  partial,

  /// Applies to the user's photos in Photo Studio.
  photoStudio,
}

class PresetCollection {
  const PresetCollection(this.id, this.category, this.cover);

  final CollectionId id;
  final PresetCategory category;
  final DiscoveryArtwork cover;

  PresetAvailability get availability {
    final available = presets.where(
      (p) => p.availability == PresetAvailability.photoStudio,
    );
    if (available.isEmpty) return PresetAvailability.inDevelopment;
    return available.length == presets.length
        ? PresetAvailability.photoStudio
        : PresetAvailability.partial;
  }

  Iterable<Preset> get presets =>
      presetCatalog.where((preset) => preset.collectionId == id);
}

class Preset {
  const Preset(
    this.id,
    this.collectionId,
    this.studioId,
    this.artwork,
    this.requiredEngine, {
    this.categoryOverride,
  });

  final PresetId id;
  final CollectionId collectionId;
  final StudioId studioId;
  final DiscoveryArtwork artwork;
  final StudioEngine requiredEngine;
  final PresetCategory? categoryOverride;

  int get version => 1;
  PresetCategory get category =>
      categoryOverride ?? collectionById(collectionId).category;

  /// Image-engine presets have an executable definition in
  /// `assets/presets/photo_presets.json`; tests keep the two in sync.
  PresetAvailability get availability => requiredEngine == StudioEngine.image
      ? PresetAvailability.photoStudio
      : PresetAvailability.inDevelopment;
}

const presetCollections = [
  PresetCollection(
    CollectionId.glacier,
    PresetCategory.glacierBlue,
    DiscoveryArtwork.ice,
  ),
  PresetCollection(
    CollectionId.goldenHour,
    PresetCategory.travel,
    DiscoveryArtwork.sunset,
  ),
  PresetCollection(
    CollectionId.analogStories,
    PresetCategory.analog,
    DiscoveryArtwork.film,
  ),
  PresetCollection(
    CollectionId.softSeoul,
    PresetCategory.korean,
    DiscoveryArtwork.cafe,
  ),
  PresetCollection(
    CollectionId.afterDark,
    PresetCategory.moody,
    DiscoveryArtwork.night,
  ),
  PresetCollection(
    CollectionId.naturalEssentials,
    PresetCategory.natural,
    DiscoveryArtwork.meadow,
  ),
  PresetCollection(
    CollectionId.luxuryEditorial,
    PresetCategory.luxury,
    DiscoveryArtwork.perfume,
  ),
  PresetCollection(
    CollectionId.urbanCinema,
    PresetCategory.cinematic,
    DiscoveryArtwork.train,
  ),
  PresetCollection(
    CollectionId.weddingMemories,
    PresetCategory.wedding,
    DiscoveryArtwork.flowers,
  ),
  PresetCollection(
    CollectionId.monoNoir,
    PresetCategory.monochrome,
    DiscoveryArtwork.mono,
  ),
  PresetCollection(
    CollectionId.foodEditorial,
    PresetCategory.food,
    DiscoveryArtwork.food,
  ),
  PresetCollection(
    CollectionId.automotiveSignature,
    PresetCategory.automotive,
    DiscoveryArtwork.car,
  ),
];

const presetCatalog = [
  Preset(
    PresetId.glacialLight,
    CollectionId.glacier,
    StudioId.photo,
    DiscoveryArtwork.ice,
    StudioEngine.image,
  ),
  Preset(
    PresetId.alpineAir,
    CollectionId.glacier,
    StudioId.realEstate,
    DiscoveryArtwork.glacier,
    StudioEngine.image,
  ),
  Preset(
    PresetId.amberTerrace,
    CollectionId.goldenHour,
    StudioId.portrait,
    DiscoveryArtwork.sunset,
    StudioEngine.image,
  ),
  Preset(
    PresetId.lastSun,
    CollectionId.goldenHour,
    StudioId.interior,
    DiscoveryArtwork.sunset,
    StudioEngine.image,
  ),
  Preset(
    PresetId.contactPrint,
    CollectionId.analogStories,
    StudioId.photo,
    DiscoveryArtwork.film,
    StudioEngine.image,
  ),
  Preset(
    PresetId.paperFade,
    CollectionId.analogStories,
    StudioId.fashion,
    DiscoveryArtwork.film,
    StudioEngine.design,
    categoryOverride: PresetCategory.vintage,
  ),
  Preset(
    PresetId.linenLight,
    CollectionId.softSeoul,
    StudioId.social,
    DiscoveryArtwork.cafe,
    StudioEngine.design,
  ),
  Preset(
    PresetId.peachMilk,
    CollectionId.softSeoul,
    StudioId.food,
    DiscoveryArtwork.cafe,
    StudioEngine.image,
  ),
  Preset(
    PresetId.neonRain,
    CollectionId.afterDark,
    StudioId.video,
    DiscoveryArtwork.night,
    StudioEngine.video,
  ),
  Preset(
    PresetId.nightDialogue,
    CollectionId.afterDark,
    StudioId.audio,
    DiscoveryArtwork.night,
    StudioEngine.audio,
  ),
  Preset(
    PresetId.softMeadow,
    CollectionId.naturalEssentials,
    StudioId.portrait,
    DiscoveryArtwork.meadow,
    StudioEngine.image,
  ),
  Preset(
    PresetId.daylightBalance,
    CollectionId.naturalEssentials,
    StudioId.interior,
    DiscoveryArtwork.meadow,
    StudioEngine.image,
  ),
  Preset(
    PresetId.amberGlass,
    CollectionId.luxuryEditorial,
    StudioId.product,
    DiscoveryArtwork.perfume,
    StudioEngine.image,
  ),
  Preset(
    PresetId.stoneAndLight,
    CollectionId.luxuryEditorial,
    StudioId.branding,
    DiscoveryArtwork.perfume,
    StudioEngine.design,
  ),
  Preset(
    PresetId.cityFrame,
    CollectionId.urbanCinema,
    StudioId.video,
    DiscoveryArtwork.train,
    StudioEngine.video,
  ),
  Preset(
    PresetId.bluePlatform,
    CollectionId.urbanCinema,
    StudioId.campaign,
    DiscoveryArtwork.train,
    StudioEngine.design,
  ),
  Preset(
    PresetId.ivoryVows,
    CollectionId.weddingMemories,
    StudioId.portrait,
    DiscoveryArtwork.flowers,
    StudioEngine.image,
  ),
  Preset(
    PresetId.silkBouquet,
    CollectionId.weddingMemories,
    StudioId.fashion,
    DiscoveryArtwork.flowers,
    StudioEngine.design,
  ),
  Preset(
    PresetId.concreteStudy,
    CollectionId.monoNoir,
    StudioId.photo,
    DiscoveryArtwork.mono,
    StudioEngine.image,
  ),
  Preset(
    PresetId.silverGrain,
    CollectionId.monoNoir,
    StudioId.branding,
    DiscoveryArtwork.mono,
    StudioEngine.design,
  ),
  Preset(
    PresetId.marketTable,
    CollectionId.foodEditorial,
    StudioId.food,
    DiscoveryArtwork.food,
    StudioEngine.image,
  ),
  Preset(
    PresetId.herbAndSalt,
    CollectionId.foodEditorial,
    StudioId.product,
    DiscoveryArtwork.food,
    StudioEngine.image,
  ),
  Preset(
    PresetId.graphiteDrive,
    CollectionId.automotiveSignature,
    StudioId.automotive,
    DiscoveryArtwork.car,
    StudioEngine.image,
  ),
  Preset(
    PresetId.showroomSteel,
    CollectionId.automotiveSignature,
    StudioId.automotive,
    DiscoveryArtwork.car,
    StudioEngine.image,
  ),
];

PresetCollection collectionById(CollectionId id) =>
    presetCollections.firstWhere((collection) => collection.id == id);
