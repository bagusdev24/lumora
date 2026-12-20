import '../discovery/artwork.dart';

enum StudioId {
  photo,
  product,
  social,
  campaign,
  video,
  audio,
  portrait,
  interior,
  food,
  automotive,
  fashion,
  branding,
  realEstate,
}

enum StudioCategory { photography, business, design, media }

enum StudioMedia { image, video, audio, text, vector }

enum StudioFormat { jpeg, png, webp, mp4, wav, zip, pdf, svg }

enum StudioEngine { presets, image, design, video, audio, export }

enum StudioAvailability { inDevelopment, earlyAccess, available }

/// Workflow capabilities that can be enabled independently per studio.
enum StudioCapability {
  mediaImport,
  mediaPreview,
  geometryEditing,
  presetProcessing,

  /// Sharpening and noise reduction.
  detailProcessing,
  projectPersistence,
  export,
  socialSharing,

  /// Manual cutout, backgrounds, product position, shadow, and templates.
  /// Never automatic segmentation.
  productComposition,
  layeredDesign,

  /// Campaign Studio: many editable designs from a brief, a product
  /// catalog, layout packs, and formats. Layout filling, not generative AI.
  batchDesign,

  /// Trim, split and arrange clips on a timeline, with crop, turns and volume.
  timelineEditing,
}

class StudioDefinition {
  const StudioDefinition({
    required this.id,
    required this.category,
    required this.artwork,
    required this.plannedInputs,
    required this.plannedOutputs,
    required this.requiredEngines,
    required this.presetCategories,
    this.requiredLocalModels = const [],
    this.minimumDeviceCapabilities,
    this.supportsOffline = true,
  });

  final StudioId id;
  final StudioCategory category;
  final DiscoveryArtwork artwork;
  final List<StudioMedia> plannedInputs;
  final List<StudioFormat> plannedOutputs;
  final List<StudioEngine> requiredEngines;
  final List<String> presetCategories;
  final List<String> requiredLocalModels;

  /// Null until the studio has a verified baseline on target devices.
  final String? minimumDeviceCapabilities;

  /// Offline is a design requirement for studios in development.
  final bool supportsOffline;

  /// Capabilities that are implemented and verified for this studio.
  Set<StudioCapability> get capabilities =>
      implementedCapabilities[id] ?? const {};

  bool supports(StudioCapability capability) =>
      capabilities.contains(capability);

  StudioAvailability get availability => enabledStudios.contains(id)
      ? StudioAvailability.available
      : capabilities.isEmpty
      ? StudioAvailability.inDevelopment
      : StudioAvailability.earlyAccess;
}

/// Enable a studio when its workflow can be reached and verified end to end.
const enabledStudios = <StudioId>{};

/// Individually verified capabilities of studios that are not fully enabled.
const implementedCapabilities = <StudioId, Set<StudioCapability>>{
  StudioId.photo: {
    StudioCapability.mediaImport,
    StudioCapability.mediaPreview,
    StudioCapability.geometryEditing,
    StudioCapability.presetProcessing,
    StudioCapability.projectPersistence,
    StudioCapability.export,
    StudioCapability.socialSharing,
  },
  StudioId.social: {
    StudioCapability.mediaImport,
    StudioCapability.mediaPreview,
    StudioCapability.layeredDesign,
    StudioCapability.projectPersistence,
    StudioCapability.export,
  },
  StudioId.product: {
    StudioCapability.mediaImport,
    StudioCapability.mediaPreview,
    StudioCapability.productComposition,
    StudioCapability.projectPersistence,
    StudioCapability.export,
    StudioCapability.socialSharing,
  },
  StudioId.video: {
    StudioCapability.mediaImport,
    StudioCapability.mediaPreview,
    StudioCapability.timelineEditing,
    StudioCapability.projectPersistence,
    StudioCapability.export,
    StudioCapability.socialSharing,
  },
  StudioId.campaign: {
    StudioCapability.batchDesign,
    StudioCapability.projectPersistence,
    StudioCapability.export,
  },
};

const _imageInput = [StudioMedia.image];
const _imageOutput = [StudioFormat.jpeg, StudioFormat.png, StudioFormat.webp];
const _imageEngines = [
  StudioEngine.presets,
  StudioEngine.image,
  StudioEngine.export,
];
const _designEngines = [
  StudioEngine.presets,
  StudioEngine.design,
  StudioEngine.export,
];

const studioRegistry = [
  StudioDefinition(
    id: StudioId.photo,
    category: StudioCategory.photography,
    artwork: DiscoveryArtwork.ice,
    plannedInputs: _imageInput,
    plannedOutputs: _imageOutput,
    requiredEngines: _imageEngines,
    presetCategories: ['Color', 'Light'],
  ),
  StudioDefinition(
    id: StudioId.product,
    category: StudioCategory.business,
    artwork: DiscoveryArtwork.perfume,
    plannedInputs: _imageInput,
    plannedOutputs: _imageOutput,
    requiredEngines: [..._imageEngines, StudioEngine.design],
    presetCategories: ['Catalog', 'Backgrounds'],
  ),
  StudioDefinition(
    id: StudioId.social,
    category: StudioCategory.design,
    artwork: DiscoveryArtwork.cafe,
    plannedInputs: [StudioMedia.image, StudioMedia.text],
    plannedOutputs: _imageOutput,
    requiredEngines: _designEngines,
    presetCategories: ['Posts', 'Stories'],
  ),
  StudioDefinition(
    id: StudioId.campaign,
    category: StudioCategory.business,
    artwork: DiscoveryArtwork.train,
    plannedInputs: [StudioMedia.image, StudioMedia.text],
    plannedOutputs: [..._imageOutput, StudioFormat.zip],
    requiredEngines: _designEngines,
    presetCategories: ['Launches', 'Promotions'],
  ),
  StudioDefinition(
    id: StudioId.video,
    category: StudioCategory.media,
    artwork: DiscoveryArtwork.night,
    plannedInputs: [StudioMedia.video],
    plannedOutputs: [StudioFormat.mp4],
    requiredEngines: [
      StudioEngine.presets,
      StudioEngine.video,
      StudioEngine.export,
    ],
    presetCategories: ['Color', 'Formats'],
  ),
  StudioDefinition(
    id: StudioId.audio,
    category: StudioCategory.media,
    artwork: DiscoveryArtwork.studioTable,
    plannedInputs: [StudioMedia.audio],
    plannedOutputs: [StudioFormat.wav],
    requiredEngines: [
      StudioEngine.presets,
      StudioEngine.audio,
      StudioEngine.export,
    ],
    presetCategories: ['Voice', 'Leveling'],
  ),
  StudioDefinition(
    id: StudioId.portrait,
    category: StudioCategory.photography,
    artwork: DiscoveryArtwork.flowers,
    plannedInputs: _imageInput,
    plannedOutputs: _imageOutput,
    requiredEngines: _imageEngines,
    presetCategories: ['Profiles', 'Portrait Color'],
  ),
  StudioDefinition(
    id: StudioId.interior,
    category: StudioCategory.design,
    artwork: DiscoveryArtwork.sunset,
    plannedInputs: _imageInput,
    plannedOutputs: _imageOutput,
    requiredEngines: _imageEngines,
    presetCategories: ['Daylight', 'Interiors'],
  ),
  StudioDefinition(
    id: StudioId.food,
    category: StudioCategory.photography,
    artwork: DiscoveryArtwork.food,
    plannedInputs: [StudioMedia.image, StudioMedia.text],
    plannedOutputs: [..._imageOutput, StudioFormat.pdf],
    requiredEngines: [..._imageEngines, StudioEngine.design],
    presetCategories: ['Food Color', 'Menus'],
  ),
  StudioDefinition(
    id: StudioId.automotive,
    category: StudioCategory.photography,
    artwork: DiscoveryArtwork.car,
    plannedInputs: [StudioMedia.image, StudioMedia.text],
    plannedOutputs: _imageOutput,
    requiredEngines: [..._imageEngines, StudioEngine.design],
    presetCategories: ['Vehicles', 'Showrooms'],
  ),
  StudioDefinition(
    id: StudioId.fashion,
    category: StudioCategory.design,
    artwork: DiscoveryArtwork.film,
    plannedInputs: [StudioMedia.image, StudioMedia.text],
    plannedOutputs: [..._imageOutput, StudioFormat.pdf],
    requiredEngines: _designEngines,
    presetCategories: ['Lookbooks', 'Catalogs'],
  ),
  StudioDefinition(
    id: StudioId.branding,
    category: StudioCategory.business,
    artwork: DiscoveryArtwork.mono,
    plannedInputs: [StudioMedia.image, StudioMedia.vector, StudioMedia.text],
    plannedOutputs: [..._imageOutput, StudioFormat.pdf, StudioFormat.svg],
    requiredEngines: _designEngines,
    presetCategories: ['Stationery', 'Mockups'],
  ),
  StudioDefinition(
    id: StudioId.realEstate,
    category: StudioCategory.business,
    artwork: DiscoveryArtwork.meadow,
    plannedInputs: [StudioMedia.image, StudioMedia.text],
    plannedOutputs: [..._imageOutput, StudioFormat.pdf],
    requiredEngines: [..._imageEngines, StudioEngine.design],
    presetCategories: ['Listings', 'Brochures'],
  ),
];

StudioDefinition studioById(StudioId id) =>
    studioRegistry.firstWhere((studio) => studio.id == id);
