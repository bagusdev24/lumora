// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Lumora Studio';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageIntro =>
      'Use Lumora in the language you prefer. You can change it anytime in Settings.';

  @override
  String get english => 'English';

  @override
  String get indonesian => 'Bahasa Indonesia';

  @override
  String get nextAction => 'Continue';

  @override
  String get skipAction => 'Skip';

  @override
  String get closeAction => 'Close';

  @override
  String get backAction => 'Back';

  @override
  String get startCreating => 'Start creating';

  @override
  String get welcomeTitle => 'Your creativity. Your rules.';

  @override
  String get welcomeIntro =>
      'Discover an offline creative workspace for photography, design, video, and sound. Editing tools and presets are in development.';

  @override
  String get welcomePrivacy => 'Get started as a guest, without an account.';

  @override
  String get languageSetting => 'Language';

  @override
  String get onboardingPresetTitle => 'Find your starting point';

  @override
  String get onboardingPresetBody =>
      'Curated presets are planned to give you a starting point for color, tone, and style. You’ll be able to preview a look and adjust it to suit your work.';

  @override
  String get onboardingWorkflowTitle => 'From import to export';

  @override
  String get onboardingWorkflowBody =>
      'Here’s how editing will work once the creative tools are available.';

  @override
  String get workflowImport => 'Import media';

  @override
  String get workflowPreset => 'Choose a preset';

  @override
  String get workflowAdjust => 'Preview and adjust';

  @override
  String get workflowExport => 'Export and share';

  @override
  String get onboardingPrivacyTitle => 'Create on your terms';

  @override
  String get onboardingPrivacyBody =>
      'Browse as a guest, even offline. The planned editing tools are designed to process media on your device without requiring cloud processing.';

  @override
  String get permissionTitle => 'Media access';

  @override
  String get permissionBody =>
      'Lumora asks for nothing up front. When you import, Android\'s picker shares only the photo you choose.';

  @override
  String onboardingStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get loadingPreferences => 'Opening your workspace…';

  @override
  String get startupErrorTitle => 'Your preferences couldn’t be loaded';

  @override
  String get startupErrorBody =>
      'Try again or open the guest workspace with default settings for this session. Your saved preferences will stay on this device.';

  @override
  String get retryAction => 'Try again';

  @override
  String get recoveryAction => 'Continue for this session';

  @override
  String get saveError => 'Couldn’t save your changes. Try the action again.';

  @override
  String get recoverySession => 'Changes in this session won’t be saved.';

  @override
  String get workspaceNav => 'Workspace';

  @override
  String get studiosNav => 'Studios';

  @override
  String get settingsNav => 'Settings';

  @override
  String get workspaceTitle => 'Your creative workspace';

  @override
  String get workspaceIntro =>
      'Discover specialized studios for photography, design, video, and sound.';

  @override
  String get exploreStudios => 'Explore studios';

  @override
  String get guestWorkspace => 'Guest workspace';

  @override
  String get guestWorkspaceInfo =>
      'Browse the studio directory offline, without an account.';

  @override
  String get guestProfile => 'Guest profile';

  @override
  String get guestProfileInfo =>
      'You’re using Lumora on this device as a guest.';

  @override
  String get appearance => 'Appearance';

  @override
  String get matchDevice => 'Match device';

  @override
  String get lightMode => 'Light';

  @override
  String get darkMode => 'Dark';

  @override
  String get privacySection => 'Privacy and permissions';

  @override
  String get profilePrivacy =>
      'Your guest preferences are stored on this device. This workspace can be used offline.';

  @override
  String get replayOnboarding => 'Replay onboarding';

  @override
  String get openSourceLicenses => 'Open source licenses';

  @override
  String get applicationInfo => 'About Lumora Studio';

  @override
  String get applicationDescription =>
      'An offline creative workspace with a directory of planned studios.';

  @override
  String get creativeStudios => 'Creative studios';

  @override
  String get creativeStudiosIntro =>
      'Browse the tools planned for Lumora Studio.';

  @override
  String get searchStudios => 'Search studios';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get resetSearch => 'Reset search';

  @override
  String get noStudios => 'No studios found';

  @override
  String get searchHint => 'Try a studio name or a topic such as photography.';

  @override
  String get available => 'Available';

  @override
  String get inDevelopment => 'In development';

  @override
  String get exportAction => 'Export';

  @override
  String get comparisonLabel => 'Before and after preview';

  @override
  String get revealOriginal => 'Reveal original';

  @override
  String sliderValue(Object label, Object value) {
    return '$label, $value';
  }

  @override
  String get photoName => 'Photo Studio';

  @override
  String get photoDescription =>
      'Color, light, and detail for everyday photography.';

  @override
  String get productName => 'Product Studio';

  @override
  String get productDescription =>
      'Clean product imagery for catalogs and storefronts.';

  @override
  String get socialName => 'Social Media Studio';

  @override
  String get socialDescription => 'Layouts for posts, stories, and covers.';

  @override
  String get campaignName => 'Campaign Studio';

  @override
  String get campaignDescription =>
      'Coordinated creative assets in multiple sizes.';

  @override
  String get videoName => 'Video Studio';

  @override
  String get videoDescription => 'Trim, arrange, and export video clips.';

  @override
  String get audioName => 'Audio Studio';

  @override
  String get audioDescription => 'Clean up and shape recorded sound.';

  @override
  String get portraitName => 'Portrait Studio';

  @override
  String get portraitDescription =>
      'Refine portraits and create profile photography.';

  @override
  String get interiorName => 'Interior Studio';

  @override
  String get interiorDescription =>
      'Balance light and color in photographs of spaces.';

  @override
  String get foodName => 'Food Studio';

  @override
  String get foodDescription => 'Food photography and menu layouts.';

  @override
  String get automotiveName => 'Automotive Studio';

  @override
  String get automotiveDescription =>
      'Vehicle photography, listings, and showroom layouts.';

  @override
  String get fashionName => 'Fashion Studio';

  @override
  String get fashionDescription => 'Build lookbooks and present collections.';

  @override
  String get brandingName => 'Branding Studio';

  @override
  String get brandingDescription =>
      'Apply a visual identity to stationery and mockups.';

  @override
  String get realEstateName => 'Real Estate Studio';

  @override
  String get realEstateDescription =>
      'Prepare property photography and listing brochures.';

  @override
  String get homeNav => 'Home';

  @override
  String get projectsNav => 'Projects';

  @override
  String get profileNav => 'Profile';

  @override
  String get globalSearch => 'Global search';

  @override
  String get searchDiscovery => 'Search studios, presets, and collections';

  @override
  String get searchDiscoveryIntro =>
      'Find a studio, a preset, or an entire collection.';

  @override
  String get noDiscovery => 'No matches found';

  @override
  String get noDiscoveryBody =>
      'Try a studio name, preset category, or collection title.';

  @override
  String get homeHeadline => 'Find your next look.';

  @override
  String get homeIntro => 'Explore creative studios and curated preset ideas.';

  @override
  String get exploreCollection => 'Explore collection';

  @override
  String get quickCreate => 'Quick Create';

  @override
  String get photoShortcut => 'Photo';

  @override
  String get productShortcut => 'Product';

  @override
  String get socialShortcut => 'Social';

  @override
  String get videoShortcut => 'Video';

  @override
  String get discoverStudios => 'Discover Studios';

  @override
  String get presetExplorer => 'Preset Explorer';

  @override
  String get presetsLabel => 'Presets';

  @override
  String get presetCollections => 'Preset Collections';

  @override
  String get curatedCollections => 'Curated Collections';

  @override
  String get browseCollections => 'Browse collections';

  @override
  String get browsePresets => 'Browse presets';

  @override
  String get recentProjects => 'Recent Projects';

  @override
  String get noProjects => 'No projects yet';

  @override
  String get noProjectsBody =>
      'Import a photo to start. Your edits are saved here automatically, on this device only.';

  @override
  String get allCategories => 'All';

  @override
  String get studioCategoryPhoto => 'Photography';

  @override
  String get studioCategoryBusiness => 'Business';

  @override
  String get studioCategoryDesign => 'Design';

  @override
  String get studioCategoryMedia => 'Media';

  @override
  String get studioCategories => 'Studio categories';

  @override
  String get presetCategoriesLabel => 'Preset categories';

  @override
  String get studioGuide => 'Planned capabilities';

  @override
  String get studioMedia => 'Planned media and output';

  @override
  String get studioInput => 'Input';

  @override
  String get studioOutput => 'Output';

  @override
  String get studioDisabled =>
      'Editing tools for this studio are in development. You can browse its related preset collections.';

  @override
  String get mediaImage => 'Images';

  @override
  String get mediaVideo => 'Video';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaText => 'Text';

  @override
  String get mediaVector => 'Vectors';

  @override
  String get relatedCollections => 'Related collections';

  @override
  String get relatedPresets => 'Related presets';

  @override
  String get illustrativePreview => 'Illustrative preview';

  @override
  String get presetDisabled =>
      'The processing engine is in development. This photograph illustrates the intended mood.';

  @override
  String get studioIllustration => 'Illustrative studio imagery';

  @override
  String get applyPreset => 'Apply preset';

  @override
  String get compatibleStudio => 'Compatible studio';

  @override
  String get searchPresets => 'Search presets';

  @override
  String get emptyPresets => 'No presets found';

  @override
  String get emptyPresetsBody => 'Try a different search or category.';

  @override
  String get presetCatalogIntro =>
      'Browse illustrative looks for tools currently in development.';

  @override
  String get favorites => 'Favorites';

  @override
  String get addFavorite => 'Save to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String get emptyFavorites => 'No favorites yet';

  @override
  String get emptyFavoritesBody => 'Save a preset to return to it here.';

  @override
  String get favoriteSaveError => 'Couldn’t update favorites. Try again.';

  @override
  String get artGlacier => 'Snowy mountains above a glacial river';

  @override
  String get artFilm => 'City street in warm film tones';

  @override
  String get artSunset => 'Mediterranean terrace in golden light';

  @override
  String get artCafe => 'Café table in cream and peach tones';

  @override
  String get artNight => 'Wet city street at night';

  @override
  String get artMeadow => 'Misty meadow and still pool';

  @override
  String get artPerfume => 'Amber perfume bottle on limestone';

  @override
  String get artTrain => 'Train rounding a curve between buildings';

  @override
  String get artFlowers => 'Ivory flowers and a wedding ring';

  @override
  String get artMono => 'Concrete architecture in black and white';

  @override
  String get artFood => 'Colorful ingredients on a table';

  @override
  String get artCar => 'Graphite car in a concrete garage';

  @override
  String get artIce => 'Skier above a blue lake and snowy peaks';

  @override
  String get artStudioTable => 'Camera and photographs on a studio table';

  @override
  String get categoryCinematic => 'Cinematic';

  @override
  String get categoryGlacierBlue => 'Glacier Blue';

  @override
  String get categoryKorean => 'Korean Aesthetic';

  @override
  String get categoryAnalog => 'Analog Film';

  @override
  String get categoryVintage => 'Vintage';

  @override
  String get categoryLuxury => 'Luxury';

  @override
  String get categoryMoody => 'Dark and Moody';

  @override
  String get categoryNatural => 'Natural';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categoryWedding => 'Wedding';

  @override
  String get categoryFood => 'Food';

  @override
  String get categoryAutomotive => 'Automotive';

  @override
  String get categoryMonochrome => 'Monochrome';

  @override
  String get collectionGlacierName => 'Glacier Collection';

  @override
  String get collectionGlacierDescription =>
      'Cool lake blues, crisp daylight, and clear winter skies.';

  @override
  String get presetGlacialLightName => 'Glacial Light';

  @override
  String get presetGlacialLightDescription =>
      'A crisp winter direction with cool water and clean highlights.';

  @override
  String get presetAlpineAirName => 'Alpine Air';

  @override
  String get presetAlpineAirDescription =>
      'A bright, open look for landscapes and places.';

  @override
  String get collectionGoldenHourName => 'Golden Hour';

  @override
  String get collectionGoldenHourDescription =>
      'Amber light for outdoor stories and late afternoons.';

  @override
  String get presetAmberTerraceName => 'Amber Terrace';

  @override
  String get presetAmberTerraceDescription =>
      'Late sun, warm skin tones, and soft shade.';

  @override
  String get presetLastSunName => 'Last Sun';

  @override
  String get presetLastSunDescription =>
      'Soft amber light and muted, earthy color.';

  @override
  String get collectionAnalogStoriesName => 'Analog Stories';

  @override
  String get collectionAnalogStoriesDescription =>
      'Tactile grain and the warmth of everyday film.';

  @override
  String get presetContactPrintName => 'Contact Print';

  @override
  String get presetContactPrintDescription =>
      'Fine grain and warm midtones inspired by film prints.';

  @override
  String get presetPaperFadeName => 'Paper Fade';

  @override
  String get presetPaperFadeDescription =>
      'Faded blacks and a nostalgic print finish.';

  @override
  String get collectionSoftSeoulName => 'Soft Seoul';

  @override
  String get collectionSoftSeoulDescription =>
      'Creamy light and pastel restraint for quiet moments.';

  @override
  String get presetLinenLightName => 'Linen Light';

  @override
  String get presetLinenLightDescription =>
      'Soft cream tones for calm lifestyle imagery.';

  @override
  String get presetPeachMilkName => 'Peach Milk';

  @override
  String get presetPeachMilkDescription =>
      'Gentle peach highlights and low contrast.';

  @override
  String get collectionAfterDarkName => 'After Dark';

  @override
  String get collectionAfterDarkDescription =>
      'Night scenes with reflections and deep shadows.';

  @override
  String get presetNeonRainName => 'Neon Rain';

  @override
  String get presetNeonRainDescription =>
      'Wet reflections and subdued night color.';

  @override
  String get presetNightDialogueName => 'Night Dialogue';

  @override
  String get presetNightDialogueDescription =>
      'A planned tone for intimate, close-miked voice recordings.';

  @override
  String get collectionNaturalEssentialsName => 'Natural Essentials';

  @override
  String get collectionNaturalEssentialsDescription =>
      'True-to-life color and soft daylight.';

  @override
  String get presetSoftMeadowName => 'Soft Meadow';

  @override
  String get presetSoftMeadowDescription =>
      'Gentle greens and natural daylight.';

  @override
  String get presetDaylightBalanceName => 'Daylight Balance';

  @override
  String get presetDaylightBalanceDescription =>
      'Balanced highlights and neutral whites.';

  @override
  String get collectionLuxuryEditorialName => 'Luxury Editorial';

  @override
  String get collectionLuxuryEditorialDescription =>
      'Quiet tones and deliberate shadows for products and brands.';

  @override
  String get presetAmberGlassName => 'Amber Glass';

  @override
  String get presetAmberGlassDescription =>
      'Warm highlights and rich brown shadow.';

  @override
  String get presetStoneAndLightName => 'Stone & Light';

  @override
  String get presetStoneAndLightDescription =>
      'Warm neutrals and crisp directional shadows.';

  @override
  String get collectionUrbanCinemaName => 'Urban Cinema';

  @override
  String get collectionUrbanCinemaDescription =>
      'Directed light and grounded color for city stories.';

  @override
  String get presetCityFrameName => 'City Frame';

  @override
  String get presetCityFrameDescription =>
      'Amber daylight against cooler urban shadows.';

  @override
  String get presetBluePlatformName => 'Blue Platform';

  @override
  String get presetBluePlatformDescription =>
      'A subdued cool palette for city campaigns.';

  @override
  String get collectionWeddingMemoriesName => 'Wedding Memories';

  @override
  String get collectionWeddingMemoriesDescription =>
      'Ivory highlights and soft color for celebrations.';

  @override
  String get presetIvoryVowsName => 'Ivory Vows';

  @override
  String get presetIvoryVowsDescription =>
      'Airy detail and subtle warmth for celebrations.';

  @override
  String get presetSilkBouquetName => 'Silk Bouquet';

  @override
  String get presetSilkBouquetDescription =>
      'Soft whites and fine textile detail.';

  @override
  String get collectionMonoNoirName => 'Mono Noir';

  @override
  String get collectionMonoNoirDescription =>
      'Graphic black and white, from concrete to portraiture.';

  @override
  String get presetConcreteStudyName => 'Concrete Study';

  @override
  String get presetConcreteStudyDescription =>
      'Sharp geometric contrast and deep blacks.';

  @override
  String get presetSilverGrainName => 'Silver Grain';

  @override
  String get presetSilverGrainDescription =>
      'Fine monochrome texture and softer highlights.';

  @override
  String get collectionFoodEditorialName => 'Food Editorial';

  @override
  String get collectionFoodEditorialDescription =>
      'Honest textures and vivid ingredients in natural light.';

  @override
  String get presetMarketTableName => 'Market Table';

  @override
  String get presetMarketTableDescription =>
      'True ingredient color with bright, clean whites.';

  @override
  String get presetHerbAndSaltName => 'Herb & Salt';

  @override
  String get presetHerbAndSaltDescription =>
      'Fresh greens and clear texture under soft light.';

  @override
  String get collectionAutomotiveSignatureName => 'Automotive Signature';

  @override
  String get collectionAutomotiveSignatureDescription =>
      'Sculpted reflections and restrained color for vehicle imagery.';

  @override
  String get presetGraphiteDriveName => 'Graphite Drive';

  @override
  String get presetGraphiteDriveDescription =>
      'Slate reflections and low-key graphite tones.';

  @override
  String get presetShowroomSteelName => 'Showroom Steel';

  @override
  String get presetShowroomSteelDescription =>
      'Clean edges and restrained metallic highlights.';

  @override
  String get photoCapabilities =>
      'Adjust light and color, refine detail, and preview photo presets before applying them.';

  @override
  String get productCapabilities =>
      'Prepare clean backgrounds and consistent framing for catalogs and storefronts.';

  @override
  String get socialCapabilities =>
      'Arrange photos and text for posts, stories, and covers in the formats each platform uses.';

  @override
  String get campaignCapabilities =>
      'Create coordinated assets and reuse layouts across campaign sizes.';

  @override
  String get videoCapabilities =>
      'Trim, split and arrange clips, crop and turn them, set their volume, choose a format, and export an MP4.';

  @override
  String get audioCapabilities =>
      'Clean up recorded sound, shape tone, and balance levels.';

  @override
  String get portraitCapabilities =>
      'Adjust skin tones, soften distracting shadows, and frame photos for profiles.';

  @override
  String get interiorCapabilities =>
      'Balance mixed lighting and preserve material colors in room photography.';

  @override
  String get foodCapabilities =>
      'Preserve ingredient color and detail, then prepare imagery for menu layouts.';

  @override
  String get automotiveCapabilities =>
      'Control reflections and color, then prepare vehicle images for listings.';

  @override
  String get fashionCapabilities =>
      'Assemble lookbooks and keep colors consistent across a collection.';

  @override
  String get brandingCapabilities =>
      'Apply a consistent visual identity to stationery and brand mockups.';

  @override
  String get realEstateCapabilities =>
      'Balance lighting in property photos and arrange them for listing brochures.';

  @override
  String get earlyAccess => 'Early access';

  @override
  String get photoEarlyAccess => 'Early access: import and preview';

  @override
  String get photoEarlyAccessBody =>
      'Import a photo, then crop, rotate, and flip it without changing the original. Presets, adjustments, saving, and export are in development.';

  @override
  String get importPhotoAction => 'Import a photo';

  @override
  String get importTitle => 'Bring in a photo';

  @override
  String importIntro(String size) {
    return 'JPEG, PNG, or WebP up to $size. Lumora edits a private copy, so your original stays untouched.';
  }

  @override
  String get importGallery => 'Photo gallery';

  @override
  String get importGalleryBody =>
      'Android\'s photo picker shares only the photo you choose.';

  @override
  String get importFiles => 'Files';

  @override
  String get importFilesBody =>
      'Browse device storage and other document providers.';

  @override
  String get importPrivacyTitle => 'Stays on this device';

  @override
  String get importPrivacyBody =>
      'No storage permission is needed. Photos are never uploaded, and the private copy is deleted when you close the editor.';

  @override
  String get importInProgress => 'Copying your photo…';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get importCancelled => 'Import cancelled. Nothing was changed.';

  @override
  String get chooseAnotherPhoto => 'Choose another photo';

  @override
  String get errorUnsupportedTitle => 'This format isn\'t supported yet';

  @override
  String get errorUnsupportedBody =>
      'Choose a JPEG, PNG, or WebP photo. HEIC, GIF, and other formats aren\'t supported yet.';

  @override
  String get errorInvalidTitle => 'This file isn\'t a readable image';

  @override
  String get errorInvalidBody =>
      'Lumora couldn\'t read image data from it. Choose a different photo.';

  @override
  String get errorCorruptedTitle => 'This photo looks damaged';

  @override
  String get errorCorruptedBody =>
      'The file seems incomplete or corrupted. Try another copy of the photo.';

  @override
  String get errorPermissionTitle => 'Access was denied';

  @override
  String get errorPermissionBody =>
      'The app that holds this photo didn\'t let Lumora read it. Choose the photo again, or pick it from another location.';

  @override
  String get errorInaccessibleTitle => 'This photo isn\'t available';

  @override
  String get errorInaccessibleBody =>
      'It may have been moved, deleted, or stored on a drive that\'s offline. Choose it again.';

  @override
  String get errorStorageTitle => 'Not enough storage';

  @override
  String get errorStorageBody =>
      'Free up some space on this device, then try again.';

  @override
  String get errorFileTooLargeTitle => 'This file is too large';

  @override
  String errorFileTooLargeBody(String size) {
    return 'Choose a photo smaller than $size.';
  }

  @override
  String get errorDimensionsTitle => 'This photo has too many pixels';

  @override
  String errorDimensionsBody(int megapixels, int pngMegapixels, String edge) {
    return 'Lumora supports up to $megapixels megapixels ($pngMegapixels for PNG) and $edge pixels per side.';
  }

  @override
  String get errorPreviewTitle => 'The preview couldn\'t be created';

  @override
  String get errorPreviewBody =>
      'The photo was read but couldn\'t be decoded for display. Try another photo.';

  @override
  String get errorInterruptedTitle => 'Import was interrupted';

  @override
  String get errorInterruptedBody =>
      'Reading the photo stopped before it finished. Try again.';

  @override
  String get errorPickerTitle => 'No photo picker is available';

  @override
  String get errorPickerBody =>
      'This device has no app that can open photos. Try Files instead.';

  @override
  String get errorProcessingTitle => 'The photo couldn\'t be imported';

  @override
  String get errorProcessingBody =>
      'Your original photo wasn\'t changed. Try again.';

  @override
  String get previewTitle => 'Photo details';

  @override
  String get untitledPhoto => 'Untitled photo';

  @override
  String get previewImageLabel => 'Imported photo';

  @override
  String get metaDimensions => 'Dimensions';

  @override
  String get metaFormat => 'Format';

  @override
  String get metaSize => 'File size';

  @override
  String get metaOrientation => 'Orientation';

  @override
  String dimensionsValue(String width, String height) {
    return '$width × $height px';
  }

  @override
  String get orientationCorrected => 'Corrected from camera metadata';

  @override
  String get openWorkspace => 'Open in workspace';

  @override
  String get replacePhoto => 'Replace photo';

  @override
  String get privateCopyNote =>
      'Editing uses a private copy. The original file stays unchanged.';

  @override
  String get undoAction => 'Undo';

  @override
  String undoNamed(String operation) {
    return 'Undo $operation';
  }

  @override
  String get redoAction => 'Redo';

  @override
  String redoNamed(String operation) {
    return 'Redo $operation';
  }

  @override
  String get nothingToUndo => 'Nothing to undo';

  @override
  String get nothingToRedo => 'Nothing to redo';

  @override
  String get fullScreenPreview => 'Full-screen preview';

  @override
  String get exitFullScreen => 'Exit full-screen preview';

  @override
  String get exportUnavailable =>
      'Export needs project storage, which isn\'t available right now';

  @override
  String get editorTools => 'Editing tools';

  @override
  String get toolPresets => 'Presets';

  @override
  String get toolLight => 'Light';

  @override
  String get toolColor => 'Color';

  @override
  String get toolEffects => 'Effects';

  @override
  String get toolDetail => 'Detail';

  @override
  String get toolCrop => 'Crop';

  @override
  String get toolUnavailable =>
      'Sharpening and noise reduction arrive in a later update';

  @override
  String get rotateAction => 'Rotate 90°';

  @override
  String get flipHorizontalAction => 'Flip horizontal';

  @override
  String get flipVerticalAction => 'Flip vertical';

  @override
  String get resetGeometry => 'Reset';

  @override
  String get resetGeometryHint => 'Reset crop, rotation, and flip';

  @override
  String get cropAction => 'Crop';

  @override
  String get aspectRatioAction => 'Aspect ratio';

  @override
  String get aspectOriginal => 'Original';

  @override
  String get aspectFree => 'Free';

  @override
  String cropOutput(String width, String height) {
    return 'Result $width × $height px';
  }

  @override
  String get cropFrameLabel => 'Crop frame';

  @override
  String get cropFrameHint =>
      'Drag a corner to resize or drag inside to move. Aspect ratio options give precise crops.';

  @override
  String get zoomFit => 'Fit to screen';

  @override
  String get zoomActual => 'Actual size';

  @override
  String zoomLevel(String percent) {
    return 'Zoom $percent';
  }

  @override
  String get canvasLabel =>
      'Photo canvas. Pinch to zoom, drag to move, double-tap to zoom in or out.';

  @override
  String get presetBrowseIntro =>
      'Tap a preset to apply it. Previews show each preset on your photo.';

  @override
  String get discardTitle => 'Discard your edits?';

  @override
  String get discardBody =>
      'Your crop, adjustments, and preset aren\'t saved. Your original photo stays unchanged.';

  @override
  String get discardAction => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get sessionDiscarded =>
      'Edits discarded. Your original photo is unchanged.';

  @override
  String get availablePhotoStudio => 'Available in Photo Studio';

  @override
  String get availablePartial => 'Some presets available in Photo Studio';

  @override
  String get presetAvailableBody =>
      'Import a photo to apply this preset in Photo Studio. This photograph illustrates the look; results depend on your photo.';

  @override
  String get usePresetInPhotoStudio => 'Use in Photo Studio';

  @override
  String get adjExposure => 'Exposure';

  @override
  String get adjContrast => 'Contrast';

  @override
  String get adjHighlights => 'Highlights';

  @override
  String get adjShadows => 'Shadows';

  @override
  String get adjWhites => 'Whites';

  @override
  String get adjBlacks => 'Blacks';

  @override
  String get adjTemperature => 'Temperature';

  @override
  String get adjTint => 'Tint';

  @override
  String get adjVibrance => 'Vibrance';

  @override
  String get adjSaturation => 'Saturation';

  @override
  String get adjVignette => 'Vignette';

  @override
  String get adjFade => 'Fade';

  @override
  String get adjGrain => 'Grain';

  @override
  String get groupCurve => 'Curve';

  @override
  String get groupColorMix => 'Color mix';

  @override
  String get basicSection => 'Basic';

  @override
  String get bandRed => 'Red';

  @override
  String get bandOrange => 'Orange';

  @override
  String get bandYellow => 'Yellow';

  @override
  String get bandGreen => 'Green';

  @override
  String get bandAqua => 'Aqua';

  @override
  String get bandBlue => 'Blue';

  @override
  String get bandPurple => 'Purple';

  @override
  String get bandMagenta => 'Magenta';

  @override
  String get hslHue => 'Hue';

  @override
  String get hslLuminance => 'Luminance';

  @override
  String get colorRange => 'Color range';

  @override
  String get curveAll => 'All channels';

  @override
  String get curveChannel => 'Curve channel';

  @override
  String get curveEditorLabel =>
      'Tone curve. Drag a point, tap the graph to add one, or select a point and use the sliders.';

  @override
  String curvePoint(int index, int count) {
    return 'Point $index of $count';
  }

  @override
  String get curveInput => 'Input';

  @override
  String get curveOutput => 'Output';

  @override
  String get addPoint => 'Add point';

  @override
  String get removePoint => 'Remove point';

  @override
  String get previousPoint => 'Previous point';

  @override
  String get nextPoint => 'Next point';

  @override
  String resetNamed(String name) {
    return 'Reset $name';
  }

  @override
  String get resetAdjustments => 'Reset all adjustments';

  @override
  String setValueTitle(String name) {
    return 'Set $name';
  }

  @override
  String valueRange(String min, String max) {
    return 'Enter a value from $min to $max';
  }

  @override
  String get valueEditHint => 'Type a value';

  @override
  String get applyValue => 'Set';

  @override
  String get autoEnhance => 'Auto enhance';

  @override
  String get autoEnhanceHint =>
      'Sets light and color from this photo\'s tones. Undo to revert.';

  @override
  String get autoEnhanceApplied => 'Auto enhance applied';

  @override
  String get histogramLabel => 'Histogram of the edited crop';

  @override
  String histogramSummary(String black, String white) {
    return '$black% pure black, $white% pure white';
  }

  @override
  String get histogramPending => 'Measuring tones';

  @override
  String get compareHold => 'Hold to see the original';

  @override
  String get showingOriginal => 'Showing original';

  @override
  String get splitView => 'Before and after side by side';

  @override
  String get beforeLabel => 'Before';

  @override
  String get afterLabel => 'After';

  @override
  String get splitPosition => 'Divider position';

  @override
  String get previewUpdating => 'Updating preview';

  @override
  String get previewEngineFailed =>
      'Adjustments couldn\'t start on this device. Crop still works.';

  @override
  String get presetOriginal => 'Original';

  @override
  String get presetIntensity => 'Intensity';

  @override
  String get presetCategoryAll => 'All';

  @override
  String get presetCategoryCustom => 'Yours';

  @override
  String get presetCategories => 'Preset groups';

  @override
  String get presetPreviewNote => 'Previews show each preset on your photo.';

  @override
  String get presetsLoadFailed =>
      'Presets couldn\'t load. Light, color, and effects still work.';

  @override
  String get presetLoading => 'Rendering preview';

  @override
  String get savePreset => 'Save as preset';

  @override
  String get savePresetHint => 'Adjust the photo first';

  @override
  String get presetName => 'Preset name';

  @override
  String get presetNameDefault => 'My look';

  @override
  String get presetNameRequired => 'Enter a name';

  @override
  String get presetIncludes => 'Include';

  @override
  String get presetPrivacyNote =>
      'Crop, rotation, and your photo are never saved in a preset. Presets stay on this device.';

  @override
  String presetSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get presetSaveFailed => 'Couldn\'t save the preset. Try again.';

  @override
  String get presetSaveAction => 'Save';

  @override
  String get manageCustomPresets => 'Manage your presets';

  @override
  String get renameAction => 'Rename';

  @override
  String get duplicateAction => 'Duplicate';

  @override
  String get deleteAction => 'Delete';

  @override
  String presetActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get renamePresetTitle => 'Rename preset';

  @override
  String deletePresetTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deletePresetBody =>
      'This removes the preset from this device. Your current edit keeps its look.';

  @override
  String get customPresetsEmpty => 'Presets you save appear here.';

  @override
  String get customPresetsSkipped =>
      'Some saved presets couldn\'t be read and were skipped.';

  @override
  String get customPresetsReadOnly =>
      'Presets were saved by a newer version of Lumora and can\'t be changed here.';

  @override
  String get customPresetsUnavailable =>
      'Your saved presets can\'t be opened right now. Saving is paused so they stay safe.';

  @override
  String get customPresetsActionFailed =>
      'Couldn\'t update your presets. Try again.';

  @override
  String get opLook => 'preset';

  @override
  String get opLookIntensity => 'preset intensity';

  @override
  String get opLookRemoved => 'preset removal';

  @override
  String get opLight => 'light';

  @override
  String get opCurve => 'curve';

  @override
  String get opColor => 'color';

  @override
  String get opColorMix => 'color mix';

  @override
  String get opEffects => 'effects';

  @override
  String get opAutoEnhance => 'auto enhance';

  @override
  String get opReset => 'reset';

  @override
  String get saveStatusIdle => 'Not saved yet';

  @override
  String get saveStatusUnsaved => 'Unsaved changes';

  @override
  String get saveStatusSaving => 'Saving…';

  @override
  String get saveStatusSaved => 'Saved';

  @override
  String get saveStatusFailed => 'Couldn\'t save';

  @override
  String get retrySaveAction => 'Try saving again';

  @override
  String get savedToProjects => 'Saved to Projects';

  @override
  String get leaveUnsavedTitle => 'Your latest edits aren\'t saved';

  @override
  String get leaveUnsavedBody =>
      'Lumora couldn\'t save your latest edits. If you leave now, the project keeps its last saved version.';

  @override
  String get leaveUnsavedNewBody =>
      'Lumora couldn\'t save this photo as a project. If you leave now, your edits are lost. Your original photo stays unchanged.';

  @override
  String get leaveWithoutSaving => 'Leave without saving';

  @override
  String get exportNeedsSave =>
      'Export needs a saved project. Lumora couldn\'t save, so try again.';

  @override
  String get newProject => 'New project';

  @override
  String get projectsLoading => 'Loading projects';

  @override
  String get projectsLoadFailedTitle => 'Projects couldn\'t load';

  @override
  String get projectsLoadFailedBody =>
      'Lumora couldn\'t read its project folder. Nothing was changed or deleted.';

  @override
  String get searchProjects => 'Search projects';

  @override
  String get noProjectMatches => 'No matching projects';

  @override
  String get noProjectMatchesBody => 'Try another name or clear the search.';

  @override
  String get sortProjects => 'Sort projects';

  @override
  String get sortModified => 'Last edited';

  @override
  String get sortCreated => 'Date created';

  @override
  String get sortName => 'Name';

  @override
  String sortedBy(String order) {
    return 'Sort: $order';
  }

  @override
  String get gridView => 'Grid view';

  @override
  String get listView => 'List view';

  @override
  String projectEdited(String when) {
    return 'Edited $when';
  }

  @override
  String get projectSourceMissing => 'Original copy missing';

  @override
  String projectActionsFor(String title) {
    return 'More actions for $title';
  }

  @override
  String get openAction => 'Open';

  @override
  String get projectDetails => 'Details';

  @override
  String get renameProject => 'Rename project';

  @override
  String get projectName => 'Project name';

  @override
  String get projectNameRequired => 'Enter a name for the project.';

  @override
  String projectCopyTitle(String title) {
    return '$title copy';
  }

  @override
  String get projectDuplicated => 'Project duplicated';

  @override
  String get projectDeleted => 'Project deleted';

  @override
  String get projectActionFailed => 'That didn\'t work. Nothing was changed.';

  @override
  String get projectOpenFailed =>
      'This project couldn\'t be opened. Its private copy may be damaged.';

  @override
  String deleteProjectTitle(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get deleteProjectBody =>
      'This removes the project and its private copy from Lumora. Photos and videos in your gallery and files you\'ve already exported or shared stay where they are.';

  @override
  String get detailCreated => 'Created';

  @override
  String get detailModified => 'Last edited';

  @override
  String get detailOriginal => 'Original';

  @override
  String get detailLastExport => 'Last export';

  @override
  String get detailNever => 'Not exported yet';

  @override
  String get detailExports => 'Exports recorded';

  @override
  String get projectPrivateNote =>
      'Lumora keeps a private copy of the original inside the app. Your gallery photo is never edited.';

  @override
  String damagedProjectsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects can\'t be opened',
      one: '1 project can\'t be opened',
    );
    return '$_temp0';
  }

  @override
  String get damagedProjectsBody =>
      'Lumora left these files untouched. You can delete them to free space.';

  @override
  String get damagedProjectName => 'this damaged project';

  @override
  String get damageUnreadable => 'Project file can\'t be read';

  @override
  String get damageInvalid => 'Project file is damaged';

  @override
  String get damageNewerVersion =>
      'Made with a newer version of Lumora. Update the app to open it.';

  @override
  String seeAllProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count projects',
      one: 'See 1 project',
    );
    return '$_temp0';
  }

  @override
  String get recoveryTitle => 'Pick up where you left off';

  @override
  String recoveryBody(String title) {
    return '“$title” was open when Lumora closed. Your last saved edits are kept.';
  }

  @override
  String get recoveryOpen => 'Open project';

  @override
  String get dismissAction => 'Dismiss';

  @override
  String get storageTitle => 'Storage';

  @override
  String get storageMeasuring => 'Measuring storage';

  @override
  String get storageFailedTitle => 'Storage couldn\'t be measured';

  @override
  String get storageFailedBody =>
      'Lumora couldn\'t read its folders. Nothing was changed.';

  @override
  String storageProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
      zero: 'No projects',
    );
    return '$_temp0';
  }

  @override
  String get storageOriginals => 'Private copies of originals';

  @override
  String get storageOriginalsNote =>
      'Needed to edit and export again at full resolution.';

  @override
  String get storageThumbnails => 'Thumbnails';

  @override
  String get storageProjectData => 'Edit data';

  @override
  String get storageTemporaryExports => 'Temporary export files';

  @override
  String get storageTemporaryExportsNote =>
      'Kept for sharing. Lumora removes them a day after export.';

  @override
  String get clearExportsAction => 'Clear temporary files';

  @override
  String get clearExportsTitle => 'Clear temporary export files?';

  @override
  String get clearExportsBody =>
      'Copies you saved to the gallery and your projects stay. A share that is still in progress may stop working.';

  @override
  String get clearAction => 'Clear';

  @override
  String get exportsCleared => 'Temporary export files cleared';

  @override
  String get storageDeleteNote =>
      'To free more space, delete projects you no longer need. Deleting a project never removes photos from your gallery.';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportChecking => 'Checking memory…';

  @override
  String get exportFileName => 'File name';

  @override
  String exportFileNameHelp(String name) {
    return 'Saved as $name';
  }

  @override
  String get exportFormat => 'Format';

  @override
  String get formatJpegHelp => 'Smaller files for sharing. No transparency.';

  @override
  String get formatPngHelp => 'Lossless and keeps transparency. Larger files.';

  @override
  String get exportQuality => 'JPEG quality';

  @override
  String exportQualityValue(int quality) {
    return 'Quality $quality of 100';
  }

  @override
  String get exportSocialSize => 'Social size';

  @override
  String get socialNone => 'Keep my crop';

  @override
  String get socialSquare => 'Square post';

  @override
  String get socialPortrait => 'Portrait post';

  @override
  String get socialStory => 'Story';

  @override
  String get socialLandscape => 'Landscape';

  @override
  String get socialPortraitPhoto => 'Portrait 3:4';

  @override
  String get socialMarketplace => 'Marketplace listing';

  @override
  String get fitFill => 'Fill frame';

  @override
  String get fitPad => 'Show whole photo';

  @override
  String get fitFillHelp =>
      'The photo covers the frame. Edges outside it are cropped; move the position to choose what stays.';

  @override
  String get fitPadHelp =>
      'The whole photo fits inside the frame, with a border filling the rest.';

  @override
  String get positionHorizontal => 'Horizontal position';

  @override
  String get positionVertical => 'Vertical position';

  @override
  String get exportResolution => 'Size';

  @override
  String resolutionOriginal(String edge) {
    return 'Original ($edge px)';
  }

  @override
  String resolutionLongEdge(String edge) {
    return '$edge px';
  }

  @override
  String get resolutionCustom => 'Custom';

  @override
  String get resolutionCustomLabel => 'Long edge';

  @override
  String exportCustomSizeError(String min, String max) {
    return 'Enter a size from $min to $max px.';
  }

  @override
  String get exportBackground => 'Background';

  @override
  String get backgroundWhite => 'White';

  @override
  String get backgroundBlack => 'Black';

  @override
  String get backgroundTransparent => 'Transparent';

  @override
  String get backgroundJpegNote =>
      'JPEG can\'t store transparency. Choose PNG to keep it.';

  @override
  String get exportPrivacyTitle => 'What\'s in the file';

  @override
  String get exportPrivacyBody =>
      'Only the edited image. Location, camera details, and other metadata from the original aren\'t copied, and the rotation is applied to the pixels.';

  @override
  String pixelSize(String width, String height) {
    return '$width × $height px';
  }

  @override
  String compositionPreview(String size) {
    return 'Export preview, $size';
  }

  @override
  String get exportUpscaledNote =>
      'This size enlarges the photo beyond its original pixels, so it may look softer.';

  @override
  String get exportMemoryTitle => 'Full size needs more memory';

  @override
  String exportMemoryBody(
    String width,
    String height,
    String needed,
    String available,
    String safe,
  ) {
    return 'Exporting at $width × $height px needs about $needed of memory, and about $available is safe to use right now. Lumora can export at $safe px on the long edge instead.';
  }

  @override
  String exportMemoryNoOptionBody(String width, String height) {
    return 'Exporting at $width × $height px needs more memory than this device has available right now. Close other apps or choose a smaller size, then try again.';
  }

  @override
  String exportAtSize(String edge) {
    return 'Export at $edge px';
  }

  @override
  String get stagePreparing => 'Preparing';

  @override
  String get stageDecoding => 'Reading the original';

  @override
  String get stageRendering => 'Applying your edits';

  @override
  String get stageEncoding => 'Encoding the file';

  @override
  String get stageFinalizing => 'Finishing';

  @override
  String get stageCompleted => 'Export complete';

  @override
  String get stageFailed => 'Export failed';

  @override
  String get exportCancelling => 'Cancelling…';

  @override
  String get exportCancelled => 'Export cancelled. No file was created.';

  @override
  String get exportErrorMissingSource =>
      'The project\'s private copy of the original is missing, so it can\'t be exported.';

  @override
  String get exportErrorStorage =>
      'Not enough free storage for this export. Free up space or choose a smaller size.';

  @override
  String get exportErrorMemory =>
      'This export needs more memory than is available. Choose a smaller size.';

  @override
  String get exportErrorDecode => 'The original photo couldn\'t be read.';

  @override
  String get exportErrorEncode =>
      'The image couldn\'t be encoded. Try the other format.';

  @override
  String get exportErrorUnsupported =>
      'This format isn\'t available on this device.';

  @override
  String get exportErrorGeneric =>
      'Export failed. Nothing was saved. Try again.';

  @override
  String get exportDoneTitle => 'Export ready';

  @override
  String get exportReady => 'Rendered at full quality and ready';

  @override
  String exportedImageLabel(String name) {
    return 'Exported image $name';
  }

  @override
  String get exportPreviewUnavailable => 'Preview unavailable';

  @override
  String get saveToGallery => 'Save to gallery';

  @override
  String get gallerySaving => 'Saving to gallery…';

  @override
  String get gallerySavedShort => 'Saved to gallery';

  @override
  String get gallerySaved => 'Saved to Pictures/Lumora in your gallery';

  @override
  String get galleryFailed =>
      'Couldn\'t save to the gallery. The exported file is still here; try again.';

  @override
  String get galleryUnsupported =>
      'Saving to the gallery needs Android 10 or later. You can still share the file.';

  @override
  String get shareAction => 'Share';

  @override
  String get shareNote =>
      'Opens Android\'s share sheet. You choose the app and the recipient.';

  @override
  String get shareSheetOpened => 'Share sheet opened';

  @override
  String get shareFailed => 'The share sheet couldn\'t open. Try again.';

  @override
  String get continueEditing => 'Continue editing';

  @override
  String get backToProjects => 'Back to projects';

  @override
  String get exportTemporaryNote =>
      'This file is kept in Lumora for a day so you can share it. Save it to the gallery to keep it.';

  @override
  String get projectMissingTitle => 'Project not found';

  @override
  String get projectMissingBody => 'It may have been deleted.';

  @override
  String get productStudioTitle => 'Product Studio';

  @override
  String get productUntitled => 'Untitled product';

  @override
  String get productPreparing => 'Preparing your product';

  @override
  String get productOpenFailedTitle => 'This product couldn\'t be opened';

  @override
  String get productOpenFailedBody =>
      'Lumora couldn\'t read the image. Your original photo stays unchanged. Go back and choose it again.';

  @override
  String get productEarlyAccessBody =>
      'Remove a background by hand, place your product on a color, gradient, or your own image, and export a transparent PNG or a JPEG. Everything runs on this device.';

  @override
  String get productToolRemove => 'Remove';

  @override
  String get productToolBackground => 'Background';

  @override
  String get productToolTransform => 'Position';

  @override
  String get productToolShadow => 'Shadow';

  @override
  String get productToolAdjust => 'Adjust';

  @override
  String get productToolTemplates => 'Templates';

  @override
  String get productOpMask => 'brush stroke';

  @override
  String get productOpMaskReset => 'mask reset';

  @override
  String get productOpTemplate => 'template';

  @override
  String get productOpReset => 'reset';

  @override
  String get productReset => 'Reset';

  @override
  String get productMaskCanvasLabel => 'Product cutout';

  @override
  String get productMaskCanvasHint =>
      'Drag with one finger to paint. Use two fingers to zoom and move.';

  @override
  String get productCanvasLabel => 'Product composition';

  @override
  String get productTransformHint =>
      'Drag to move the product. Use two fingers to resize and rotate.';

  @override
  String get productCompare => 'Show original';

  @override
  String get productZoomIn => 'Zoom in';

  @override
  String get productZoomOut => 'Zoom out';

  @override
  String get productBrushErase => 'Erase';

  @override
  String get productBrushRestore => 'Restore';

  @override
  String get productBrushSize => 'Brush size';

  @override
  String get productBrushSoftness => 'Edge softness';

  @override
  String get productBrushHint =>
      'Erase removes the background. Restore brings back parts of the original photo.';

  @override
  String get productMaskHistoryFull =>
      'This stroke wasn\'t added. Undo a step or reset the mask, then try again.';

  @override
  String get productResetMask => 'Reset mask';

  @override
  String get productStartedFromAlpha =>
      'This image already has transparency, so its cutout is the starting point.';

  @override
  String get productAutoRemovalTitle => 'Automatic background removal';

  @override
  String get productAutoRemovalUnavailable =>
      'Not available in this version. Lumora doesn\'t include a licensed on-device model yet, and it never uploads your photos. Use Erase and Restore instead.';

  @override
  String get productBackgroundColor => 'Color';

  @override
  String get productBackgroundGradient => 'Gradient';

  @override
  String get productBackgroundImage => 'Image';

  @override
  String get productTransparentNote =>
      'Transparent areas stay transparent in PNG exports.';

  @override
  String productColorSwatch(String hex) {
    return 'Color $hex';
  }

  @override
  String get productCustomColor => 'Hex color';

  @override
  String get productHexError => 'Enter a color like #1579E6.';

  @override
  String get productGradientStart => 'Start color';

  @override
  String get productGradientEnd => 'End color';

  @override
  String get productGradientDirection => 'Direction';

  @override
  String get productGradientVertical => 'Top to bottom';

  @override
  String get productGradientHorizontal => 'Left to right';

  @override
  String get productReplaceImage => 'Choose image';

  @override
  String get productResetPosition => 'Reset position';

  @override
  String get productImageBackgroundNote =>
      'Lumora keeps a private copy of this image in the project. Your original stays unchanged.';

  @override
  String get productBackgroundMissing =>
      'The background image is missing. Choose another one in Background.';

  @override
  String get productBackgroundImportFailed =>
      'That image couldn\'t be used as a background. Try another one.';

  @override
  String get productPreviewFailed =>
      'The preview couldn\'t update. Your edits are kept.';

  @override
  String get productCanvasSize => 'Canvas size';

  @override
  String productTemplateSize(int width, int height) {
    return 'Template $width × $height';
  }

  @override
  String get productHorizontalPosition => 'Horizontal position';

  @override
  String get productVerticalPosition => 'Vertical position';

  @override
  String get productScale => 'Size';

  @override
  String get productRotation => 'Rotation';

  @override
  String get productCenter => 'Center';

  @override
  String get productFit => 'Fit to canvas';

  @override
  String get productTransformNote =>
      'The product keeps its proportions. It snaps to the center lines while you drag.';

  @override
  String get productShadowOpacity => 'Opacity';

  @override
  String get productShadowSoftness => 'Softness';

  @override
  String get productShadowOffsetX => 'Horizontal offset';

  @override
  String get productShadowOffsetY => 'Vertical offset';

  @override
  String get productShadowNote =>
      'A flat drop shadow from the product\'s outline. It doesn\'t simulate real lighting.';

  @override
  String get productAdjustNote =>
      'Changes apply to the product only, not the background.';

  @override
  String get productTemplatesNote =>
      'Previews show your own product. Tap a template to apply its canvas, background, position, and shadow.';

  @override
  String productTemplateApplied(String name) {
    return 'Based on $name';
  }

  @override
  String productTemplateAppliedModified(String name) {
    return 'Based on $name, with your changes';
  }

  @override
  String get productResetToTemplate => 'Reset to template';

  @override
  String get templateCleanCommerce => 'Clean Commerce';

  @override
  String get templateLuxuryNoir => 'Luxury Noir';

  @override
  String get templateGlacierProduct => 'Glacier';

  @override
  String get templateSoftPastel => 'Soft Pastel';

  @override
  String get templateNaturalEssence => 'Natural Essence';

  @override
  String get templateMinimalStudio => 'Minimal Studio';

  @override
  String get templatePremiumBeauty => 'Premium Beauty';

  @override
  String get templateFoodCatalog => 'Food Catalog';

  @override
  String get templateModernTechnology => 'Modern Tech';

  @override
  String get templateFashionCatalog => 'Fashion Catalog';

  @override
  String get templateWarmLifestyle => 'Warm Lifestyle';

  @override
  String get templateBoldCampaign => 'Bold Campaign';

  @override
  String get productDiscardBody =>
      'Your product edits aren\'t saved. Your original photo stays unchanged.';

  @override
  String get productLeaveUnsavedNewBody =>
      'Lumora couldn\'t save this product as a project. If you leave now, your edits are lost. Your original photo stays unchanged.';

  @override
  String get productMaskUnreadable =>
      'This project\'s mask file can\'t be read, so it can\'t be exported. Open the project to start a new mask.';

  @override
  String get productMaskDamagedTitle => 'The mask can\'t be read';

  @override
  String get productMaskDamagedBody =>
      'The saved cutout for this project is missing or damaged. You can start a new mask; the damaged file is replaced only after your next edit. Your original photo and composition settings stay unchanged.';

  @override
  String get productMaskDamagedAction => 'Start a new mask';

  @override
  String get productPngNote => 'PNG is lossless.';

  @override
  String get productPngTransparentNote =>
      'PNG keeps transparent areas transparent.';

  @override
  String get productJpegNote =>
      'JPEG can\'t store transparency. Transparent areas are filled with the color you choose.';

  @override
  String get productFlattenColor => 'Fill transparent areas with';

  @override
  String productExportCanvasSize(String size) {
    return 'Canvas · $size';
  }

  @override
  String productExportDoubleSize(String size) {
    return 'Double · $size';
  }

  @override
  String productExportOutput(String size, String memory) {
    return 'Output $size. Needs about $memory of memory.';
  }

  @override
  String get productExportUpscaled =>
      'At this size the product is enlarged beyond its original pixels, so it may look softer.';

  @override
  String get productExportPrivacy =>
      'Rendered from your original photo, not the preview. Location, camera details, and other metadata aren\'t copied.';

  @override
  String get productExportPreviewLabel => 'Saved composition preview';

  @override
  String get studioProductBadge => 'Product';

  @override
  String get designIntro =>
      'Start from a photo, a template or a blank canvas, then export PNG or JPEG on this device.';

  @override
  String get designSize => 'Canvas size';

  @override
  String get designText => 'Add text';

  @override
  String get designEdit => 'Edit text';

  @override
  String get designShape => 'Add rectangle';

  @override
  String get designImage => 'Add image';

  @override
  String get designLayers => 'Layers';

  @override
  String get designUp => 'Bring forward';

  @override
  String get designDown => 'Send backward';

  @override
  String get designPan => 'Pan and zoom';

  @override
  String get designMove => 'Move layer';

  @override
  String get designBrand => 'Brand Kit';

  @override
  String get designCreate => 'New brand';

  @override
  String get designName => 'Brand name';

  @override
  String get designColors => 'Palette (2–8 hex colors, separated by spaces)';

  @override
  String get designBold => 'Bold';

  @override
  String get designPrimary => 'Primary logo';

  @override
  String get designSecondary => 'Secondary logo';

  @override
  String get designAssets => 'Brand assets';

  @override
  String get designLimit => 'Use an image up to 1024 × 1024 and 512 KB as PNG.';

  @override
  String get designApply => 'Apply style';

  @override
  String get designInvalid => 'Check the name, colors and image limits.';

  @override
  String get designFailure => 'Could not complete this action. Try again.';

  @override
  String get designRemove =>
      'Delete this brand? Saved designs will keep their style.';

  @override
  String get designMax =>
      'Limit reached: 100 layers, 12 images, and 9 MB of embedded pictures in total.';

  @override
  String get designEmpty => 'No layers yet';

  @override
  String get designLeave => 'Leave without saving your changes?';

  @override
  String get designCaption => 'Text';

  @override
  String get designRectangle => 'Rectangle';

  @override
  String get designPhoto => 'Photo';

  @override
  String get designAsset => 'Image';

  @override
  String get designPaletteHint =>
      'First color for background, second for text, last for shapes.';

  @override
  String get designEditBrand => 'Edit brand';

  @override
  String get designAddAsset => 'Add brand asset';

  @override
  String get designWidth => 'Width';

  @override
  String get designHeight => 'Height';

  @override
  String get designTemplates => 'Templates';

  @override
  String get designElements => 'Elements';

  @override
  String get designStyle => 'Style';

  @override
  String get designTypography => 'Typography';

  @override
  String get designArrange => 'Arrange';

  @override
  String get designCanvasSize => 'Canvas size';

  @override
  String get designQuality => 'Quality';

  @override
  String get designJpegMatte =>
      'JPEG has no transparency. A white background is added.';

  @override
  String designOutput(int width, int height, int memory) {
    return '$width × $height px · about $memory MB of memory';
  }

  @override
  String get designExportImage => 'Export image';

  @override
  String get designLandscape => 'Landscape';

  @override
  String get designMarketplace => 'Marketplace square';

  @override
  String get designPoster => 'Poster';

  @override
  String get designCustomSize => 'Custom size';

  @override
  String designSizeRule(int min, int max) {
    return '$min–$max px per side, up to 12 megapixels.';
  }

  @override
  String get designRounded => 'Rounded';

  @override
  String get designEllipse => 'Ellipse';

  @override
  String get designTriangle => 'Triangle';

  @override
  String get designLine => 'Line';

  @override
  String get designArrow => 'Arrow';

  @override
  String get designBadge => 'Badge';

  @override
  String get designDivider => 'Divider';

  @override
  String get designFontSize => 'Font size';

  @override
  String get designItalic => 'Italic';

  @override
  String get designUnderline => 'Underline';

  @override
  String get designAlignLeft => 'Left';

  @override
  String get designAlignCenter => 'Center';

  @override
  String get designAlignRight => 'Right';

  @override
  String get designAlignTop => 'Top';

  @override
  String get designAlignMiddle => 'Middle';

  @override
  String get designAlignBottom => 'Bottom';

  @override
  String get designSpacing => 'Letter spacing';

  @override
  String get designLineHeight => 'Line height';

  @override
  String get designBoxWidth => 'Text box width';

  @override
  String get designShadow => 'Shadow';

  @override
  String get designOutline => 'Outline';

  @override
  String get designOutlineColor => 'Outline color';

  @override
  String get designFill => 'Color';

  @override
  String get designFilled => 'Filled';

  @override
  String get designStrokeWidth => 'Border width';

  @override
  String get designStrokeColor => 'Border color';

  @override
  String get designCorner => 'Corner radius';

  @override
  String get designReplace => 'Replace image';

  @override
  String get designFitCover => 'Fill frame';

  @override
  String get designFitContain => 'Fit inside';

  @override
  String get designFitStretch => 'Stretch';

  @override
  String get designCrop => 'Crop from each side';

  @override
  String get designLockAspect => 'Lock aspect ratio';

  @override
  String get designCenter => 'Center on canvas';

  @override
  String get designReset => 'Reset';

  @override
  String get designTransparent => 'Transparent background';

  @override
  String get designGradient => 'Gradient';

  @override
  String get designGradientColor => 'Second color';

  @override
  String get designDirection => 'Direction';

  @override
  String get designBackgroundImage => 'Background image';

  @override
  String get designScale => 'Scale';

  @override
  String get designRemoveImage => 'Remove background image';

  @override
  String get designToFront => 'Bring to front';

  @override
  String get designToBack => 'Send to back';

  @override
  String get designDistributeH => 'Space horizontally';

  @override
  String get designDistributeV => 'Space vertically';

  @override
  String get designGroup => 'Group';

  @override
  String get designUngroup => 'Ungroup';

  @override
  String get designGrouped => 'Grouped';

  @override
  String get designFlipH => 'Flip horizontally';

  @override
  String get designFlipV => 'Flip vertically';

  @override
  String get designOpacity => 'Opacity';

  @override
  String get designApplyOpacity => 'Apply opacity';

  @override
  String get designRename => 'Rename layer';

  @override
  String get designSelectMore => 'Add to selection';

  @override
  String get designHide => 'Hide layer';

  @override
  String get designShow => 'Show layer';

  @override
  String get designLock => 'Lock layer';

  @override
  String get designUnlock => 'Unlock layer';

  @override
  String get designSnapOn => 'Snapping on';

  @override
  String get designSnapOff => 'Snapping off';

  @override
  String get designPreview => 'Full preview';

  @override
  String get designSearchTemplates => 'Search templates';

  @override
  String get designSearchBrands => 'Search brands';

  @override
  String get designAll => 'All';

  @override
  String get designFavorites => 'Favorites';

  @override
  String get designRecent => 'Recent';

  @override
  String get designNoTemplates => 'No matching templates.';

  @override
  String get designUseTemplate => 'Use this template';

  @override
  String get designTemplateBrand => 'Works with Brand Kit colors and logo.';

  @override
  String get designCatBusiness => 'Business';

  @override
  String get designCatFood => 'Food';

  @override
  String get designCatCreator => 'Creator';

  @override
  String get designCatLifestyle => 'Lifestyle';

  @override
  String get designCatBranding => 'Branding';

  @override
  String get designBlank => 'Blank canvas';

  @override
  String get designFromTemplate => 'Start from a template';

  @override
  String get designUseInSocial => 'Use in a Social design';

  @override
  String get designDescription => 'Description';

  @override
  String get designRoles => 'Color roles';

  @override
  String get designRolePrimary => 'Primary color';

  @override
  String get designRoleSecondary => 'Secondary color';

  @override
  String get designRoleAccent => 'Accent color';

  @override
  String get designRoleNeutral => 'Neutral color';

  @override
  String get designFromPalette => 'From palette order';

  @override
  String get designMark => 'Icon or brand mark';

  @override
  String get designFromTemplateBody =>
      'Editable layouts with your own text, photo and colors.';

  @override
  String get designBlankBody => 'Add text, shapes and images yourself.';

  @override
  String designImageStored(int width, int height) {
    return 'This design keeps the image at $width × $height px.';
  }

  @override
  String designUpscaled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count images are enlarged beyond their stored pixels at this size and may look soft.',
      one: '1 image is enlarged beyond its stored pixels at this size and may look soft.',
    );
    return '$_temp0';
  }

  @override
  String get designUpgradeLater =>
      'This design opened as before. Lumora will try again to move its images into separate files next time. Check that the device has free storage.';

  @override
  String get storageDesignImages => 'Design images and videos';

  @override
  String get storageDesignImagesNote =>
      'Original images in Social designs and videos in Video Studio. Removed only with their project.';

  @override
  String get storageDesignPreviews => 'Design previews and video frames';

  @override
  String get storageDesignPreviewsNote =>
      'Smaller copies for editing. Rebuilt when a project opens.';

  @override
  String get clearPreviewsAction => 'Clear previews';

  @override
  String get previewsCleared => 'Previews cleared. Originals were not changed.';

  @override
  String get designImagesMissing =>
      'An image in this design is missing or damaged. It shows as a gray box. Replace or delete it to save changes and export.';

  @override
  String get designReduceTitle => 'Keep a smaller copy?';

  @override
  String designReduceBody(
    int width,
    int height,
    int keptWidth,
    int keptHeight,
  ) {
    return 'This image is $width × $height px, more than a Social design can keep. Lumora can keep a copy at $keptWidth × $keptHeight px. The exported file is not changed.';
  }

  @override
  String get designReduceAction => 'Keep smaller copy';

  @override
  String get cmpStorageUnavailable =>
      'Storage is not ready yet. Try again in a moment.';

  @override
  String get cmpOpenAction => 'Open campaigns';

  @override
  String get cmpStudioIntro =>
      'Turn one product or a whole catalog into posts, stories and banners in several sizes. Everything is made on this device from layouts, not generative AI.';

  @override
  String get cmpNewTitle => 'New campaign';

  @override
  String get cmpNewAction => 'New campaign';

  @override
  String get cmpNameLabel => 'Campaign name';

  @override
  String get cmpCreateAction => 'Create';

  @override
  String get cmpSaveFailed =>
      'Couldn’t save. Check free storage and try again.';

  @override
  String get cmpRenameAction => 'Rename';

  @override
  String get cmpDuplicateAction => 'Duplicate';

  @override
  String get cmpDuplicateNote =>
      'Copies the brief, products and choices, not generated designs';

  @override
  String get cmpDeleteAction => 'Delete';

  @override
  String get cmpSaveAction => 'Save';

  @override
  String cmpCopyName(String name) {
    return '$name copy';
  }

  @override
  String cmpDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get cmpDeleteBody =>
      'The brief, catalog and campaign photos are deleted. Generated designs stay in Projects.';

  @override
  String get cmpLoadFailedTitle => 'Campaigns couldn’t be read';

  @override
  String get cmpLoadFailedBody => 'Your files were not changed. Try again.';

  @override
  String get cmpRetryAction => 'Try again';

  @override
  String get cmpEmptyTitle => 'No campaigns yet';

  @override
  String get cmpEmptyBody =>
      'Create a campaign, add your products, pick layouts and sizes, and Lumora makes every design for you to review.';

  @override
  String get cmpSearchHint => 'Search campaigns';

  @override
  String get cmpSortRecent => 'Recent';

  @override
  String get cmpSortName => 'Name';

  @override
  String get cmpNoMatch => 'Nothing matches these filters.';

  @override
  String get cmpTooNewTitle => 'Made with a newer version';

  @override
  String get cmpTooNewBody =>
      'Update Lumora to open this campaign. It was left unchanged.';

  @override
  String get cmpDamagedTitle => 'A campaign couldn’t be read';

  @override
  String get cmpDamagedBody =>
      'Its files were left as they are. Other campaigns are not affected.';

  @override
  String get cmpStatusInterrupted =>
      'Generation stopped when the app closed. Resume when ready.';

  @override
  String get cmpStatusPaused => 'Paused';

  @override
  String cmpStatusFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs failed',
      one: '1 design failed',
    );
    return '$_temp0';
  }

  @override
  String cmpLibraryCounts(int products, int designs) {
    String _temp0 = intl.Intl.pluralLogic(
      products,
      locale: localeName,
      other: '$products products',
      one: '1 product',
    );
    String _temp1 = intl.Intl.pluralLogic(
      designs,
      locale: localeName,
      other: '$designs designs',
      one: '1 design',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String cmpUpdated(String date) {
    return 'Updated $date';
  }

  @override
  String cmpExportsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count times',
      one: 'Exported once',
    );
    return '$_temp0';
  }

  @override
  String get cmpMoreActions => 'More actions';

  @override
  String get cmpCancelAction => 'Cancel';

  @override
  String get cmpSetupTab => 'Setup';

  @override
  String cmpResultsTab(int count) {
    return 'Results ($count)';
  }

  @override
  String get cmpBriefStep => 'Campaign brief';

  @override
  String get cmpBriefEmpty => 'Business name, call to action and dates';

  @override
  String get cmpProductsStep => 'Products';

  @override
  String get cmpProductsEmpty => 'Add products by hand or from a CSV';

  @override
  String cmpProductsSummary(int count, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return '$_temp0, $photos with a photo';
  }

  @override
  String get cmpBrandStep => 'Brand';

  @override
  String get cmpBrandNone => 'Pack colors, no brand';

  @override
  String get cmpPacksStep => 'Layout packs';

  @override
  String get cmpPacksEmpty => 'Choose one or more';

  @override
  String get cmpFormatsStep => 'Sizes';

  @override
  String get cmpFormatsEmpty => 'Square, story, banner and more';

  @override
  String cmpInterruptedNotice(int done, int total) {
    return 'Generation stopped with $done of $total designs finished. Finished designs are kept; resume from Results.';
  }

  @override
  String get cmpSetupIntro =>
      'Work through the steps in order. You can come back and change anything before generating.';

  @override
  String get cmpReviewAction => 'Review designs';

  @override
  String get cmpNotReady =>
      'Add a product with a photo, a layout pack and a size first.';

  @override
  String get cmpObjectiveLaunch => 'Product launch';

  @override
  String get cmpObjectiveFlashSale => 'Flash sale';

  @override
  String get cmpObjectiveSeasonal => 'Seasonal promotion';

  @override
  String get cmpObjectiveNewArrival => 'New arrival';

  @override
  String get cmpObjectiveAwareness => 'Brand awareness';

  @override
  String get cmpObjectiveCatalog => 'Product catalog';

  @override
  String get cmpObjectiveService => 'Service promotion';

  @override
  String get cmpObjectiveEvent => 'Event promotion';

  @override
  String get cmpNameRequired => 'Enter a name.';

  @override
  String get cmpDatesInvalid => 'The end date is before the start date.';

  @override
  String get cmpTextTooLong =>
      'A field is longer than allowed. Shorten it and save again.';

  @override
  String get cmpObjectiveLabel => 'Objective';

  @override
  String get cmpBusinessLabel => 'Business name';

  @override
  String get cmpCtaLabel => 'Call to action';

  @override
  String get cmpCtaHelp =>
      'Shown on the button, for example “Order on WhatsApp”';

  @override
  String get cmpContactLabel => 'Contact';

  @override
  String get cmpPromoLabel => 'Promotional text';

  @override
  String get cmpPromoHelp =>
      'Shown as written in the badge, instead of a discount calculated from prices';

  @override
  String get cmpDescriptionLabel => 'Description';

  @override
  String get cmpCurrencyLabel => 'Currency';

  @override
  String get cmpCurrencyLocked =>
      'Products already have prices in this currency. Remove their prices to change it.';

  @override
  String get cmpPeriodLabel => 'Campaign dates';

  @override
  String get cmpStartDate => 'Start date';

  @override
  String get cmpEndDate => 'End date';

  @override
  String get cmpClearDates => 'Clear dates';

  @override
  String get cmpTermsLabel => 'Terms and conditions';

  @override
  String cmpUsePacks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Use $count packs',
      one: 'Use 1 pack',
      zero: 'Use no packs',
    );
    return '$_temp0';
  }

  @override
  String get cmpPacksIntro =>
      'Each pack has its own layout for every size. Previews use your first product; the gray area is where its photo goes.';

  @override
  String get cmpSuggested => 'Suits your objective';

  @override
  String get cmpNeedsSalePrice => 'Needs a promotional price or text';

  @override
  String get cmpCustomTitle => 'Custom size';

  @override
  String get cmpWidthLabel => 'Width (px)';

  @override
  String get cmpHeightLabel => 'Height (px)';

  @override
  String cmpCustomInvalid(int min, int max) {
    return 'Use whole pixels from $min to $max on each side, up to 12 megapixels.';
  }

  @override
  String get cmpAddAction => 'Add';

  @override
  String cmpUseFormats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Use $count sizes',
      one: 'Use 1 size',
      zero: 'Use no sizes',
    );
    return '$_temp0';
  }

  @override
  String get cmpFormatsIntro =>
      'Choose where the designs will be used. Each size gets its own layout instead of a stretched copy.';

  @override
  String get cmpCustomLabel => 'Custom size';

  @override
  String get cmpFormatsNote =>
      'Sizes are common starting points, not requirements of any platform.';

  @override
  String get cmpBrandPick => 'Choose a Brand Kit';

  @override
  String get cmpBrandPickNote =>
      'Colors and logo are copied into this campaign';

  @override
  String get cmpBrandNoneNote => 'Each pack keeps its own colors';

  @override
  String cmpDeleteProductsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count products?',
      one: 'Delete 1 product?',
    );
    return '$_temp0';
  }

  @override
  String get cmpDeleteProductsBody =>
      'Their photos are removed from this campaign.';

  @override
  String get cmpDeleteProductsUsed =>
      'Their photos are removed from this campaign, and their designs are removed from Results. Designs you edited stay in Projects.';

  @override
  String cmpImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count products',
      one: 'Added 1 product',
    );
    return '$_temp0';
  }

  @override
  String cmpSelected(int count) {
    return '$count selected';
  }

  @override
  String get cmpImportCsv => 'Import CSV';

  @override
  String get cmpAddProduct => 'Add product';

  @override
  String get cmpCatalogEmptyTitle => 'No products yet';

  @override
  String get cmpCatalogEmptyBody =>
      'Add a product with its photo and price, or paste a CSV from a spreadsheet.';

  @override
  String get cmpSearchProducts => 'Search name or SKU';

  @override
  String get cmpSortAdded => 'Added';

  @override
  String get cmpSortPrice => 'Price';

  @override
  String get cmpAllCategories => 'All categories';

  @override
  String cmpCatalogFull(int max) {
    return 'A campaign holds up to $max products.';
  }

  @override
  String get cmpNoPhoto => 'No photo';

  @override
  String get cmpPriceInvalid =>
      'Enter digits only, for example 25000 or 25.000.';

  @override
  String get cmpSaleAbovePrice =>
      'The promotional price is higher than the regular price.';

  @override
  String get cmpAddProductTitle => 'Add product';

  @override
  String get cmpEditProduct => 'Edit product';

  @override
  String get cmpProductPhoto => 'Product photo';

  @override
  String get cmpPhotoNote =>
      'The original file is kept at full quality. A transparent PNG cutout from Product Studio works best.';

  @override
  String get cmpChoosePhoto => 'Choose photo';

  @override
  String get cmpReplacePhoto => 'Replace photo';

  @override
  String get cmpProductNameLabel => 'Product name';

  @override
  String get cmpSkuLabel => 'SKU';

  @override
  String get cmpCategoryLabel => 'Category';

  @override
  String cmpPriceLabel(String currency) {
    return 'Regular price ($currency)';
  }

  @override
  String cmpSalePriceLabel(String currency) {
    return 'Promotional price ($currency)';
  }

  @override
  String get cmpDiscountNone => 'Leave empty when there is no promotion';

  @override
  String cmpDiscountDerived(int percent) {
    return 'Shown as $percent% off, calculated from the two prices';
  }

  @override
  String get cmpProductCtaHelp =>
      'Optional; replaces the campaign’s call to action for this product';

  @override
  String get cmpAvailabilityLabel => 'Availability';

  @override
  String get cmpCsvMissingName => 'name is empty';

  @override
  String get cmpCsvPrice => 'price is not a number';

  @override
  String get cmpCsvSalePrice => 'sale_price is not a number';

  @override
  String cmpCsvCurrency(String code) {
    return 'currency is not $code';
  }

  @override
  String get cmpCsvDuplicate => 'SKU appears earlier in the file';

  @override
  String get cmpCsvTooLarge =>
      'This text is larger than 512 KB. Split it into smaller files.';

  @override
  String cmpCsvTooManyRows(int max) {
    return 'Import up to $max rows at a time.';
  }

  @override
  String cmpCsvQuote(int line) {
    return 'A quoted value is not closed near line $line.';
  }

  @override
  String get cmpCsvNoName => 'The first row needs a name column.';

  @override
  String get cmpCsvColumns => 'A column name appears twice in the first row.';

  @override
  String get cmpCsvEmpty => 'There are no rows to import.';

  @override
  String cmpCsvIntro(String columns) {
    return 'Paste CSV text from a spreadsheet. The first row names the columns: $columns. Only name is required.';
  }

  @override
  String get cmpPasteCsv => 'Paste from clipboard';

  @override
  String get cmpCopyExample => 'Copy example CSV';

  @override
  String get cmpExampleCopied =>
      'Example copied. Paste it into a spreadsheet to start.';

  @override
  String get cmpCsvTextLabel => 'CSV text';

  @override
  String get cmpCsvSafety =>
      'Values are read as plain text. Formulas are not calculated and links are not opened.';

  @override
  String cmpCsvSummary(int valid, int invalid) {
    return '$valid ready, $invalid with problems';
  }

  @override
  String cmpCsvIgnored(String columns) {
    return 'Ignored columns: $columns';
  }

  @override
  String cmpCsvUpdateExisting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Update $count products with the same SKU',
      one: 'Update 1 product with the same SKU',
    );
    return '$_temp0';
  }

  @override
  String get cmpCsvUpdateNote =>
      'Off: rows with an SKU already in the catalog are skipped. Photos are kept either way.';

  @override
  String cmpCsvRow(int line) {
    return 'Line $line';
  }

  @override
  String cmpCsvExisting(int line) {
    return 'Line $line, SKU already in the catalog';
  }

  @override
  String cmpCsvAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count products',
      one: 'Add 1 product',
      zero: 'Nothing to add',
    );
    return '$_temp0';
  }

  @override
  String get cmpCsvPhotosLater =>
      'Add photos afterwards from each product. Image links in the file are never downloaded.';

  @override
  String get cmpMissingPhoto => 'a photo';

  @override
  String get cmpMissingPrice => 'a price';

  @override
  String get cmpMissingDiscount => 'a promotional price or text';

  @override
  String get cmpPlanTitle => 'Review before generating';

  @override
  String cmpPlanCounts(int products, int packs, int sizes) {
    String _temp0 = intl.Intl.pluralLogic(
      products,
      locale: localeName,
      other: '$products products',
      one: '1 product',
    );
    String _temp1 = intl.Intl.pluralLogic(
      packs,
      locale: localeName,
      other: '$packs packs',
      one: '1 pack',
    );
    String _temp2 = intl.Intl.pluralLogic(
      sizes,
      locale: localeName,
      other: '$sizes sizes',
      one: '1 size',
    );
    return '$_temp0 with photos, $_temp1, $_temp2';
  }

  @override
  String cmpPlanNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs to make',
      one: '1 design to make',
      zero: 'No new designs',
    );
    return '$_temp0';
  }

  @override
  String cmpPlanExisting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs already exist and are kept',
      one: '1 design already exists and is kept',
    );
    return '$_temp0';
  }

  @override
  String cmpPlanStorage(String size) {
    return 'About $size of storage';
  }

  @override
  String cmpPlanFree(String size) {
    return '$size free on this device';
  }

  @override
  String get cmpPlanOneAtATime =>
      'Designs are made one at a time while this screen is open. If the app closes, finished designs are kept and you can resume.';

  @override
  String cmpPlanLarge(int count) {
    return 'This is more than $count designs, so you’ll be asked to confirm.';
  }

  @override
  String cmpPlanOverLimit(int max) {
    return 'A campaign holds up to $max designs. Choose fewer products, packs or sizes.';
  }

  @override
  String get cmpPlanNoSpace =>
      'There isn’t enough free storage. Free some space, then review again.';

  @override
  String cmpPlanBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count combinations are skipped',
      one: '1 combination is skipped',
    );
    return '$_temp0';
  }

  @override
  String cmpPlanNeeds(String fields) {
    return 'Needs $fields';
  }

  @override
  String cmpGenerateAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Generate $count designs',
      one: 'Generate 1 design',
      zero: 'Nothing to generate',
    );
    return '$_temp0';
  }

  @override
  String cmpLargeTitle(int count) {
    return 'Generate $count designs?';
  }

  @override
  String get cmpLargeBody =>
      'This can take several minutes and uses storage for each design. Keep the screen open; you can pause between designs.';

  @override
  String get cmpProgressTitle => 'Generating designs';

  @override
  String cmpProgressCount(int done, int total) {
    return '$done of $total';
  }

  @override
  String cmpProgressNow(String product, String format, String pack) {
    return 'Now: $product, $format, $pack';
  }

  @override
  String cmpProgressFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs failed',
      one: '1 design failed',
    );
    return '$_temp0';
  }

  @override
  String get cmpProgressStayNote =>
      'Keep this screen open. Pausing or leaving stops after the current design.';

  @override
  String get cmpProgressPaused => 'Paused. Finished designs are saved.';

  @override
  String get cmpProgressCancelled =>
      'Stopped. Finished designs are saved; the rest are still queued.';

  @override
  String get cmpProgressStorage =>
      'Stopped because the campaign couldn’t be saved. Free some storage, then resume.';

  @override
  String cmpProgressDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs are ready to review',
      one: '1 design is ready to review',
    );
    return '$_temp0';
  }

  @override
  String get cmpPauseAction => 'Pause';

  @override
  String get cmpCancelRunAction => 'Stop';

  @override
  String get cmpResumeAction => 'Resume';

  @override
  String cmpRetryFailedAction(int count) {
    return 'Retry $count failed';
  }

  @override
  String get cmpSkipFailedAction => 'Skip failed';

  @override
  String get cmpSeeResults => 'See results';

  @override
  String get cmpStatusDraft => 'Queued';

  @override
  String get cmpStatusGenerated => 'Generated';

  @override
  String get cmpStatusEdited => 'Edited';

  @override
  String get cmpStatusExported => 'Exported';

  @override
  String get cmpStatusFailedItem => 'Failed';

  @override
  String cmpReplaceEditedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Replace $count edited designs?',
      one: 'Replace 1 edited design?',
    );
    return '$_temp0';
  }

  @override
  String get cmpReplaceEditedBody =>
      'Your changes to these designs will be lost. To keep them, make a copy first from the design preview.';

  @override
  String get cmpReplaceAction => 'Replace';

  @override
  String cmpRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count designs?',
      one: 'Remove 1 design?',
    );
    return '$_temp0';
  }

  @override
  String get cmpRemoveBody =>
      'Designs you haven’t edited are deleted. Edited designs stay in Projects.';

  @override
  String get cmpRemoveAction => 'Remove';

  @override
  String cmpRemoveKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count edited designs were kept in Projects',
      one: '1 edited design was kept in Projects',
    );
    return '$_temp0';
  }

  @override
  String get cmpResultsEmptyTitle => 'No designs yet';

  @override
  String get cmpResultsEmptyBody =>
      'Finish the setup steps, then review and generate.';

  @override
  String cmpQueuedNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs are waiting to be generated',
      one: '1 design is waiting to be generated',
    );
    return '$_temp0';
  }

  @override
  String get cmpFilterStatus => 'Status';

  @override
  String get cmpFilterFormat => 'Size';

  @override
  String get cmpFilterPack => 'Pack';

  @override
  String get cmpFilterProduct => 'Product';

  @override
  String get cmpListView => 'Show as list';

  @override
  String get cmpGridView => 'Show as grid';

  @override
  String get cmpClearSelection => 'Clear';

  @override
  String get cmpRegenerateAction => 'Regenerate';

  @override
  String cmpExportSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count designs',
      one: 'Export 1 design',
    );
    return '$_temp0';
  }

  @override
  String cmpExportAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export all $count designs',
      one: 'Export 1 design',
      zero: 'Nothing to export yet',
    );
    return '$_temp0';
  }

  @override
  String get cmpTextFit => 'text reduced';

  @override
  String get cmpTextFitNote =>
      'Some text is long for its space. It was made smaller and may still need a check in the editor.';

  @override
  String cmpFailedCode(String code) {
    return 'Last attempt failed ($code).';
  }

  @override
  String get cmpEditDesign => 'Edit in Social Studio';

  @override
  String get cmpMakeCopy => 'Make an independent copy';

  @override
  String get cmpCopyMade => 'Copy saved in Projects';

  @override
  String get cmpEditNote =>
      'Edits are saved to this design. Regenerating asks first before replacing an edited design.';

  @override
  String cmpExportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count designs',
      one: 'Export 1 design',
    );
    return '$_temp0';
  }

  @override
  String get cmpPngNote => 'PNG keeps transparency and full detail.';

  @override
  String get cmpJpegNote =>
      'JPEG files are smaller. Transparent areas get the background below.';

  @override
  String get cmpJpegBackground => 'Background for transparent areas';

  @override
  String get cmpWhite => 'White';

  @override
  String get cmpBlack => 'Black';

  @override
  String get cmpBrandColor => 'Brand color';

  @override
  String cmpQuality(int value) {
    return 'Quality $value';
  }

  @override
  String get cmpZipToggle => 'Also make a ZIP';

  @override
  String get cmpZipNote => 'One file with a folder per size, for sharing';

  @override
  String get cmpExportSizeNote =>
      'Each design exports at its own size from the original photos, one at a time.';

  @override
  String cmpExportStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count designs',
      one: 'Export 1 design',
    );
    return '$_temp0';
  }

  @override
  String get cmpErrorMemory => 'Not enough memory for a design at this size';

  @override
  String get cmpErrorStorage => 'Not enough free storage';

  @override
  String get cmpErrorUnsupported =>
      'This format isn’t available on this device';

  @override
  String get cmpErrorMissing => 'A design or its photo is missing';

  @override
  String get cmpErrorExport => 'The file couldn’t be written';

  @override
  String get cmpShareUnavailable => 'Sharing isn’t available here.';

  @override
  String get cmpExportingTitle => 'Exporting';

  @override
  String get cmpExportSummary => 'Export summary';

  @override
  String get cmpZipping => 'Making the ZIP…';

  @override
  String cmpExportDone(int done, int total) {
    return '$done of $total exported';
  }

  @override
  String cmpExportBytes(String size) {
    return '$size in total';
  }

  @override
  String get cmpExportCancelled =>
      'Stopped. Files finished before stopping are kept.';

  @override
  String cmpExportFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count designs weren’t exported:',
      one: '1 design wasn’t exported:',
    );
    return '$_temp0';
  }

  @override
  String cmpZipReady(String size) {
    return 'ZIP ready, $size';
  }

  @override
  String get cmpZipFailed =>
      'The ZIP couldn’t be made. The separate files are ready.';

  @override
  String cmpSaveGallery(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $count images to gallery',
      one: 'Save 1 image to gallery',
    );
    return '$_temp0';
  }

  @override
  String cmpGallerySaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saved $count images to Pictures/Lumora',
      one: 'Saved 1 image to Pictures/Lumora',
    );
    return '$_temp0';
  }

  @override
  String cmpGalleryPartial(int saved, int failed) {
    return 'Saved $saved; $failed couldn’t be saved. Try again for the rest.';
  }

  @override
  String get cmpShareZip => 'Share ZIP';

  @override
  String get cmpShareOne => 'Share';

  @override
  String get cmpShareNote =>
      'Lumora opens the share sheet; it doesn’t post anything for you.';

  @override
  String get vidStartAction => 'Edit a video';

  @override
  String get vidEarlyAccessBody =>
      'Import a video from this device, trim and arrange clips, then export an MP4. Everything runs offline. Color, music, titles and speed aren’t included yet.';

  @override
  String get vidImportTitle => 'Choose a video';

  @override
  String vidImportIntro(String size, int minutes) {
    return 'Up to $size and $minutes minutes. Lumora copies the video into its private storage, so the original is never changed.';
  }

  @override
  String get vidImportGallery => 'Video gallery';

  @override
  String get vidImportGalleryBody =>
      'Android’s picker shares only the video you choose.';

  @override
  String get vidImportPrivacyBody =>
      'No storage permission is needed and nothing is uploaded. Deleting the project deletes the copy; your gallery stays as it is.';

  @override
  String get vidCopying => 'Copying video…';

  @override
  String vidCopyingOf(String copied, String total) {
    return 'Copied $copied of $total';
  }

  @override
  String vidCopied(String copied) {
    return 'Copied $copied';
  }

  @override
  String get vidInspecting => 'Reading the video…';

  @override
  String get vidChooseAnother => 'Choose another video';

  @override
  String get vidReviewTitle => 'Check the video';

  @override
  String get vidCreateProject => 'Start editing';

  @override
  String get vidAddThisClip => 'Add to timeline';

  @override
  String vidFrameLabel(String name) {
    return 'Frame from $name';
  }

  @override
  String get vidInfoDuration => 'Duration';

  @override
  String get vidInfoSize => 'Frame size';

  @override
  String get vidInfoFps => 'Frame rate';

  @override
  String vidInfoFpsValue(String fps) {
    return '$fps fps';
  }

  @override
  String get vidInfoVideo => 'Video format';

  @override
  String get vidInfoAudio => 'Sound';

  @override
  String vidInfoAudioValue(String codec, String channels, String rate) {
    return '$codec, $channels ch, $rate kHz';
  }

  @override
  String get vidInfoNoAudio => 'No sound';

  @override
  String vidInfoAudioUnsupported(String codec) {
    return 'This device can’t decode the sound ($codec). The clip will be silent.';
  }

  @override
  String get vidInfoColor => 'Color range';

  @override
  String get vidInfoHdr => 'HDR. Exports are converted to standard range.';

  @override
  String get vidInfoSdr => 'Standard';

  @override
  String get vidInfoFileSize => 'File size';

  @override
  String get vidUnknown => 'Unknown';

  @override
  String get vidErrorUnreadableTitle => 'This file can’t be read';

  @override
  String get vidErrorUnreadableBody =>
      'It may be damaged or incomplete. Try playing it in your gallery first.';

  @override
  String get vidErrorNoVideoTitle => 'There’s no video in this file';

  @override
  String get vidErrorNoVideoBody => 'Choose a file with a picture track.';

  @override
  String get vidErrorProtectedTitle => 'This video is copy-protected';

  @override
  String get vidErrorProtectedBody => 'Protected videos can’t be edited.';

  @override
  String get vidErrorCodecTitle => 'This device can’t play this video';

  @override
  String get vidErrorCodecBody =>
      'It has no decoder for this format or size. MP4 with H.264 works on most devices.';

  @override
  String get vidErrorHdrTitle => 'HDR needs Android 10';

  @override
  String get vidErrorHdrBody =>
      'This Android version can’t convert HDR for export. Record or save the video in standard range.';

  @override
  String get vidErrorShortTitle => 'This video is too short';

  @override
  String get vidErrorShortBody => 'A clip needs at least 0.1 seconds.';

  @override
  String get vidErrorLongTitle => 'This video is too long';

  @override
  String vidErrorLongBody(int minutes) {
    return 'The limit is $minutes minutes. Trim it in another app first.';
  }

  @override
  String get vidErrorFrameTitle => 'This video’s frame is too large';

  @override
  String get vidErrorFrameBody => 'Videos up to 4K are supported.';

  @override
  String get vidErrorFileTitle => 'This file is too large';

  @override
  String vidErrorFileBody(String size) {
    return 'The limit is $size.';
  }

  @override
  String get vidErrorPermissionTitle => 'Android blocked access';

  @override
  String get vidErrorPermissionBody =>
      'Choose the video again to give Lumora access.';

  @override
  String get vidErrorInaccessibleTitle => 'The video isn’t available';

  @override
  String get vidErrorInaccessibleBody =>
      'It may have been moved, deleted, or stored only in the cloud.';

  @override
  String get vidErrorStorageTitle => 'Not enough free space';

  @override
  String get vidErrorStorageBody =>
      'Lumora needs room for a copy and keeps 256 MB free. Free up space, then try again.';

  @override
  String get vidErrorInterruptedTitle => 'Copying was interrupted';

  @override
  String get vidErrorInterruptedBody => 'Nothing was saved. Try again.';

  @override
  String get vidErrorPickerTitle => 'The picker didn’t open';

  @override
  String get vidErrorPickerBody => 'Try the other source.';

  @override
  String get vidErrorFailedTitle => 'The video couldn’t be opened';

  @override
  String get vidErrorFailedBody => 'Your original is unchanged. Try again.';

  @override
  String get vidPlay => 'Play';

  @override
  String get vidPause => 'Pause';

  @override
  String vidTimeOf(String time, String total) {
    return '$time of $total';
  }

  @override
  String get vidPlayhead => 'Playhead';

  @override
  String get vidZoomIn => 'Zoom in timeline';

  @override
  String get vidZoomOut => 'Zoom out timeline';

  @override
  String vidClipLabel(int number, int count, String name, String length) {
    return 'Clip $number of $count, $name, $length';
  }

  @override
  String get vidMutedLabel => 'muted';

  @override
  String get vidStartHandle => 'Clip start';

  @override
  String get vidEndHandle => 'Clip end';

  @override
  String get vidToolAdd => 'Add clip';

  @override
  String get vidToolSplit => 'Split';

  @override
  String get vidToolTrim => 'Trim';

  @override
  String get vidToolFrame => 'Crop';

  @override
  String get vidToolVolume => 'Volume';

  @override
  String get vidToolCanvas => 'Format';

  @override
  String get vidToolDuplicate => 'Duplicate';

  @override
  String get vidToolEarlier => 'Earlier';

  @override
  String get vidToolLater => 'Later';

  @override
  String get vidToolDelete => 'Delete';

  @override
  String get vidSelectClip => 'Select a clip in the timeline to use this tool.';

  @override
  String get vidTrimStart => 'Start in the original';

  @override
  String get vidTrimEnd => 'End in the original';

  @override
  String vidTrimLength(String length) {
    return 'Clip length $length';
  }

  @override
  String get vidTrimNote =>
      'Trimmed footage stays in the project so you can bring it back. It’s left out of exports.';

  @override
  String vidEarlierStep(String label) {
    return '$label: 0.1 seconds earlier';
  }

  @override
  String vidLaterStep(String label) {
    return '$label: 0.1 seconds later';
  }

  @override
  String get vidStartHere => 'Start at playhead';

  @override
  String get vidEndHere => 'End at playhead';

  @override
  String get vidCropShape => 'Crop shape';

  @override
  String get vidCropWhole => 'Whole frame';

  @override
  String get vidCropHint =>
      'Drag the corners on the preview, or use the sliders.';

  @override
  String get vidCropLeft => 'Left edge';

  @override
  String get vidCropTop => 'Top edge';

  @override
  String get vidCropRight => 'Right edge';

  @override
  String get vidCropBottom => 'Bottom edge';

  @override
  String get vidRotate => 'Rotate 90°';

  @override
  String get vidReset => 'Reset';

  @override
  String get vidVolumeLabel => 'Clip volume';

  @override
  String get vidMute => 'Mute clip';

  @override
  String get vidNoAudioNote => 'This clip has no sound.';

  @override
  String get vidVolumeNote =>
      '100% is the recorded level. Lumora doesn’t boost above it.';

  @override
  String get vidAspect => 'Video shape';

  @override
  String get vidAspectOriginal => 'Original';

  @override
  String get vidFit => 'Fit';

  @override
  String get vidFill => 'Fill';

  @override
  String get vidFitNote => 'Fit shows the whole clip on a black background.';

  @override
  String get vidFillNote => 'Fill covers the frame and cuts off the edges.';

  @override
  String get vidPreviewNote =>
      'The preview plays clips one after another, so a short pause can appear between them. The export joins them without it.';

  @override
  String get vidPlayerMissing => 'A video file is missing from this project.';

  @override
  String get vidPlayerDecode =>
      'This device couldn’t play the clip. Close other video apps and try again.';

  @override
  String get vidPlayerFailed => 'The preview stopped. Your edits are safe.';

  @override
  String get vidPreviewLabel => 'Video preview';

  @override
  String vidLimitClips(int count, int minutes) {
    return 'A timeline holds up to $count clips and $minutes minutes.';
  }

  @override
  String vidLimitProject(int count, String size) {
    return 'A project holds up to $count files and $size of video. Clips you deleted still count until you close the project.';
  }

  @override
  String get vidDuplicating => 'Copying project…';

  @override
  String vidDuplicateNoSpace(String size) {
    return 'A copy needs $size and 256 MB of free space besides. Free up space, then try again.';
  }

  @override
  String get vidDuplicateCancelled =>
      'Copying stopped. The original project is unchanged.';

  @override
  String get vidAddFailed =>
      'The clip couldn’t be added. Your project is unchanged.';

  @override
  String get vidCreateFailed =>
      'The project couldn’t be created. Check free space and try again.';

  @override
  String vidClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0';
  }

  @override
  String get vidProjectNote =>
      'Lumora keeps private copies of the videos inside the app. Your gallery is never changed.';

  @override
  String get vidExportTitle => 'Export video';

  @override
  String get vidExportName => 'File name';

  @override
  String get vidExportUntitled => 'Lumora video';

  @override
  String get vidExportSize => 'Resolution';

  @override
  String vidExportSizeValue(int edge, int width, int height) {
    return '${edge}p · $width × $height';
  }

  @override
  String get vidExportEnlarges =>
      'At this size, some clips are shown larger than recorded and look softer.';

  @override
  String get vidExportFps => 'Frame rate';

  @override
  String get vidExportFpsNote =>
      'Rates above the recording aren’t offered. A slower clip keeps its own rate.';

  @override
  String get vidExportQuality => 'Quality';

  @override
  String get vidQualitySmall => 'Smaller file';

  @override
  String get vidQualityStandard => 'Standard';

  @override
  String get vidQualityHigh => 'High';

  @override
  String get vidExportAudio => 'Include sound';

  @override
  String get vidExportNoAudio => 'No clip has sound to export.';

  @override
  String vidExportEstimate(String size, String duration) {
    return 'About $size · $duration · MP4 (H.264, AAC)';
  }

  @override
  String vidExportEstimateSilent(String size, String duration) {
    return 'About $size · $duration · MP4 (H.264, no sound)';
  }

  @override
  String get vidExportUnsupported =>
      'This device can’t encode these settings. Choose a smaller resolution or a lower frame rate.';

  @override
  String get vidExportStart => 'Export video';

  @override
  String get vidExporting => 'Exporting…';

  @override
  String get vidExportStarting => 'Preparing…';

  @override
  String get vidExportChecking => 'Checking the finished file…';

  @override
  String get vidExportCancelling => 'Stopping…';

  @override
  String get vidExportKeepOpen =>
      'Keep Lumora open. If Android closes the app, the export stops and has to be started again.';

  @override
  String get vidExportCancelled => 'Export cancelled. Nothing was saved.';

  @override
  String get vidExportFailedTitle => 'The export didn’t finish';

  @override
  String get vidExportFailMissing =>
      'A video file is missing from this project.';

  @override
  String get vidExportFailStorage =>
      'There isn’t enough free space. Free some up or choose a smaller size.';

  @override
  String get vidExportFailDecode =>
      'This device couldn’t read one of the clips. Close other video apps and try again.';

  @override
  String get vidExportFailEncode =>
      'The device’s video encoder stopped. Try 720p or a lower frame rate.';

  @override
  String get vidExportFailAudio =>
      'The sound couldn’t be processed. Try exporting without sound.';

  @override
  String get vidExportFailOutput =>
      'The finished file didn’t match your settings, so Lumora deleted it. Try another resolution.';

  @override
  String get vidExportFailHidden =>
      'The finished file still contained trimmed footage, so Lumora deleted it. Please report this.';

  @override
  String get vidExportFailOther => 'Your project is unchanged. Try again.';

  @override
  String get vidExportDoneTitle => 'Your video is ready';

  @override
  String vidExportDoneBody(String seconds) {
    return 'Exported in $seconds s. Trimmed footage and location are not in this file.';
  }

  @override
  String get vidGallerySaved => 'Saved to Movies/Lumora in your gallery';

  @override
  String get vidShareNote =>
      'Lumora opens the share sheet; it doesn’t post anything for you.';

  @override
  String get vidShareFailed => 'The share sheet didn’t open. Try again.';

  @override
  String get vidShareUnavailable => 'Sharing isn’t available on this device.';
}
