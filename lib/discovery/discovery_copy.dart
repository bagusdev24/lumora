import '../l10n/generated/app_localizations.dart';
import '../presets/preset_catalog.dart';
import 'artwork.dart';

String artworkLabel(DiscoveryArtwork artwork, AppLocalizations copy) =>
    switch (artwork) {
      DiscoveryArtwork.glacier => copy.artGlacier,
      DiscoveryArtwork.film => copy.artFilm,
      DiscoveryArtwork.sunset => copy.artSunset,
      DiscoveryArtwork.cafe => copy.artCafe,
      DiscoveryArtwork.night => copy.artNight,
      DiscoveryArtwork.meadow => copy.artMeadow,
      DiscoveryArtwork.perfume => copy.artPerfume,
      DiscoveryArtwork.train => copy.artTrain,
      DiscoveryArtwork.flowers => copy.artFlowers,
      DiscoveryArtwork.mono => copy.artMono,
      DiscoveryArtwork.food => copy.artFood,
      DiscoveryArtwork.car => copy.artCar,
      DiscoveryArtwork.ice => copy.artIce,
      DiscoveryArtwork.studioTable => copy.artStudioTable,
    };

String categoryName(PresetCategory category, AppLocalizations copy) =>
    switch (category) {
      PresetCategory.cinematic => copy.categoryCinematic,
      PresetCategory.glacierBlue => copy.categoryGlacierBlue,
      PresetCategory.korean => copy.categoryKorean,
      PresetCategory.analog => copy.categoryAnalog,
      PresetCategory.vintage => copy.categoryVintage,
      PresetCategory.luxury => copy.categoryLuxury,
      PresetCategory.moody => copy.categoryMoody,
      PresetCategory.natural => copy.categoryNatural,
      PresetCategory.travel => copy.categoryTravel,
      PresetCategory.wedding => copy.categoryWedding,
      PresetCategory.food => copy.categoryFood,
      PresetCategory.automotive => copy.categoryAutomotive,
      PresetCategory.monochrome => copy.categoryMonochrome,
    };

(String, String) collectionCopy(CollectionId id, AppLocalizations copy) =>
    switch (id) {
      CollectionId.glacier => (
        copy.collectionGlacierName,
        copy.collectionGlacierDescription,
      ),
      CollectionId.goldenHour => (
        copy.collectionGoldenHourName,
        copy.collectionGoldenHourDescription,
      ),
      CollectionId.analogStories => (
        copy.collectionAnalogStoriesName,
        copy.collectionAnalogStoriesDescription,
      ),
      CollectionId.softSeoul => (
        copy.collectionSoftSeoulName,
        copy.collectionSoftSeoulDescription,
      ),
      CollectionId.afterDark => (
        copy.collectionAfterDarkName,
        copy.collectionAfterDarkDescription,
      ),
      CollectionId.naturalEssentials => (
        copy.collectionNaturalEssentialsName,
        copy.collectionNaturalEssentialsDescription,
      ),
      CollectionId.luxuryEditorial => (
        copy.collectionLuxuryEditorialName,
        copy.collectionLuxuryEditorialDescription,
      ),
      CollectionId.urbanCinema => (
        copy.collectionUrbanCinemaName,
        copy.collectionUrbanCinemaDescription,
      ),
      CollectionId.weddingMemories => (
        copy.collectionWeddingMemoriesName,
        copy.collectionWeddingMemoriesDescription,
      ),
      CollectionId.monoNoir => (
        copy.collectionMonoNoirName,
        copy.collectionMonoNoirDescription,
      ),
      CollectionId.foodEditorial => (
        copy.collectionFoodEditorialName,
        copy.collectionFoodEditorialDescription,
      ),
      CollectionId.automotiveSignature => (
        copy.collectionAutomotiveSignatureName,
        copy.collectionAutomotiveSignatureDescription,
      ),
    };

(String, String) presetCopy(PresetId id, AppLocalizations copy) => switch (id) {
  PresetId.glacialLight => (
    copy.presetGlacialLightName,
    copy.presetGlacialLightDescription,
  ),
  PresetId.alpineAir => (
    copy.presetAlpineAirName,
    copy.presetAlpineAirDescription,
  ),
  PresetId.amberTerrace => (
    copy.presetAmberTerraceName,
    copy.presetAmberTerraceDescription,
  ),
  PresetId.lastSun => (copy.presetLastSunName, copy.presetLastSunDescription),
  PresetId.contactPrint => (
    copy.presetContactPrintName,
    copy.presetContactPrintDescription,
  ),
  PresetId.paperFade => (
    copy.presetPaperFadeName,
    copy.presetPaperFadeDescription,
  ),
  PresetId.linenLight => (
    copy.presetLinenLightName,
    copy.presetLinenLightDescription,
  ),
  PresetId.peachMilk => (
    copy.presetPeachMilkName,
    copy.presetPeachMilkDescription,
  ),
  PresetId.neonRain => (
    copy.presetNeonRainName,
    copy.presetNeonRainDescription,
  ),
  PresetId.nightDialogue => (
    copy.presetNightDialogueName,
    copy.presetNightDialogueDescription,
  ),
  PresetId.softMeadow => (
    copy.presetSoftMeadowName,
    copy.presetSoftMeadowDescription,
  ),
  PresetId.daylightBalance => (
    copy.presetDaylightBalanceName,
    copy.presetDaylightBalanceDescription,
  ),
  PresetId.amberGlass => (
    copy.presetAmberGlassName,
    copy.presetAmberGlassDescription,
  ),
  PresetId.stoneAndLight => (
    copy.presetStoneAndLightName,
    copy.presetStoneAndLightDescription,
  ),
  PresetId.cityFrame => (
    copy.presetCityFrameName,
    copy.presetCityFrameDescription,
  ),
  PresetId.bluePlatform => (
    copy.presetBluePlatformName,
    copy.presetBluePlatformDescription,
  ),
  PresetId.ivoryVows => (
    copy.presetIvoryVowsName,
    copy.presetIvoryVowsDescription,
  ),
  PresetId.silkBouquet => (
    copy.presetSilkBouquetName,
    copy.presetSilkBouquetDescription,
  ),
  PresetId.concreteStudy => (
    copy.presetConcreteStudyName,
    copy.presetConcreteStudyDescription,
  ),
  PresetId.silverGrain => (
    copy.presetSilverGrainName,
    copy.presetSilverGrainDescription,
  ),
  PresetId.marketTable => (
    copy.presetMarketTableName,
    copy.presetMarketTableDescription,
  ),
  PresetId.herbAndSalt => (
    copy.presetHerbAndSaltName,
    copy.presetHerbAndSaltDescription,
  ),
  PresetId.graphiteDrive => (
    copy.presetGraphiteDriveName,
    copy.presetGraphiteDriveDescription,
  ),
  PresetId.showroomSteel => (
    copy.presetShowroomSteelName,
    copy.presetShowroomSteelDescription,
  ),
};

String availabilityLabel(PresetAvailability value, AppLocalizations copy) =>
    switch (value) {
      PresetAvailability.inDevelopment => copy.inDevelopment,
      PresetAvailability.partial => copy.availablePartial,
      PresetAvailability.photoStudio => copy.availablePhotoStudio,
    };
