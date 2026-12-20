import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Lumora Studio'**
  String get appName;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// No description provided for @languageIntro.
  ///
  /// In en, this message translates to:
  /// **'Use Lumora in the language you prefer. You can change it anytime in Settings.'**
  String get languageIntro;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @indonesian.
  ///
  /// In en, this message translates to:
  /// **'Bahasa Indonesia'**
  String get indonesian;

  /// No description provided for @nextAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get nextAction;

  /// No description provided for @skipAction.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipAction;

  /// No description provided for @closeAction.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeAction;

  /// No description provided for @backAction.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backAction;

  /// No description provided for @startCreating.
  ///
  /// In en, this message translates to:
  /// **'Start creating'**
  String get startCreating;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your creativity. Your rules.'**
  String get welcomeTitle;

  /// No description provided for @welcomeIntro.
  ///
  /// In en, this message translates to:
  /// **'Discover an offline creative workspace for photography, design, video, and sound. Editing tools and presets are in development.'**
  String get welcomeIntro;

  /// No description provided for @welcomePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Get started as a guest, without an account.'**
  String get welcomePrivacy;

  /// No description provided for @languageSetting.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSetting;

  /// No description provided for @onboardingPresetTitle.
  ///
  /// In en, this message translates to:
  /// **'Find your starting point'**
  String get onboardingPresetTitle;

  /// No description provided for @onboardingPresetBody.
  ///
  /// In en, this message translates to:
  /// **'Curated presets are planned to give you a starting point for color, tone, and style. You’ll be able to preview a look and adjust it to suit your work.'**
  String get onboardingPresetBody;

  /// No description provided for @onboardingWorkflowTitle.
  ///
  /// In en, this message translates to:
  /// **'From import to export'**
  String get onboardingWorkflowTitle;

  /// No description provided for @onboardingWorkflowBody.
  ///
  /// In en, this message translates to:
  /// **'Here’s how editing will work once the creative tools are available.'**
  String get onboardingWorkflowBody;

  /// No description provided for @workflowImport.
  ///
  /// In en, this message translates to:
  /// **'Import media'**
  String get workflowImport;

  /// No description provided for @workflowPreset.
  ///
  /// In en, this message translates to:
  /// **'Choose a preset'**
  String get workflowPreset;

  /// No description provided for @workflowAdjust.
  ///
  /// In en, this message translates to:
  /// **'Preview and adjust'**
  String get workflowAdjust;

  /// No description provided for @workflowExport.
  ///
  /// In en, this message translates to:
  /// **'Export and share'**
  String get workflowExport;

  /// No description provided for @onboardingPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Create on your terms'**
  String get onboardingPrivacyTitle;

  /// No description provided for @onboardingPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Browse as a guest, even offline. The planned editing tools are designed to process media on your device without requiring cloud processing.'**
  String get onboardingPrivacyBody;

  /// No description provided for @permissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Media access'**
  String get permissionTitle;

  /// No description provided for @permissionBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora asks for nothing up front. When you import, Android\'s picker shares only the photo you choose.'**
  String get permissionBody;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @loadingPreferences.
  ///
  /// In en, this message translates to:
  /// **'Opening your workspace…'**
  String get loadingPreferences;

  /// No description provided for @startupErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your preferences couldn’t be loaded'**
  String get startupErrorTitle;

  /// No description provided for @startupErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Try again or open the guest workspace with default settings for this session. Your saved preferences will stay on this device.'**
  String get startupErrorBody;

  /// No description provided for @retryAction.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryAction;

  /// No description provided for @recoveryAction.
  ///
  /// In en, this message translates to:
  /// **'Continue for this session'**
  String get recoveryAction;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your changes. Try the action again.'**
  String get saveError;

  /// No description provided for @recoverySession.
  ///
  /// In en, this message translates to:
  /// **'Changes in this session won’t be saved.'**
  String get recoverySession;

  /// No description provided for @workspaceNav.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspaceNav;

  /// No description provided for @studiosNav.
  ///
  /// In en, this message translates to:
  /// **'Studios'**
  String get studiosNav;

  /// No description provided for @settingsNav.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsNav;

  /// No description provided for @workspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Your creative workspace'**
  String get workspaceTitle;

  /// No description provided for @workspaceIntro.
  ///
  /// In en, this message translates to:
  /// **'Discover specialized studios for photography, design, video, and sound.'**
  String get workspaceIntro;

  /// No description provided for @exploreStudios.
  ///
  /// In en, this message translates to:
  /// **'Explore studios'**
  String get exploreStudios;

  /// No description provided for @guestWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Guest workspace'**
  String get guestWorkspace;

  /// No description provided for @guestWorkspaceInfo.
  ///
  /// In en, this message translates to:
  /// **'Browse the studio directory offline, without an account.'**
  String get guestWorkspaceInfo;

  /// No description provided for @guestProfile.
  ///
  /// In en, this message translates to:
  /// **'Guest profile'**
  String get guestProfile;

  /// No description provided for @guestProfileInfo.
  ///
  /// In en, this message translates to:
  /// **'You’re using Lumora on this device as a guest.'**
  String get guestProfileInfo;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @matchDevice.
  ///
  /// In en, this message translates to:
  /// **'Match device'**
  String get matchDevice;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkMode;

  /// No description provided for @privacySection.
  ///
  /// In en, this message translates to:
  /// **'Privacy and permissions'**
  String get privacySection;

  /// No description provided for @profilePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your guest preferences are stored on this device. This workspace can be used offline.'**
  String get profilePrivacy;

  /// No description provided for @replayOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Replay onboarding'**
  String get replayOnboarding;

  /// No description provided for @openSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get openSourceLicenses;

  /// No description provided for @applicationInfo.
  ///
  /// In en, this message translates to:
  /// **'About Lumora Studio'**
  String get applicationInfo;

  /// No description provided for @applicationDescription.
  ///
  /// In en, this message translates to:
  /// **'An offline creative workspace with a directory of planned studios.'**
  String get applicationDescription;

  /// No description provided for @creativeStudios.
  ///
  /// In en, this message translates to:
  /// **'Creative studios'**
  String get creativeStudios;

  /// No description provided for @creativeStudiosIntro.
  ///
  /// In en, this message translates to:
  /// **'Browse the tools planned for Lumora Studio.'**
  String get creativeStudiosIntro;

  /// No description provided for @searchStudios.
  ///
  /// In en, this message translates to:
  /// **'Search studios'**
  String get searchStudios;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @resetSearch.
  ///
  /// In en, this message translates to:
  /// **'Reset search'**
  String get resetSearch;

  /// No description provided for @noStudios.
  ///
  /// In en, this message translates to:
  /// **'No studios found'**
  String get noStudios;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Try a studio name or a topic such as photography.'**
  String get searchHint;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @inDevelopment.
  ///
  /// In en, this message translates to:
  /// **'In development'**
  String get inDevelopment;

  /// No description provided for @exportAction.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportAction;

  /// No description provided for @comparisonLabel.
  ///
  /// In en, this message translates to:
  /// **'Before and after preview'**
  String get comparisonLabel;

  /// No description provided for @revealOriginal.
  ///
  /// In en, this message translates to:
  /// **'Reveal original'**
  String get revealOriginal;

  /// No description provided for @sliderValue.
  ///
  /// In en, this message translates to:
  /// **'{label}, {value}'**
  String sliderValue(Object label, Object value);

  /// No description provided for @photoName.
  ///
  /// In en, this message translates to:
  /// **'Photo Studio'**
  String get photoName;

  /// No description provided for @photoDescription.
  ///
  /// In en, this message translates to:
  /// **'Color, light, and detail for everyday photography.'**
  String get photoDescription;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product Studio'**
  String get productName;

  /// No description provided for @productDescription.
  ///
  /// In en, this message translates to:
  /// **'Clean product imagery for catalogs and storefronts.'**
  String get productDescription;

  /// No description provided for @socialName.
  ///
  /// In en, this message translates to:
  /// **'Social Media Studio'**
  String get socialName;

  /// No description provided for @socialDescription.
  ///
  /// In en, this message translates to:
  /// **'Layouts for posts, stories, and covers.'**
  String get socialDescription;

  /// No description provided for @campaignName.
  ///
  /// In en, this message translates to:
  /// **'Campaign Studio'**
  String get campaignName;

  /// No description provided for @campaignDescription.
  ///
  /// In en, this message translates to:
  /// **'Coordinated creative assets in multiple sizes.'**
  String get campaignDescription;

  /// No description provided for @videoName.
  ///
  /// In en, this message translates to:
  /// **'Video Studio'**
  String get videoName;

  /// No description provided for @videoDescription.
  ///
  /// In en, this message translates to:
  /// **'Trim, arrange, and export video clips.'**
  String get videoDescription;

  /// No description provided for @audioName.
  ///
  /// In en, this message translates to:
  /// **'Audio Studio'**
  String get audioName;

  /// No description provided for @audioDescription.
  ///
  /// In en, this message translates to:
  /// **'Clean up and shape recorded sound.'**
  String get audioDescription;

  /// No description provided for @portraitName.
  ///
  /// In en, this message translates to:
  /// **'Portrait Studio'**
  String get portraitName;

  /// No description provided for @portraitDescription.
  ///
  /// In en, this message translates to:
  /// **'Refine portraits and create profile photography.'**
  String get portraitDescription;

  /// No description provided for @interiorName.
  ///
  /// In en, this message translates to:
  /// **'Interior Studio'**
  String get interiorName;

  /// No description provided for @interiorDescription.
  ///
  /// In en, this message translates to:
  /// **'Balance light and color in photographs of spaces.'**
  String get interiorDescription;

  /// No description provided for @foodName.
  ///
  /// In en, this message translates to:
  /// **'Food Studio'**
  String get foodName;

  /// No description provided for @foodDescription.
  ///
  /// In en, this message translates to:
  /// **'Food photography and menu layouts.'**
  String get foodDescription;

  /// No description provided for @automotiveName.
  ///
  /// In en, this message translates to:
  /// **'Automotive Studio'**
  String get automotiveName;

  /// No description provided for @automotiveDescription.
  ///
  /// In en, this message translates to:
  /// **'Vehicle photography, listings, and showroom layouts.'**
  String get automotiveDescription;

  /// No description provided for @fashionName.
  ///
  /// In en, this message translates to:
  /// **'Fashion Studio'**
  String get fashionName;

  /// No description provided for @fashionDescription.
  ///
  /// In en, this message translates to:
  /// **'Build lookbooks and present collections.'**
  String get fashionDescription;

  /// No description provided for @brandingName.
  ///
  /// In en, this message translates to:
  /// **'Branding Studio'**
  String get brandingName;

  /// No description provided for @brandingDescription.
  ///
  /// In en, this message translates to:
  /// **'Apply a visual identity to stationery and mockups.'**
  String get brandingDescription;

  /// No description provided for @realEstateName.
  ///
  /// In en, this message translates to:
  /// **'Real Estate Studio'**
  String get realEstateName;

  /// No description provided for @realEstateDescription.
  ///
  /// In en, this message translates to:
  /// **'Prepare property photography and listing brochures.'**
  String get realEstateDescription;

  /// No description provided for @homeNav.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeNav;

  /// No description provided for @projectsNav.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsNav;

  /// No description provided for @profileNav.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileNav;

  /// No description provided for @globalSearch.
  ///
  /// In en, this message translates to:
  /// **'Global search'**
  String get globalSearch;

  /// No description provided for @searchDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Search studios, presets, and collections'**
  String get searchDiscovery;

  /// No description provided for @searchDiscoveryIntro.
  ///
  /// In en, this message translates to:
  /// **'Find a studio, a preset, or an entire collection.'**
  String get searchDiscoveryIntro;

  /// No description provided for @noDiscovery.
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get noDiscovery;

  /// No description provided for @noDiscoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Try a studio name, preset category, or collection title.'**
  String get noDiscoveryBody;

  /// No description provided for @homeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Find your next look.'**
  String get homeHeadline;

  /// No description provided for @homeIntro.
  ///
  /// In en, this message translates to:
  /// **'Explore creative studios and curated preset ideas.'**
  String get homeIntro;

  /// No description provided for @exploreCollection.
  ///
  /// In en, this message translates to:
  /// **'Explore collection'**
  String get exploreCollection;

  /// No description provided for @quickCreate.
  ///
  /// In en, this message translates to:
  /// **'Quick Create'**
  String get quickCreate;

  /// No description provided for @photoShortcut.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoShortcut;

  /// No description provided for @productShortcut.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get productShortcut;

  /// No description provided for @socialShortcut.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get socialShortcut;

  /// No description provided for @videoShortcut.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoShortcut;

  /// No description provided for @discoverStudios.
  ///
  /// In en, this message translates to:
  /// **'Discover Studios'**
  String get discoverStudios;

  /// No description provided for @presetExplorer.
  ///
  /// In en, this message translates to:
  /// **'Preset Explorer'**
  String get presetExplorer;

  /// No description provided for @presetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get presetsLabel;

  /// No description provided for @presetCollections.
  ///
  /// In en, this message translates to:
  /// **'Preset Collections'**
  String get presetCollections;

  /// No description provided for @curatedCollections.
  ///
  /// In en, this message translates to:
  /// **'Curated Collections'**
  String get curatedCollections;

  /// No description provided for @browseCollections.
  ///
  /// In en, this message translates to:
  /// **'Browse collections'**
  String get browseCollections;

  /// No description provided for @browsePresets.
  ///
  /// In en, this message translates to:
  /// **'Browse presets'**
  String get browsePresets;

  /// No description provided for @recentProjects.
  ///
  /// In en, this message translates to:
  /// **'Recent Projects'**
  String get recentProjects;

  /// No description provided for @noProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get noProjects;

  /// No description provided for @noProjectsBody.
  ///
  /// In en, this message translates to:
  /// **'Import a photo to start. Your edits are saved here automatically, on this device only.'**
  String get noProjectsBody;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @studioCategoryPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photography'**
  String get studioCategoryPhoto;

  /// No description provided for @studioCategoryBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get studioCategoryBusiness;

  /// No description provided for @studioCategoryDesign.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get studioCategoryDesign;

  /// No description provided for @studioCategoryMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get studioCategoryMedia;

  /// No description provided for @studioCategories.
  ///
  /// In en, this message translates to:
  /// **'Studio categories'**
  String get studioCategories;

  /// No description provided for @presetCategoriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Preset categories'**
  String get presetCategoriesLabel;

  /// No description provided for @studioGuide.
  ///
  /// In en, this message translates to:
  /// **'Planned capabilities'**
  String get studioGuide;

  /// No description provided for @studioMedia.
  ///
  /// In en, this message translates to:
  /// **'Planned media and output'**
  String get studioMedia;

  /// No description provided for @studioInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get studioInput;

  /// No description provided for @studioOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get studioOutput;

  /// No description provided for @studioDisabled.
  ///
  /// In en, this message translates to:
  /// **'Editing tools for this studio are in development. You can browse its related preset collections.'**
  String get studioDisabled;

  /// No description provided for @mediaImage.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get mediaImage;

  /// No description provided for @mediaVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get mediaVideo;

  /// No description provided for @mediaAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get mediaAudio;

  /// No description provided for @mediaText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get mediaText;

  /// No description provided for @mediaVector.
  ///
  /// In en, this message translates to:
  /// **'Vectors'**
  String get mediaVector;

  /// No description provided for @relatedCollections.
  ///
  /// In en, this message translates to:
  /// **'Related collections'**
  String get relatedCollections;

  /// No description provided for @relatedPresets.
  ///
  /// In en, this message translates to:
  /// **'Related presets'**
  String get relatedPresets;

  /// No description provided for @illustrativePreview.
  ///
  /// In en, this message translates to:
  /// **'Illustrative preview'**
  String get illustrativePreview;

  /// No description provided for @presetDisabled.
  ///
  /// In en, this message translates to:
  /// **'The processing engine is in development. This photograph illustrates the intended mood.'**
  String get presetDisabled;

  /// No description provided for @studioIllustration.
  ///
  /// In en, this message translates to:
  /// **'Illustrative studio imagery'**
  String get studioIllustration;

  /// No description provided for @applyPreset.
  ///
  /// In en, this message translates to:
  /// **'Apply preset'**
  String get applyPreset;

  /// No description provided for @compatibleStudio.
  ///
  /// In en, this message translates to:
  /// **'Compatible studio'**
  String get compatibleStudio;

  /// No description provided for @searchPresets.
  ///
  /// In en, this message translates to:
  /// **'Search presets'**
  String get searchPresets;

  /// No description provided for @emptyPresets.
  ///
  /// In en, this message translates to:
  /// **'No presets found'**
  String get emptyPresets;

  /// No description provided for @emptyPresetsBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or category.'**
  String get emptyPresetsBody;

  /// No description provided for @presetCatalogIntro.
  ///
  /// In en, this message translates to:
  /// **'Browse illustrative looks for tools currently in development.'**
  String get presetCatalogIntro;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Save to favorites'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @emptyFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get emptyFavorites;

  /// No description provided for @emptyFavoritesBody.
  ///
  /// In en, this message translates to:
  /// **'Save a preset to return to it here.'**
  String get emptyFavoritesBody;

  /// No description provided for @favoriteSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update favorites. Try again.'**
  String get favoriteSaveError;

  /// No description provided for @artGlacier.
  ///
  /// In en, this message translates to:
  /// **'Snowy mountains above a glacial river'**
  String get artGlacier;

  /// No description provided for @artFilm.
  ///
  /// In en, this message translates to:
  /// **'City street in warm film tones'**
  String get artFilm;

  /// No description provided for @artSunset.
  ///
  /// In en, this message translates to:
  /// **'Mediterranean terrace in golden light'**
  String get artSunset;

  /// No description provided for @artCafe.
  ///
  /// In en, this message translates to:
  /// **'Café table in cream and peach tones'**
  String get artCafe;

  /// No description provided for @artNight.
  ///
  /// In en, this message translates to:
  /// **'Wet city street at night'**
  String get artNight;

  /// No description provided for @artMeadow.
  ///
  /// In en, this message translates to:
  /// **'Misty meadow and still pool'**
  String get artMeadow;

  /// No description provided for @artPerfume.
  ///
  /// In en, this message translates to:
  /// **'Amber perfume bottle on limestone'**
  String get artPerfume;

  /// No description provided for @artTrain.
  ///
  /// In en, this message translates to:
  /// **'Train rounding a curve between buildings'**
  String get artTrain;

  /// No description provided for @artFlowers.
  ///
  /// In en, this message translates to:
  /// **'Ivory flowers and a wedding ring'**
  String get artFlowers;

  /// No description provided for @artMono.
  ///
  /// In en, this message translates to:
  /// **'Concrete architecture in black and white'**
  String get artMono;

  /// No description provided for @artFood.
  ///
  /// In en, this message translates to:
  /// **'Colorful ingredients on a table'**
  String get artFood;

  /// No description provided for @artCar.
  ///
  /// In en, this message translates to:
  /// **'Graphite car in a concrete garage'**
  String get artCar;

  /// No description provided for @artIce.
  ///
  /// In en, this message translates to:
  /// **'Skier above a blue lake and snowy peaks'**
  String get artIce;

  /// No description provided for @artStudioTable.
  ///
  /// In en, this message translates to:
  /// **'Camera and photographs on a studio table'**
  String get artStudioTable;

  /// No description provided for @categoryCinematic.
  ///
  /// In en, this message translates to:
  /// **'Cinematic'**
  String get categoryCinematic;

  /// No description provided for @categoryGlacierBlue.
  ///
  /// In en, this message translates to:
  /// **'Glacier Blue'**
  String get categoryGlacierBlue;

  /// No description provided for @categoryKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean Aesthetic'**
  String get categoryKorean;

  /// No description provided for @categoryAnalog.
  ///
  /// In en, this message translates to:
  /// **'Analog Film'**
  String get categoryAnalog;

  /// No description provided for @categoryVintage.
  ///
  /// In en, this message translates to:
  /// **'Vintage'**
  String get categoryVintage;

  /// No description provided for @categoryLuxury.
  ///
  /// In en, this message translates to:
  /// **'Luxury'**
  String get categoryLuxury;

  /// No description provided for @categoryMoody.
  ///
  /// In en, this message translates to:
  /// **'Dark and Moody'**
  String get categoryMoody;

  /// No description provided for @categoryNatural.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get categoryNatural;

  /// No description provided for @categoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryTravel;

  /// No description provided for @categoryWedding.
  ///
  /// In en, this message translates to:
  /// **'Wedding'**
  String get categoryWedding;

  /// No description provided for @categoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryFood;

  /// No description provided for @categoryAutomotive.
  ///
  /// In en, this message translates to:
  /// **'Automotive'**
  String get categoryAutomotive;

  /// No description provided for @categoryMonochrome.
  ///
  /// In en, this message translates to:
  /// **'Monochrome'**
  String get categoryMonochrome;

  /// No description provided for @collectionGlacierName.
  ///
  /// In en, this message translates to:
  /// **'Glacier Collection'**
  String get collectionGlacierName;

  /// No description provided for @collectionGlacierDescription.
  ///
  /// In en, this message translates to:
  /// **'Cool lake blues, crisp daylight, and clear winter skies.'**
  String get collectionGlacierDescription;

  /// No description provided for @presetGlacialLightName.
  ///
  /// In en, this message translates to:
  /// **'Glacial Light'**
  String get presetGlacialLightName;

  /// No description provided for @presetGlacialLightDescription.
  ///
  /// In en, this message translates to:
  /// **'A crisp winter direction with cool water and clean highlights.'**
  String get presetGlacialLightDescription;

  /// No description provided for @presetAlpineAirName.
  ///
  /// In en, this message translates to:
  /// **'Alpine Air'**
  String get presetAlpineAirName;

  /// No description provided for @presetAlpineAirDescription.
  ///
  /// In en, this message translates to:
  /// **'A bright, open look for landscapes and places.'**
  String get presetAlpineAirDescription;

  /// No description provided for @collectionGoldenHourName.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour'**
  String get collectionGoldenHourName;

  /// No description provided for @collectionGoldenHourDescription.
  ///
  /// In en, this message translates to:
  /// **'Amber light for outdoor stories and late afternoons.'**
  String get collectionGoldenHourDescription;

  /// No description provided for @presetAmberTerraceName.
  ///
  /// In en, this message translates to:
  /// **'Amber Terrace'**
  String get presetAmberTerraceName;

  /// No description provided for @presetAmberTerraceDescription.
  ///
  /// In en, this message translates to:
  /// **'Late sun, warm skin tones, and soft shade.'**
  String get presetAmberTerraceDescription;

  /// No description provided for @presetLastSunName.
  ///
  /// In en, this message translates to:
  /// **'Last Sun'**
  String get presetLastSunName;

  /// No description provided for @presetLastSunDescription.
  ///
  /// In en, this message translates to:
  /// **'Soft amber light and muted, earthy color.'**
  String get presetLastSunDescription;

  /// No description provided for @collectionAnalogStoriesName.
  ///
  /// In en, this message translates to:
  /// **'Analog Stories'**
  String get collectionAnalogStoriesName;

  /// No description provided for @collectionAnalogStoriesDescription.
  ///
  /// In en, this message translates to:
  /// **'Tactile grain and the warmth of everyday film.'**
  String get collectionAnalogStoriesDescription;

  /// No description provided for @presetContactPrintName.
  ///
  /// In en, this message translates to:
  /// **'Contact Print'**
  String get presetContactPrintName;

  /// No description provided for @presetContactPrintDescription.
  ///
  /// In en, this message translates to:
  /// **'Fine grain and warm midtones inspired by film prints.'**
  String get presetContactPrintDescription;

  /// No description provided for @presetPaperFadeName.
  ///
  /// In en, this message translates to:
  /// **'Paper Fade'**
  String get presetPaperFadeName;

  /// No description provided for @presetPaperFadeDescription.
  ///
  /// In en, this message translates to:
  /// **'Faded blacks and a nostalgic print finish.'**
  String get presetPaperFadeDescription;

  /// No description provided for @collectionSoftSeoulName.
  ///
  /// In en, this message translates to:
  /// **'Soft Seoul'**
  String get collectionSoftSeoulName;

  /// No description provided for @collectionSoftSeoulDescription.
  ///
  /// In en, this message translates to:
  /// **'Creamy light and pastel restraint for quiet moments.'**
  String get collectionSoftSeoulDescription;

  /// No description provided for @presetLinenLightName.
  ///
  /// In en, this message translates to:
  /// **'Linen Light'**
  String get presetLinenLightName;

  /// No description provided for @presetLinenLightDescription.
  ///
  /// In en, this message translates to:
  /// **'Soft cream tones for calm lifestyle imagery.'**
  String get presetLinenLightDescription;

  /// No description provided for @presetPeachMilkName.
  ///
  /// In en, this message translates to:
  /// **'Peach Milk'**
  String get presetPeachMilkName;

  /// No description provided for @presetPeachMilkDescription.
  ///
  /// In en, this message translates to:
  /// **'Gentle peach highlights and low contrast.'**
  String get presetPeachMilkDescription;

  /// No description provided for @collectionAfterDarkName.
  ///
  /// In en, this message translates to:
  /// **'After Dark'**
  String get collectionAfterDarkName;

  /// No description provided for @collectionAfterDarkDescription.
  ///
  /// In en, this message translates to:
  /// **'Night scenes with reflections and deep shadows.'**
  String get collectionAfterDarkDescription;

  /// No description provided for @presetNeonRainName.
  ///
  /// In en, this message translates to:
  /// **'Neon Rain'**
  String get presetNeonRainName;

  /// No description provided for @presetNeonRainDescription.
  ///
  /// In en, this message translates to:
  /// **'Wet reflections and subdued night color.'**
  String get presetNeonRainDescription;

  /// No description provided for @presetNightDialogueName.
  ///
  /// In en, this message translates to:
  /// **'Night Dialogue'**
  String get presetNightDialogueName;

  /// No description provided for @presetNightDialogueDescription.
  ///
  /// In en, this message translates to:
  /// **'A planned tone for intimate, close-miked voice recordings.'**
  String get presetNightDialogueDescription;

  /// No description provided for @collectionNaturalEssentialsName.
  ///
  /// In en, this message translates to:
  /// **'Natural Essentials'**
  String get collectionNaturalEssentialsName;

  /// No description provided for @collectionNaturalEssentialsDescription.
  ///
  /// In en, this message translates to:
  /// **'True-to-life color and soft daylight.'**
  String get collectionNaturalEssentialsDescription;

  /// No description provided for @presetSoftMeadowName.
  ///
  /// In en, this message translates to:
  /// **'Soft Meadow'**
  String get presetSoftMeadowName;

  /// No description provided for @presetSoftMeadowDescription.
  ///
  /// In en, this message translates to:
  /// **'Gentle greens and natural daylight.'**
  String get presetSoftMeadowDescription;

  /// No description provided for @presetDaylightBalanceName.
  ///
  /// In en, this message translates to:
  /// **'Daylight Balance'**
  String get presetDaylightBalanceName;

  /// No description provided for @presetDaylightBalanceDescription.
  ///
  /// In en, this message translates to:
  /// **'Balanced highlights and neutral whites.'**
  String get presetDaylightBalanceDescription;

  /// No description provided for @collectionLuxuryEditorialName.
  ///
  /// In en, this message translates to:
  /// **'Luxury Editorial'**
  String get collectionLuxuryEditorialName;

  /// No description provided for @collectionLuxuryEditorialDescription.
  ///
  /// In en, this message translates to:
  /// **'Quiet tones and deliberate shadows for products and brands.'**
  String get collectionLuxuryEditorialDescription;

  /// No description provided for @presetAmberGlassName.
  ///
  /// In en, this message translates to:
  /// **'Amber Glass'**
  String get presetAmberGlassName;

  /// No description provided for @presetAmberGlassDescription.
  ///
  /// In en, this message translates to:
  /// **'Warm highlights and rich brown shadow.'**
  String get presetAmberGlassDescription;

  /// No description provided for @presetStoneAndLightName.
  ///
  /// In en, this message translates to:
  /// **'Stone & Light'**
  String get presetStoneAndLightName;

  /// No description provided for @presetStoneAndLightDescription.
  ///
  /// In en, this message translates to:
  /// **'Warm neutrals and crisp directional shadows.'**
  String get presetStoneAndLightDescription;

  /// No description provided for @collectionUrbanCinemaName.
  ///
  /// In en, this message translates to:
  /// **'Urban Cinema'**
  String get collectionUrbanCinemaName;

  /// No description provided for @collectionUrbanCinemaDescription.
  ///
  /// In en, this message translates to:
  /// **'Directed light and grounded color for city stories.'**
  String get collectionUrbanCinemaDescription;

  /// No description provided for @presetCityFrameName.
  ///
  /// In en, this message translates to:
  /// **'City Frame'**
  String get presetCityFrameName;

  /// No description provided for @presetCityFrameDescription.
  ///
  /// In en, this message translates to:
  /// **'Amber daylight against cooler urban shadows.'**
  String get presetCityFrameDescription;

  /// No description provided for @presetBluePlatformName.
  ///
  /// In en, this message translates to:
  /// **'Blue Platform'**
  String get presetBluePlatformName;

  /// No description provided for @presetBluePlatformDescription.
  ///
  /// In en, this message translates to:
  /// **'A subdued cool palette for city campaigns.'**
  String get presetBluePlatformDescription;

  /// No description provided for @collectionWeddingMemoriesName.
  ///
  /// In en, this message translates to:
  /// **'Wedding Memories'**
  String get collectionWeddingMemoriesName;

  /// No description provided for @collectionWeddingMemoriesDescription.
  ///
  /// In en, this message translates to:
  /// **'Ivory highlights and soft color for celebrations.'**
  String get collectionWeddingMemoriesDescription;

  /// No description provided for @presetIvoryVowsName.
  ///
  /// In en, this message translates to:
  /// **'Ivory Vows'**
  String get presetIvoryVowsName;

  /// No description provided for @presetIvoryVowsDescription.
  ///
  /// In en, this message translates to:
  /// **'Airy detail and subtle warmth for celebrations.'**
  String get presetIvoryVowsDescription;

  /// No description provided for @presetSilkBouquetName.
  ///
  /// In en, this message translates to:
  /// **'Silk Bouquet'**
  String get presetSilkBouquetName;

  /// No description provided for @presetSilkBouquetDescription.
  ///
  /// In en, this message translates to:
  /// **'Soft whites and fine textile detail.'**
  String get presetSilkBouquetDescription;

  /// No description provided for @collectionMonoNoirName.
  ///
  /// In en, this message translates to:
  /// **'Mono Noir'**
  String get collectionMonoNoirName;

  /// No description provided for @collectionMonoNoirDescription.
  ///
  /// In en, this message translates to:
  /// **'Graphic black and white, from concrete to portraiture.'**
  String get collectionMonoNoirDescription;

  /// No description provided for @presetConcreteStudyName.
  ///
  /// In en, this message translates to:
  /// **'Concrete Study'**
  String get presetConcreteStudyName;

  /// No description provided for @presetConcreteStudyDescription.
  ///
  /// In en, this message translates to:
  /// **'Sharp geometric contrast and deep blacks.'**
  String get presetConcreteStudyDescription;

  /// No description provided for @presetSilverGrainName.
  ///
  /// In en, this message translates to:
  /// **'Silver Grain'**
  String get presetSilverGrainName;

  /// No description provided for @presetSilverGrainDescription.
  ///
  /// In en, this message translates to:
  /// **'Fine monochrome texture and softer highlights.'**
  String get presetSilverGrainDescription;

  /// No description provided for @collectionFoodEditorialName.
  ///
  /// In en, this message translates to:
  /// **'Food Editorial'**
  String get collectionFoodEditorialName;

  /// No description provided for @collectionFoodEditorialDescription.
  ///
  /// In en, this message translates to:
  /// **'Honest textures and vivid ingredients in natural light.'**
  String get collectionFoodEditorialDescription;

  /// No description provided for @presetMarketTableName.
  ///
  /// In en, this message translates to:
  /// **'Market Table'**
  String get presetMarketTableName;

  /// No description provided for @presetMarketTableDescription.
  ///
  /// In en, this message translates to:
  /// **'True ingredient color with bright, clean whites.'**
  String get presetMarketTableDescription;

  /// No description provided for @presetHerbAndSaltName.
  ///
  /// In en, this message translates to:
  /// **'Herb & Salt'**
  String get presetHerbAndSaltName;

  /// No description provided for @presetHerbAndSaltDescription.
  ///
  /// In en, this message translates to:
  /// **'Fresh greens and clear texture under soft light.'**
  String get presetHerbAndSaltDescription;

  /// No description provided for @collectionAutomotiveSignatureName.
  ///
  /// In en, this message translates to:
  /// **'Automotive Signature'**
  String get collectionAutomotiveSignatureName;

  /// No description provided for @collectionAutomotiveSignatureDescription.
  ///
  /// In en, this message translates to:
  /// **'Sculpted reflections and restrained color for vehicle imagery.'**
  String get collectionAutomotiveSignatureDescription;

  /// No description provided for @presetGraphiteDriveName.
  ///
  /// In en, this message translates to:
  /// **'Graphite Drive'**
  String get presetGraphiteDriveName;

  /// No description provided for @presetGraphiteDriveDescription.
  ///
  /// In en, this message translates to:
  /// **'Slate reflections and low-key graphite tones.'**
  String get presetGraphiteDriveDescription;

  /// No description provided for @presetShowroomSteelName.
  ///
  /// In en, this message translates to:
  /// **'Showroom Steel'**
  String get presetShowroomSteelName;

  /// No description provided for @presetShowroomSteelDescription.
  ///
  /// In en, this message translates to:
  /// **'Clean edges and restrained metallic highlights.'**
  String get presetShowroomSteelDescription;

  /// No description provided for @photoCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Adjust light and color, refine detail, and preview photo presets before applying them.'**
  String get photoCapabilities;

  /// No description provided for @productCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Prepare clean backgrounds and consistent framing for catalogs and storefronts.'**
  String get productCapabilities;

  /// No description provided for @socialCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Arrange photos and text for posts, stories, and covers in the formats each platform uses.'**
  String get socialCapabilities;

  /// No description provided for @campaignCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Create coordinated assets and reuse layouts across campaign sizes.'**
  String get campaignCapabilities;

  /// No description provided for @videoCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Trim, split and arrange clips, crop and turn them, set their volume, choose a format, and export an MP4.'**
  String get videoCapabilities;

  /// No description provided for @audioCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Clean up recorded sound, shape tone, and balance levels.'**
  String get audioCapabilities;

  /// No description provided for @portraitCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Adjust skin tones, soften distracting shadows, and frame photos for profiles.'**
  String get portraitCapabilities;

  /// No description provided for @interiorCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Balance mixed lighting and preserve material colors in room photography.'**
  String get interiorCapabilities;

  /// No description provided for @foodCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Preserve ingredient color and detail, then prepare imagery for menu layouts.'**
  String get foodCapabilities;

  /// No description provided for @automotiveCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Control reflections and color, then prepare vehicle images for listings.'**
  String get automotiveCapabilities;

  /// No description provided for @fashionCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Assemble lookbooks and keep colors consistent across a collection.'**
  String get fashionCapabilities;

  /// No description provided for @brandingCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Apply a consistent visual identity to stationery and brand mockups.'**
  String get brandingCapabilities;

  /// No description provided for @realEstateCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Balance lighting in property photos and arrange them for listing brochures.'**
  String get realEstateCapabilities;

  /// No description provided for @earlyAccess.
  ///
  /// In en, this message translates to:
  /// **'Early access'**
  String get earlyAccess;

  /// No description provided for @photoEarlyAccess.
  ///
  /// In en, this message translates to:
  /// **'Early access: import and preview'**
  String get photoEarlyAccess;

  /// No description provided for @photoEarlyAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Import a photo, then crop, rotate, and flip it without changing the original. Presets, adjustments, saving, and export are in development.'**
  String get photoEarlyAccessBody;

  /// No description provided for @importPhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Import a photo'**
  String get importPhotoAction;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring in a photo'**
  String get importTitle;

  /// No description provided for @importIntro.
  ///
  /// In en, this message translates to:
  /// **'JPEG, PNG, or WebP up to {size}. Lumora edits a private copy, so your original stays untouched.'**
  String importIntro(String size);

  /// No description provided for @importGallery.
  ///
  /// In en, this message translates to:
  /// **'Photo gallery'**
  String get importGallery;

  /// No description provided for @importGalleryBody.
  ///
  /// In en, this message translates to:
  /// **'Android\'s photo picker shares only the photo you choose.'**
  String get importGalleryBody;

  /// No description provided for @importFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get importFiles;

  /// No description provided for @importFilesBody.
  ///
  /// In en, this message translates to:
  /// **'Browse device storage and other document providers.'**
  String get importFilesBody;

  /// No description provided for @importPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Stays on this device'**
  String get importPrivacyTitle;

  /// No description provided for @importPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'No storage permission is needed. Photos are never uploaded, and the private copy is deleted when you close the editor.'**
  String get importPrivacyBody;

  /// No description provided for @importInProgress.
  ///
  /// In en, this message translates to:
  /// **'Copying your photo…'**
  String get importInProgress;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @importCancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled. Nothing was changed.'**
  String get importCancelled;

  /// No description provided for @chooseAnotherPhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose another photo'**
  String get chooseAnotherPhoto;

  /// No description provided for @errorUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'This format isn\'t supported yet'**
  String get errorUnsupportedTitle;

  /// No description provided for @errorUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, or WebP photo. HEIC, GIF, and other formats aren\'t supported yet.'**
  String get errorUnsupportedBody;

  /// No description provided for @errorInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a readable image'**
  String get errorInvalidTitle;

  /// No description provided for @errorInvalidBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t read image data from it. Choose a different photo.'**
  String get errorInvalidBody;

  /// No description provided for @errorCorruptedTitle.
  ///
  /// In en, this message translates to:
  /// **'This photo looks damaged'**
  String get errorCorruptedTitle;

  /// No description provided for @errorCorruptedBody.
  ///
  /// In en, this message translates to:
  /// **'The file seems incomplete or corrupted. Try another copy of the photo.'**
  String get errorCorruptedBody;

  /// No description provided for @errorPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Access was denied'**
  String get errorPermissionTitle;

  /// No description provided for @errorPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'The app that holds this photo didn\'t let Lumora read it. Choose the photo again, or pick it from another location.'**
  String get errorPermissionBody;

  /// No description provided for @errorInaccessibleTitle.
  ///
  /// In en, this message translates to:
  /// **'This photo isn\'t available'**
  String get errorInaccessibleTitle;

  /// No description provided for @errorInaccessibleBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been moved, deleted, or stored on a drive that\'s offline. Choose it again.'**
  String get errorInaccessibleBody;

  /// No description provided for @errorStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage'**
  String get errorStorageTitle;

  /// No description provided for @errorStorageBody.
  ///
  /// In en, this message translates to:
  /// **'Free up some space on this device, then try again.'**
  String get errorStorageBody;

  /// No description provided for @errorFileTooLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'This file is too large'**
  String get errorFileTooLargeTitle;

  /// No description provided for @errorFileTooLargeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo smaller than {size}.'**
  String errorFileTooLargeBody(String size);

  /// No description provided for @errorDimensionsTitle.
  ///
  /// In en, this message translates to:
  /// **'This photo has too many pixels'**
  String get errorDimensionsTitle;

  /// No description provided for @errorDimensionsBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora supports up to {megapixels} megapixels ({pngMegapixels} for PNG) and {edge} pixels per side.'**
  String errorDimensionsBody(int megapixels, int pngMegapixels, String edge);

  /// No description provided for @errorPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'The preview couldn\'t be created'**
  String get errorPreviewTitle;

  /// No description provided for @errorPreviewBody.
  ///
  /// In en, this message translates to:
  /// **'The photo was read but couldn\'t be decoded for display. Try another photo.'**
  String get errorPreviewBody;

  /// No description provided for @errorInterruptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Import was interrupted'**
  String get errorInterruptedTitle;

  /// No description provided for @errorInterruptedBody.
  ///
  /// In en, this message translates to:
  /// **'Reading the photo stopped before it finished. Try again.'**
  String get errorInterruptedBody;

  /// No description provided for @errorPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'No photo picker is available'**
  String get errorPickerTitle;

  /// No description provided for @errorPickerBody.
  ///
  /// In en, this message translates to:
  /// **'This device has no app that can open photos. Try Files instead.'**
  String get errorPickerBody;

  /// No description provided for @errorProcessingTitle.
  ///
  /// In en, this message translates to:
  /// **'The photo couldn\'t be imported'**
  String get errorProcessingTitle;

  /// No description provided for @errorProcessingBody.
  ///
  /// In en, this message translates to:
  /// **'Your original photo wasn\'t changed. Try again.'**
  String get errorProcessingBody;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo details'**
  String get previewTitle;

  /// No description provided for @untitledPhoto.
  ///
  /// In en, this message translates to:
  /// **'Untitled photo'**
  String get untitledPhoto;

  /// No description provided for @previewImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Imported photo'**
  String get previewImageLabel;

  /// No description provided for @metaDimensions.
  ///
  /// In en, this message translates to:
  /// **'Dimensions'**
  String get metaDimensions;

  /// No description provided for @metaFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get metaFormat;

  /// No description provided for @metaSize.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get metaSize;

  /// No description provided for @metaOrientation.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get metaOrientation;

  /// No description provided for @dimensionsValue.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} px'**
  String dimensionsValue(String width, String height);

  /// No description provided for @orientationCorrected.
  ///
  /// In en, this message translates to:
  /// **'Corrected from camera metadata'**
  String get orientationCorrected;

  /// No description provided for @openWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Open in workspace'**
  String get openWorkspace;

  /// No description provided for @replacePhoto.
  ///
  /// In en, this message translates to:
  /// **'Replace photo'**
  String get replacePhoto;

  /// No description provided for @privateCopyNote.
  ///
  /// In en, this message translates to:
  /// **'Editing uses a private copy. The original file stays unchanged.'**
  String get privateCopyNote;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @undoNamed.
  ///
  /// In en, this message translates to:
  /// **'Undo {operation}'**
  String undoNamed(String operation);

  /// No description provided for @redoAction.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redoAction;

  /// No description provided for @redoNamed.
  ///
  /// In en, this message translates to:
  /// **'Redo {operation}'**
  String redoNamed(String operation);

  /// No description provided for @nothingToUndo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to undo'**
  String get nothingToUndo;

  /// No description provided for @nothingToRedo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to redo'**
  String get nothingToRedo;

  /// No description provided for @fullScreenPreview.
  ///
  /// In en, this message translates to:
  /// **'Full-screen preview'**
  String get fullScreenPreview;

  /// No description provided for @exitFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full-screen preview'**
  String get exitFullScreen;

  /// No description provided for @exportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Export needs project storage, which isn\'t available right now'**
  String get exportUnavailable;

  /// No description provided for @editorTools.
  ///
  /// In en, this message translates to:
  /// **'Editing tools'**
  String get editorTools;

  /// No description provided for @toolPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get toolPresets;

  /// No description provided for @toolLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get toolLight;

  /// No description provided for @toolColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get toolColor;

  /// No description provided for @toolEffects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get toolEffects;

  /// No description provided for @toolDetail.
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get toolDetail;

  /// No description provided for @toolCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get toolCrop;

  /// No description provided for @toolUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sharpening and noise reduction arrive in a later update'**
  String get toolUnavailable;

  /// No description provided for @rotateAction.
  ///
  /// In en, this message translates to:
  /// **'Rotate 90°'**
  String get rotateAction;

  /// No description provided for @flipHorizontalAction.
  ///
  /// In en, this message translates to:
  /// **'Flip horizontal'**
  String get flipHorizontalAction;

  /// No description provided for @flipVerticalAction.
  ///
  /// In en, this message translates to:
  /// **'Flip vertical'**
  String get flipVerticalAction;

  /// No description provided for @resetGeometry.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetGeometry;

  /// No description provided for @resetGeometryHint.
  ///
  /// In en, this message translates to:
  /// **'Reset crop, rotation, and flip'**
  String get resetGeometryHint;

  /// No description provided for @cropAction.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropAction;

  /// No description provided for @aspectRatioAction.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio'**
  String get aspectRatioAction;

  /// No description provided for @aspectOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get aspectOriginal;

  /// No description provided for @aspectFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get aspectFree;

  /// No description provided for @cropOutput.
  ///
  /// In en, this message translates to:
  /// **'Result {width} × {height} px'**
  String cropOutput(String width, String height);

  /// No description provided for @cropFrameLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop frame'**
  String get cropFrameLabel;

  /// No description provided for @cropFrameHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a corner to resize or drag inside to move. Aspect ratio options give precise crops.'**
  String get cropFrameHint;

  /// No description provided for @zoomFit.
  ///
  /// In en, this message translates to:
  /// **'Fit to screen'**
  String get zoomFit;

  /// No description provided for @zoomActual.
  ///
  /// In en, this message translates to:
  /// **'Actual size'**
  String get zoomActual;

  /// No description provided for @zoomLevel.
  ///
  /// In en, this message translates to:
  /// **'Zoom {percent}'**
  String zoomLevel(String percent);

  /// No description provided for @canvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo canvas. Pinch to zoom, drag to move, double-tap to zoom in or out.'**
  String get canvasLabel;

  /// No description provided for @presetBrowseIntro.
  ///
  /// In en, this message translates to:
  /// **'Tap a preset to apply it. Previews show each preset on your photo.'**
  String get presetBrowseIntro;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your edits?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'Your crop, adjustments, and preset aren\'t saved. Your original photo stays unchanged.'**
  String get discardBody;

  /// No description provided for @discardAction.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardAction;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @sessionDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Edits discarded. Your original photo is unchanged.'**
  String get sessionDiscarded;

  /// No description provided for @availablePhotoStudio.
  ///
  /// In en, this message translates to:
  /// **'Available in Photo Studio'**
  String get availablePhotoStudio;

  /// No description provided for @availablePartial.
  ///
  /// In en, this message translates to:
  /// **'Some presets available in Photo Studio'**
  String get availablePartial;

  /// No description provided for @presetAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'Import a photo to apply this preset in Photo Studio. This photograph illustrates the look; results depend on your photo.'**
  String get presetAvailableBody;

  /// No description provided for @usePresetInPhotoStudio.
  ///
  /// In en, this message translates to:
  /// **'Use in Photo Studio'**
  String get usePresetInPhotoStudio;

  /// No description provided for @adjExposure.
  ///
  /// In en, this message translates to:
  /// **'Exposure'**
  String get adjExposure;

  /// No description provided for @adjContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get adjContrast;

  /// No description provided for @adjHighlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get adjHighlights;

  /// No description provided for @adjShadows.
  ///
  /// In en, this message translates to:
  /// **'Shadows'**
  String get adjShadows;

  /// No description provided for @adjWhites.
  ///
  /// In en, this message translates to:
  /// **'Whites'**
  String get adjWhites;

  /// No description provided for @adjBlacks.
  ///
  /// In en, this message translates to:
  /// **'Blacks'**
  String get adjBlacks;

  /// No description provided for @adjTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get adjTemperature;

  /// No description provided for @adjTint.
  ///
  /// In en, this message translates to:
  /// **'Tint'**
  String get adjTint;

  /// No description provided for @adjVibrance.
  ///
  /// In en, this message translates to:
  /// **'Vibrance'**
  String get adjVibrance;

  /// No description provided for @adjSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get adjSaturation;

  /// No description provided for @adjVignette.
  ///
  /// In en, this message translates to:
  /// **'Vignette'**
  String get adjVignette;

  /// No description provided for @adjFade.
  ///
  /// In en, this message translates to:
  /// **'Fade'**
  String get adjFade;

  /// No description provided for @adjGrain.
  ///
  /// In en, this message translates to:
  /// **'Grain'**
  String get adjGrain;

  /// No description provided for @groupCurve.
  ///
  /// In en, this message translates to:
  /// **'Curve'**
  String get groupCurve;

  /// No description provided for @groupColorMix.
  ///
  /// In en, this message translates to:
  /// **'Color mix'**
  String get groupColorMix;

  /// No description provided for @basicSection.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basicSection;

  /// No description provided for @bandRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get bandRed;

  /// No description provided for @bandOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get bandOrange;

  /// No description provided for @bandYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get bandYellow;

  /// No description provided for @bandGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get bandGreen;

  /// No description provided for @bandAqua.
  ///
  /// In en, this message translates to:
  /// **'Aqua'**
  String get bandAqua;

  /// No description provided for @bandBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get bandBlue;

  /// No description provided for @bandPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get bandPurple;

  /// No description provided for @bandMagenta.
  ///
  /// In en, this message translates to:
  /// **'Magenta'**
  String get bandMagenta;

  /// No description provided for @hslHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hslHue;

  /// No description provided for @hslLuminance.
  ///
  /// In en, this message translates to:
  /// **'Luminance'**
  String get hslLuminance;

  /// No description provided for @colorRange.
  ///
  /// In en, this message translates to:
  /// **'Color range'**
  String get colorRange;

  /// No description provided for @curveAll.
  ///
  /// In en, this message translates to:
  /// **'All channels'**
  String get curveAll;

  /// No description provided for @curveChannel.
  ///
  /// In en, this message translates to:
  /// **'Curve channel'**
  String get curveChannel;

  /// No description provided for @curveEditorLabel.
  ///
  /// In en, this message translates to:
  /// **'Tone curve. Drag a point, tap the graph to add one, or select a point and use the sliders.'**
  String get curveEditorLabel;

  /// No description provided for @curvePoint.
  ///
  /// In en, this message translates to:
  /// **'Point {index} of {count}'**
  String curvePoint(int index, int count);

  /// No description provided for @curveInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get curveInput;

  /// No description provided for @curveOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get curveOutput;

  /// No description provided for @addPoint.
  ///
  /// In en, this message translates to:
  /// **'Add point'**
  String get addPoint;

  /// No description provided for @removePoint.
  ///
  /// In en, this message translates to:
  /// **'Remove point'**
  String get removePoint;

  /// No description provided for @previousPoint.
  ///
  /// In en, this message translates to:
  /// **'Previous point'**
  String get previousPoint;

  /// No description provided for @nextPoint.
  ///
  /// In en, this message translates to:
  /// **'Next point'**
  String get nextPoint;

  /// No description provided for @resetNamed.
  ///
  /// In en, this message translates to:
  /// **'Reset {name}'**
  String resetNamed(String name);

  /// No description provided for @resetAdjustments.
  ///
  /// In en, this message translates to:
  /// **'Reset all adjustments'**
  String get resetAdjustments;

  /// No description provided for @setValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {name}'**
  String setValueTitle(String name);

  /// No description provided for @valueRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from {min} to {max}'**
  String valueRange(String min, String max);

  /// No description provided for @valueEditHint.
  ///
  /// In en, this message translates to:
  /// **'Type a value'**
  String get valueEditHint;

  /// No description provided for @applyValue.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get applyValue;

  /// No description provided for @autoEnhance.
  ///
  /// In en, this message translates to:
  /// **'Auto enhance'**
  String get autoEnhance;

  /// No description provided for @autoEnhanceHint.
  ///
  /// In en, this message translates to:
  /// **'Sets light and color from this photo\'s tones. Undo to revert.'**
  String get autoEnhanceHint;

  /// No description provided for @autoEnhanceApplied.
  ///
  /// In en, this message translates to:
  /// **'Auto enhance applied'**
  String get autoEnhanceApplied;

  /// No description provided for @histogramLabel.
  ///
  /// In en, this message translates to:
  /// **'Histogram of the edited crop'**
  String get histogramLabel;

  /// No description provided for @histogramSummary.
  ///
  /// In en, this message translates to:
  /// **'{black}% pure black, {white}% pure white'**
  String histogramSummary(String black, String white);

  /// No description provided for @histogramPending.
  ///
  /// In en, this message translates to:
  /// **'Measuring tones'**
  String get histogramPending;

  /// No description provided for @compareHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to see the original'**
  String get compareHold;

  /// No description provided for @showingOriginal.
  ///
  /// In en, this message translates to:
  /// **'Showing original'**
  String get showingOriginal;

  /// No description provided for @splitView.
  ///
  /// In en, this message translates to:
  /// **'Before and after side by side'**
  String get splitView;

  /// No description provided for @beforeLabel.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get beforeLabel;

  /// No description provided for @afterLabel.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get afterLabel;

  /// No description provided for @splitPosition.
  ///
  /// In en, this message translates to:
  /// **'Divider position'**
  String get splitPosition;

  /// No description provided for @previewUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating preview'**
  String get previewUpdating;

  /// No description provided for @previewEngineFailed.
  ///
  /// In en, this message translates to:
  /// **'Adjustments couldn\'t start on this device. Crop still works.'**
  String get previewEngineFailed;

  /// No description provided for @presetOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get presetOriginal;

  /// No description provided for @presetIntensity.
  ///
  /// In en, this message translates to:
  /// **'Intensity'**
  String get presetIntensity;

  /// No description provided for @presetCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get presetCategoryAll;

  /// No description provided for @presetCategoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get presetCategoryCustom;

  /// No description provided for @presetCategories.
  ///
  /// In en, this message translates to:
  /// **'Preset groups'**
  String get presetCategories;

  /// No description provided for @presetPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'Previews show each preset on your photo.'**
  String get presetPreviewNote;

  /// No description provided for @presetsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Presets couldn\'t load. Light, color, and effects still work.'**
  String get presetsLoadFailed;

  /// No description provided for @presetLoading.
  ///
  /// In en, this message translates to:
  /// **'Rendering preview'**
  String get presetLoading;

  /// No description provided for @savePreset.
  ///
  /// In en, this message translates to:
  /// **'Save as preset'**
  String get savePreset;

  /// No description provided for @savePresetHint.
  ///
  /// In en, this message translates to:
  /// **'Adjust the photo first'**
  String get savePresetHint;

  /// No description provided for @presetName.
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get presetName;

  /// No description provided for @presetNameDefault.
  ///
  /// In en, this message translates to:
  /// **'My look'**
  String get presetNameDefault;

  /// No description provided for @presetNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get presetNameRequired;

  /// No description provided for @presetIncludes.
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get presetIncludes;

  /// No description provided for @presetPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Crop, rotation, and your photo are never saved in a preset. Presets stay on this device.'**
  String get presetPrivacyNote;

  /// No description provided for @presetSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String presetSaved(String name);

  /// No description provided for @presetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the preset. Try again.'**
  String get presetSaveFailed;

  /// No description provided for @presetSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get presetSaveAction;

  /// No description provided for @manageCustomPresets.
  ///
  /// In en, this message translates to:
  /// **'Manage your presets'**
  String get manageCustomPresets;

  /// No description provided for @renameAction.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameAction;

  /// No description provided for @duplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateAction;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @presetActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String presetActions(String name);

  /// No description provided for @renamePresetTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename preset'**
  String get renamePresetTitle;

  /// No description provided for @deletePresetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deletePresetTitle(String name);

  /// No description provided for @deletePresetBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the preset from this device. Your current edit keeps its look.'**
  String get deletePresetBody;

  /// No description provided for @customPresetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Presets you save appear here.'**
  String get customPresetsEmpty;

  /// No description provided for @customPresetsSkipped.
  ///
  /// In en, this message translates to:
  /// **'Some saved presets couldn\'t be read and were skipped.'**
  String get customPresetsSkipped;

  /// No description provided for @customPresetsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Presets were saved by a newer version of Lumora and can\'t be changed here.'**
  String get customPresetsReadOnly;

  /// No description provided for @customPresetsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your saved presets can\'t be opened right now. Saving is paused so they stay safe.'**
  String get customPresetsUnavailable;

  /// No description provided for @customPresetsActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your presets. Try again.'**
  String get customPresetsActionFailed;

  /// No description provided for @opLook.
  ///
  /// In en, this message translates to:
  /// **'preset'**
  String get opLook;

  /// No description provided for @opLookIntensity.
  ///
  /// In en, this message translates to:
  /// **'preset intensity'**
  String get opLookIntensity;

  /// No description provided for @opLookRemoved.
  ///
  /// In en, this message translates to:
  /// **'preset removal'**
  String get opLookRemoved;

  /// No description provided for @opLight.
  ///
  /// In en, this message translates to:
  /// **'light'**
  String get opLight;

  /// No description provided for @opCurve.
  ///
  /// In en, this message translates to:
  /// **'curve'**
  String get opCurve;

  /// No description provided for @opColor.
  ///
  /// In en, this message translates to:
  /// **'color'**
  String get opColor;

  /// No description provided for @opColorMix.
  ///
  /// In en, this message translates to:
  /// **'color mix'**
  String get opColorMix;

  /// No description provided for @opEffects.
  ///
  /// In en, this message translates to:
  /// **'effects'**
  String get opEffects;

  /// No description provided for @opAutoEnhance.
  ///
  /// In en, this message translates to:
  /// **'auto enhance'**
  String get opAutoEnhance;

  /// No description provided for @opReset.
  ///
  /// In en, this message translates to:
  /// **'reset'**
  String get opReset;

  /// No description provided for @saveStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet'**
  String get saveStatusIdle;

  /// No description provided for @saveStatusUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get saveStatusUnsaved;

  /// No description provided for @saveStatusSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saveStatusSaving;

  /// No description provided for @saveStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saveStatusSaved;

  /// No description provided for @saveStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save'**
  String get saveStatusFailed;

  /// No description provided for @retrySaveAction.
  ///
  /// In en, this message translates to:
  /// **'Try saving again'**
  String get retrySaveAction;

  /// No description provided for @savedToProjects.
  ///
  /// In en, this message translates to:
  /// **'Saved to Projects'**
  String get savedToProjects;

  /// No description provided for @leaveUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your latest edits aren\'t saved'**
  String get leaveUnsavedTitle;

  /// No description provided for @leaveUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t save your latest edits. If you leave now, the project keeps its last saved version.'**
  String get leaveUnsavedBody;

  /// No description provided for @leaveUnsavedNewBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t save this photo as a project. If you leave now, your edits are lost. Your original photo stays unchanged.'**
  String get leaveUnsavedNewBody;

  /// No description provided for @leaveWithoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving'**
  String get leaveWithoutSaving;

  /// No description provided for @exportNeedsSave.
  ///
  /// In en, this message translates to:
  /// **'Export needs a saved project. Lumora couldn\'t save, so try again.'**
  String get exportNeedsSave;

  /// No description provided for @newProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get newProject;

  /// No description provided for @projectsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading projects'**
  String get projectsLoading;

  /// No description provided for @projectsLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects couldn\'t load'**
  String get projectsLoadFailedTitle;

  /// No description provided for @projectsLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t read its project folder. Nothing was changed or deleted.'**
  String get projectsLoadFailedBody;

  /// No description provided for @searchProjects.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get searchProjects;

  /// No description provided for @noProjectMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching projects'**
  String get noProjectMatches;

  /// No description provided for @noProjectMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name or clear the search.'**
  String get noProjectMatchesBody;

  /// No description provided for @sortProjects.
  ///
  /// In en, this message translates to:
  /// **'Sort projects'**
  String get sortProjects;

  /// No description provided for @sortModified.
  ///
  /// In en, this message translates to:
  /// **'Last edited'**
  String get sortModified;

  /// No description provided for @sortCreated.
  ///
  /// In en, this message translates to:
  /// **'Date created'**
  String get sortCreated;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortedBy.
  ///
  /// In en, this message translates to:
  /// **'Sort: {order}'**
  String sortedBy(String order);

  /// No description provided for @gridView.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get gridView;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get listView;

  /// No description provided for @projectEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited {when}'**
  String projectEdited(String when);

  /// No description provided for @projectSourceMissing.
  ///
  /// In en, this message translates to:
  /// **'Original copy missing'**
  String get projectSourceMissing;

  /// No description provided for @projectActionsFor.
  ///
  /// In en, this message translates to:
  /// **'More actions for {title}'**
  String projectActionsFor(String title);

  /// No description provided for @openAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openAction;

  /// No description provided for @projectDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get projectDetails;

  /// No description provided for @renameProject.
  ///
  /// In en, this message translates to:
  /// **'Rename project'**
  String get renameProject;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectName;

  /// No description provided for @projectNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the project.'**
  String get projectNameRequired;

  /// No description provided for @projectCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'{title} copy'**
  String projectCopyTitle(String title);

  /// No description provided for @projectDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Project duplicated'**
  String get projectDuplicated;

  /// No description provided for @projectDeleted.
  ///
  /// In en, this message translates to:
  /// **'Project deleted'**
  String get projectDeleted;

  /// No description provided for @projectActionFailed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Nothing was changed.'**
  String get projectActionFailed;

  /// No description provided for @projectOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This project couldn\'t be opened. Its private copy may be damaged.'**
  String get projectOpenFailed;

  /// No description provided for @deleteProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String deleteProjectTitle(String title);

  /// No description provided for @deleteProjectBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the project and its private copy from Lumora. Photos and videos in your gallery and files you\'ve already exported or shared stay where they are.'**
  String get deleteProjectBody;

  /// No description provided for @detailCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get detailCreated;

  /// No description provided for @detailModified.
  ///
  /// In en, this message translates to:
  /// **'Last edited'**
  String get detailModified;

  /// No description provided for @detailOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get detailOriginal;

  /// No description provided for @detailLastExport.
  ///
  /// In en, this message translates to:
  /// **'Last export'**
  String get detailLastExport;

  /// No description provided for @detailNever.
  ///
  /// In en, this message translates to:
  /// **'Not exported yet'**
  String get detailNever;

  /// No description provided for @detailExports.
  ///
  /// In en, this message translates to:
  /// **'Exports recorded'**
  String get detailExports;

  /// No description provided for @projectPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Lumora keeps a private copy of the original inside the app. Your gallery photo is never edited.'**
  String get projectPrivateNote;

  /// No description provided for @damagedProjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 project can\'t be opened} other{{count} projects can\'t be opened}}'**
  String damagedProjectsTitle(int count);

  /// No description provided for @damagedProjectsBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora left these files untouched. You can delete them to free space.'**
  String get damagedProjectsBody;

  /// No description provided for @damagedProjectName.
  ///
  /// In en, this message translates to:
  /// **'this damaged project'**
  String get damagedProjectName;

  /// No description provided for @damageUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Project file can\'t be read'**
  String get damageUnreadable;

  /// No description provided for @damageInvalid.
  ///
  /// In en, this message translates to:
  /// **'Project file is damaged'**
  String get damageInvalid;

  /// No description provided for @damageNewerVersion.
  ///
  /// In en, this message translates to:
  /// **'Made with a newer version of Lumora. Update the app to open it.'**
  String get damageNewerVersion;

  /// No description provided for @seeAllProjects.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{See 1 project} other{See all {count} projects}}'**
  String seeAllProjects(int count);

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick up where you left off'**
  String get recoveryTitle;

  /// No description provided for @recoveryBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” was open when Lumora closed. Your last saved edits are kept.'**
  String recoveryBody(String title);

  /// No description provided for @recoveryOpen.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get recoveryOpen;

  /// No description provided for @dismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissAction;

  /// No description provided for @storageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storageTitle;

  /// No description provided for @storageMeasuring.
  ///
  /// In en, this message translates to:
  /// **'Measuring storage'**
  String get storageMeasuring;

  /// No description provided for @storageFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage couldn\'t be measured'**
  String get storageFailedTitle;

  /// No description provided for @storageFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t read its folders. Nothing was changed.'**
  String get storageFailedBody;

  /// No description provided for @storageProjects.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No projects} =1{1 project} other{{count} projects}}'**
  String storageProjects(int count);

  /// No description provided for @storageOriginals.
  ///
  /// In en, this message translates to:
  /// **'Private copies of originals'**
  String get storageOriginals;

  /// No description provided for @storageOriginalsNote.
  ///
  /// In en, this message translates to:
  /// **'Needed to edit and export again at full resolution.'**
  String get storageOriginalsNote;

  /// No description provided for @storageThumbnails.
  ///
  /// In en, this message translates to:
  /// **'Thumbnails'**
  String get storageThumbnails;

  /// No description provided for @storageProjectData.
  ///
  /// In en, this message translates to:
  /// **'Edit data'**
  String get storageProjectData;

  /// No description provided for @storageTemporaryExports.
  ///
  /// In en, this message translates to:
  /// **'Temporary export files'**
  String get storageTemporaryExports;

  /// No description provided for @storageTemporaryExportsNote.
  ///
  /// In en, this message translates to:
  /// **'Kept for sharing. Lumora removes them a day after export.'**
  String get storageTemporaryExportsNote;

  /// No description provided for @clearExportsAction.
  ///
  /// In en, this message translates to:
  /// **'Clear temporary files'**
  String get clearExportsAction;

  /// No description provided for @clearExportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear temporary export files?'**
  String get clearExportsTitle;

  /// No description provided for @clearExportsBody.
  ///
  /// In en, this message translates to:
  /// **'Copies you saved to the gallery and your projects stay. A share that is still in progress may stop working.'**
  String get clearExportsBody;

  /// No description provided for @clearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearAction;

  /// No description provided for @exportsCleared.
  ///
  /// In en, this message translates to:
  /// **'Temporary export files cleared'**
  String get exportsCleared;

  /// No description provided for @storageDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'To free more space, delete projects you no longer need. Deleting a project never removes photos from your gallery.'**
  String get storageDeleteNote;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking memory…'**
  String get exportChecking;

  /// No description provided for @exportFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get exportFileName;

  /// No description provided for @exportFileNameHelp.
  ///
  /// In en, this message translates to:
  /// **'Saved as {name}'**
  String exportFileNameHelp(String name);

  /// No description provided for @exportFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get exportFormat;

  /// No description provided for @formatJpegHelp.
  ///
  /// In en, this message translates to:
  /// **'Smaller files for sharing. No transparency.'**
  String get formatJpegHelp;

  /// No description provided for @formatPngHelp.
  ///
  /// In en, this message translates to:
  /// **'Lossless and keeps transparency. Larger files.'**
  String get formatPngHelp;

  /// No description provided for @exportQuality.
  ///
  /// In en, this message translates to:
  /// **'JPEG quality'**
  String get exportQuality;

  /// No description provided for @exportQualityValue.
  ///
  /// In en, this message translates to:
  /// **'Quality {quality} of 100'**
  String exportQualityValue(int quality);

  /// No description provided for @exportSocialSize.
  ///
  /// In en, this message translates to:
  /// **'Social size'**
  String get exportSocialSize;

  /// No description provided for @socialNone.
  ///
  /// In en, this message translates to:
  /// **'Keep my crop'**
  String get socialNone;

  /// No description provided for @socialSquare.
  ///
  /// In en, this message translates to:
  /// **'Square post'**
  String get socialSquare;

  /// No description provided for @socialPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait post'**
  String get socialPortrait;

  /// No description provided for @socialStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get socialStory;

  /// No description provided for @socialLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get socialLandscape;

  /// No description provided for @socialPortraitPhoto.
  ///
  /// In en, this message translates to:
  /// **'Portrait 3:4'**
  String get socialPortraitPhoto;

  /// No description provided for @socialMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace listing'**
  String get socialMarketplace;

  /// No description provided for @fitFill.
  ///
  /// In en, this message translates to:
  /// **'Fill frame'**
  String get fitFill;

  /// No description provided for @fitPad.
  ///
  /// In en, this message translates to:
  /// **'Show whole photo'**
  String get fitPad;

  /// No description provided for @fitFillHelp.
  ///
  /// In en, this message translates to:
  /// **'The photo covers the frame. Edges outside it are cropped; move the position to choose what stays.'**
  String get fitFillHelp;

  /// No description provided for @fitPadHelp.
  ///
  /// In en, this message translates to:
  /// **'The whole photo fits inside the frame, with a border filling the rest.'**
  String get fitPadHelp;

  /// No description provided for @positionHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal position'**
  String get positionHorizontal;

  /// No description provided for @positionVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical position'**
  String get positionVertical;

  /// No description provided for @exportResolution.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get exportResolution;

  /// No description provided for @resolutionOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original ({edge} px)'**
  String resolutionOriginal(String edge);

  /// No description provided for @resolutionLongEdge.
  ///
  /// In en, this message translates to:
  /// **'{edge} px'**
  String resolutionLongEdge(String edge);

  /// No description provided for @resolutionCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get resolutionCustom;

  /// No description provided for @resolutionCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Long edge'**
  String get resolutionCustomLabel;

  /// No description provided for @exportCustomSizeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a size from {min} to {max} px.'**
  String exportCustomSizeError(String min, String max);

  /// No description provided for @exportBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get exportBackground;

  /// No description provided for @backgroundWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get backgroundWhite;

  /// No description provided for @backgroundBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get backgroundBlack;

  /// No description provided for @backgroundTransparent.
  ///
  /// In en, this message translates to:
  /// **'Transparent'**
  String get backgroundTransparent;

  /// No description provided for @backgroundJpegNote.
  ///
  /// In en, this message translates to:
  /// **'JPEG can\'t store transparency. Choose PNG to keep it.'**
  String get backgroundJpegNote;

  /// No description provided for @exportPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s in the file'**
  String get exportPrivacyTitle;

  /// No description provided for @exportPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Only the edited image. Location, camera details, and other metadata from the original aren\'t copied, and the rotation is applied to the pixels.'**
  String get exportPrivacyBody;

  /// No description provided for @pixelSize.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} px'**
  String pixelSize(String width, String height);

  /// No description provided for @compositionPreview.
  ///
  /// In en, this message translates to:
  /// **'Export preview, {size}'**
  String compositionPreview(String size);

  /// No description provided for @exportUpscaledNote.
  ///
  /// In en, this message translates to:
  /// **'This size enlarges the photo beyond its original pixels, so it may look softer.'**
  String get exportUpscaledNote;

  /// No description provided for @exportMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Full size needs more memory'**
  String get exportMemoryTitle;

  /// No description provided for @exportMemoryBody.
  ///
  /// In en, this message translates to:
  /// **'Exporting at {width} × {height} px needs about {needed} of memory, and about {available} is safe to use right now. Lumora can export at {safe} px on the long edge instead.'**
  String exportMemoryBody(
    String width,
    String height,
    String needed,
    String available,
    String safe,
  );

  /// No description provided for @exportMemoryNoOptionBody.
  ///
  /// In en, this message translates to:
  /// **'Exporting at {width} × {height} px needs more memory than this device has available right now. Close other apps or choose a smaller size, then try again.'**
  String exportMemoryNoOptionBody(String width, String height);

  /// No description provided for @exportAtSize.
  ///
  /// In en, this message translates to:
  /// **'Export at {edge} px'**
  String exportAtSize(String edge);

  /// No description provided for @stagePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get stagePreparing;

  /// No description provided for @stageDecoding.
  ///
  /// In en, this message translates to:
  /// **'Reading the original'**
  String get stageDecoding;

  /// No description provided for @stageRendering.
  ///
  /// In en, this message translates to:
  /// **'Applying your edits'**
  String get stageRendering;

  /// No description provided for @stageEncoding.
  ///
  /// In en, this message translates to:
  /// **'Encoding the file'**
  String get stageEncoding;

  /// No description provided for @stageFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Finishing'**
  String get stageFinalizing;

  /// No description provided for @stageCompleted.
  ///
  /// In en, this message translates to:
  /// **'Export complete'**
  String get stageCompleted;

  /// No description provided for @stageFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get stageFailed;

  /// No description provided for @exportCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get exportCancelling;

  /// No description provided for @exportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled. No file was created.'**
  String get exportCancelled;

  /// No description provided for @exportErrorMissingSource.
  ///
  /// In en, this message translates to:
  /// **'The project\'s private copy of the original is missing, so it can\'t be exported.'**
  String get exportErrorMissingSource;

  /// No description provided for @exportErrorStorage.
  ///
  /// In en, this message translates to:
  /// **'Not enough free storage for this export. Free up space or choose a smaller size.'**
  String get exportErrorStorage;

  /// No description provided for @exportErrorMemory.
  ///
  /// In en, this message translates to:
  /// **'This export needs more memory than is available. Choose a smaller size.'**
  String get exportErrorMemory;

  /// No description provided for @exportErrorDecode.
  ///
  /// In en, this message translates to:
  /// **'The original photo couldn\'t be read.'**
  String get exportErrorDecode;

  /// No description provided for @exportErrorEncode.
  ///
  /// In en, this message translates to:
  /// **'The image couldn\'t be encoded. Try the other format.'**
  String get exportErrorEncode;

  /// No description provided for @exportErrorUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This format isn\'t available on this device.'**
  String get exportErrorUnsupported;

  /// No description provided for @exportErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Export failed. Nothing was saved. Try again.'**
  String get exportErrorGeneric;

  /// No description provided for @exportDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Export ready'**
  String get exportDoneTitle;

  /// No description provided for @exportReady.
  ///
  /// In en, this message translates to:
  /// **'Rendered at full quality and ready'**
  String get exportReady;

  /// No description provided for @exportedImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Exported image {name}'**
  String exportedImageLabel(String name);

  /// No description provided for @exportPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get exportPreviewUnavailable;

  /// No description provided for @saveToGallery.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get saveToGallery;

  /// No description provided for @gallerySaving.
  ///
  /// In en, this message translates to:
  /// **'Saving to gallery…'**
  String get gallerySaving;

  /// No description provided for @gallerySavedShort.
  ///
  /// In en, this message translates to:
  /// **'Saved to gallery'**
  String get gallerySavedShort;

  /// No description provided for @gallerySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to Pictures/Lumora in your gallery'**
  String get gallerySaved;

  /// No description provided for @galleryFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save to the gallery. The exported file is still here; try again.'**
  String get galleryFailed;

  /// No description provided for @galleryUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Saving to the gallery needs Android 10 or later. You can still share the file.'**
  String get galleryUnsupported;

  /// No description provided for @shareAction.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareAction;

  /// No description provided for @shareNote.
  ///
  /// In en, this message translates to:
  /// **'Opens Android\'s share sheet. You choose the app and the recipient.'**
  String get shareNote;

  /// No description provided for @shareSheetOpened.
  ///
  /// In en, this message translates to:
  /// **'Share sheet opened'**
  String get shareSheetOpened;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'The share sheet couldn\'t open. Try again.'**
  String get shareFailed;

  /// No description provided for @continueEditing.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get continueEditing;

  /// No description provided for @backToProjects.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get backToProjects;

  /// No description provided for @exportTemporaryNote.
  ///
  /// In en, this message translates to:
  /// **'This file is kept in Lumora for a day so you can share it. Save it to the gallery to keep it.'**
  String get exportTemporaryNote;

  /// No description provided for @projectMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Project not found'**
  String get projectMissingTitle;

  /// No description provided for @projectMissingBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get projectMissingBody;

  /// No description provided for @productStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Product Studio'**
  String get productStudioTitle;

  /// No description provided for @productUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled product'**
  String get productUntitled;

  /// No description provided for @productPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing your product'**
  String get productPreparing;

  /// No description provided for @productOpenFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'This product couldn\'t be opened'**
  String get productOpenFailedTitle;

  /// No description provided for @productOpenFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t read the image. Your original photo stays unchanged. Go back and choose it again.'**
  String get productOpenFailedBody;

  /// No description provided for @productEarlyAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Remove a background by hand, place your product on a color, gradient, or your own image, and export a transparent PNG or a JPEG. Everything runs on this device.'**
  String get productEarlyAccessBody;

  /// No description provided for @productToolRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get productToolRemove;

  /// No description provided for @productToolBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get productToolBackground;

  /// No description provided for @productToolTransform.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get productToolTransform;

  /// No description provided for @productToolShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get productToolShadow;

  /// No description provided for @productToolAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get productToolAdjust;

  /// No description provided for @productToolTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get productToolTemplates;

  /// No description provided for @productOpMask.
  ///
  /// In en, this message translates to:
  /// **'brush stroke'**
  String get productOpMask;

  /// No description provided for @productOpMaskReset.
  ///
  /// In en, this message translates to:
  /// **'mask reset'**
  String get productOpMaskReset;

  /// No description provided for @productOpTemplate.
  ///
  /// In en, this message translates to:
  /// **'template'**
  String get productOpTemplate;

  /// No description provided for @productOpReset.
  ///
  /// In en, this message translates to:
  /// **'reset'**
  String get productOpReset;

  /// No description provided for @productReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get productReset;

  /// No description provided for @productMaskCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Product cutout'**
  String get productMaskCanvasLabel;

  /// No description provided for @productMaskCanvasHint.
  ///
  /// In en, this message translates to:
  /// **'Drag with one finger to paint. Use two fingers to zoom and move.'**
  String get productMaskCanvasHint;

  /// No description provided for @productCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Product composition'**
  String get productCanvasLabel;

  /// No description provided for @productTransformHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to move the product. Use two fingers to resize and rotate.'**
  String get productTransformHint;

  /// No description provided for @productCompare.
  ///
  /// In en, this message translates to:
  /// **'Show original'**
  String get productCompare;

  /// No description provided for @productZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get productZoomIn;

  /// No description provided for @productZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get productZoomOut;

  /// No description provided for @productBrushErase.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get productBrushErase;

  /// No description provided for @productBrushRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get productBrushRestore;

  /// No description provided for @productBrushSize.
  ///
  /// In en, this message translates to:
  /// **'Brush size'**
  String get productBrushSize;

  /// No description provided for @productBrushSoftness.
  ///
  /// In en, this message translates to:
  /// **'Edge softness'**
  String get productBrushSoftness;

  /// No description provided for @productBrushHint.
  ///
  /// In en, this message translates to:
  /// **'Erase removes the background. Restore brings back parts of the original photo.'**
  String get productBrushHint;

  /// No description provided for @productMaskHistoryFull.
  ///
  /// In en, this message translates to:
  /// **'This stroke wasn\'t added. Undo a step or reset the mask, then try again.'**
  String get productMaskHistoryFull;

  /// No description provided for @productResetMask.
  ///
  /// In en, this message translates to:
  /// **'Reset mask'**
  String get productResetMask;

  /// No description provided for @productStartedFromAlpha.
  ///
  /// In en, this message translates to:
  /// **'This image already has transparency, so its cutout is the starting point.'**
  String get productStartedFromAlpha;

  /// No description provided for @productAutoRemovalTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic background removal'**
  String get productAutoRemovalTitle;

  /// No description provided for @productAutoRemovalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available in this version. Lumora doesn\'t include a licensed on-device model yet, and it never uploads your photos. Use Erase and Restore instead.'**
  String get productAutoRemovalUnavailable;

  /// No description provided for @productBackgroundColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get productBackgroundColor;

  /// No description provided for @productBackgroundGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get productBackgroundGradient;

  /// No description provided for @productBackgroundImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get productBackgroundImage;

  /// No description provided for @productTransparentNote.
  ///
  /// In en, this message translates to:
  /// **'Transparent areas stay transparent in PNG exports.'**
  String get productTransparentNote;

  /// No description provided for @productColorSwatch.
  ///
  /// In en, this message translates to:
  /// **'Color {hex}'**
  String productColorSwatch(String hex);

  /// No description provided for @productCustomColor.
  ///
  /// In en, this message translates to:
  /// **'Hex color'**
  String get productCustomColor;

  /// No description provided for @productHexError.
  ///
  /// In en, this message translates to:
  /// **'Enter a color like #1579E6.'**
  String get productHexError;

  /// No description provided for @productGradientStart.
  ///
  /// In en, this message translates to:
  /// **'Start color'**
  String get productGradientStart;

  /// No description provided for @productGradientEnd.
  ///
  /// In en, this message translates to:
  /// **'End color'**
  String get productGradientEnd;

  /// No description provided for @productGradientDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get productGradientDirection;

  /// No description provided for @productGradientVertical.
  ///
  /// In en, this message translates to:
  /// **'Top to bottom'**
  String get productGradientVertical;

  /// No description provided for @productGradientHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Left to right'**
  String get productGradientHorizontal;

  /// No description provided for @productReplaceImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get productReplaceImage;

  /// No description provided for @productResetPosition.
  ///
  /// In en, this message translates to:
  /// **'Reset position'**
  String get productResetPosition;

  /// No description provided for @productImageBackgroundNote.
  ///
  /// In en, this message translates to:
  /// **'Lumora keeps a private copy of this image in the project. Your original stays unchanged.'**
  String get productImageBackgroundNote;

  /// No description provided for @productBackgroundMissing.
  ///
  /// In en, this message translates to:
  /// **'The background image is missing. Choose another one in Background.'**
  String get productBackgroundMissing;

  /// No description provided for @productBackgroundImportFailed.
  ///
  /// In en, this message translates to:
  /// **'That image couldn\'t be used as a background. Try another one.'**
  String get productBackgroundImportFailed;

  /// No description provided for @productPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'The preview couldn\'t update. Your edits are kept.'**
  String get productPreviewFailed;

  /// No description provided for @productCanvasSize.
  ///
  /// In en, this message translates to:
  /// **'Canvas size'**
  String get productCanvasSize;

  /// No description provided for @productTemplateSize.
  ///
  /// In en, this message translates to:
  /// **'Template {width} × {height}'**
  String productTemplateSize(int width, int height);

  /// No description provided for @productHorizontalPosition.
  ///
  /// In en, this message translates to:
  /// **'Horizontal position'**
  String get productHorizontalPosition;

  /// No description provided for @productVerticalPosition.
  ///
  /// In en, this message translates to:
  /// **'Vertical position'**
  String get productVerticalPosition;

  /// No description provided for @productScale.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get productScale;

  /// No description provided for @productRotation.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get productRotation;

  /// No description provided for @productCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get productCenter;

  /// No description provided for @productFit.
  ///
  /// In en, this message translates to:
  /// **'Fit to canvas'**
  String get productFit;

  /// No description provided for @productTransformNote.
  ///
  /// In en, this message translates to:
  /// **'The product keeps its proportions. It snaps to the center lines while you drag.'**
  String get productTransformNote;

  /// No description provided for @productShadowOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get productShadowOpacity;

  /// No description provided for @productShadowSoftness.
  ///
  /// In en, this message translates to:
  /// **'Softness'**
  String get productShadowSoftness;

  /// No description provided for @productShadowOffsetX.
  ///
  /// In en, this message translates to:
  /// **'Horizontal offset'**
  String get productShadowOffsetX;

  /// No description provided for @productShadowOffsetY.
  ///
  /// In en, this message translates to:
  /// **'Vertical offset'**
  String get productShadowOffsetY;

  /// No description provided for @productShadowNote.
  ///
  /// In en, this message translates to:
  /// **'A flat drop shadow from the product\'s outline. It doesn\'t simulate real lighting.'**
  String get productShadowNote;

  /// No description provided for @productAdjustNote.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to the product only, not the background.'**
  String get productAdjustNote;

  /// No description provided for @productTemplatesNote.
  ///
  /// In en, this message translates to:
  /// **'Previews show your own product. Tap a template to apply its canvas, background, position, and shadow.'**
  String get productTemplatesNote;

  /// No description provided for @productTemplateApplied.
  ///
  /// In en, this message translates to:
  /// **'Based on {name}'**
  String productTemplateApplied(String name);

  /// No description provided for @productTemplateAppliedModified.
  ///
  /// In en, this message translates to:
  /// **'Based on {name}, with your changes'**
  String productTemplateAppliedModified(String name);

  /// No description provided for @productResetToTemplate.
  ///
  /// In en, this message translates to:
  /// **'Reset to template'**
  String get productResetToTemplate;

  /// No description provided for @templateCleanCommerce.
  ///
  /// In en, this message translates to:
  /// **'Clean Commerce'**
  String get templateCleanCommerce;

  /// No description provided for @templateLuxuryNoir.
  ///
  /// In en, this message translates to:
  /// **'Luxury Noir'**
  String get templateLuxuryNoir;

  /// No description provided for @templateGlacierProduct.
  ///
  /// In en, this message translates to:
  /// **'Glacier'**
  String get templateGlacierProduct;

  /// No description provided for @templateSoftPastel.
  ///
  /// In en, this message translates to:
  /// **'Soft Pastel'**
  String get templateSoftPastel;

  /// No description provided for @templateNaturalEssence.
  ///
  /// In en, this message translates to:
  /// **'Natural Essence'**
  String get templateNaturalEssence;

  /// No description provided for @templateMinimalStudio.
  ///
  /// In en, this message translates to:
  /// **'Minimal Studio'**
  String get templateMinimalStudio;

  /// No description provided for @templatePremiumBeauty.
  ///
  /// In en, this message translates to:
  /// **'Premium Beauty'**
  String get templatePremiumBeauty;

  /// No description provided for @templateFoodCatalog.
  ///
  /// In en, this message translates to:
  /// **'Food Catalog'**
  String get templateFoodCatalog;

  /// No description provided for @templateModernTechnology.
  ///
  /// In en, this message translates to:
  /// **'Modern Tech'**
  String get templateModernTechnology;

  /// No description provided for @templateFashionCatalog.
  ///
  /// In en, this message translates to:
  /// **'Fashion Catalog'**
  String get templateFashionCatalog;

  /// No description provided for @templateWarmLifestyle.
  ///
  /// In en, this message translates to:
  /// **'Warm Lifestyle'**
  String get templateWarmLifestyle;

  /// No description provided for @templateBoldCampaign.
  ///
  /// In en, this message translates to:
  /// **'Bold Campaign'**
  String get templateBoldCampaign;

  /// No description provided for @productDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your product edits aren\'t saved. Your original photo stays unchanged.'**
  String get productDiscardBody;

  /// No description provided for @productLeaveUnsavedNewBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora couldn\'t save this product as a project. If you leave now, your edits are lost. Your original photo stays unchanged.'**
  String get productLeaveUnsavedNewBody;

  /// No description provided for @productMaskUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This project\'s mask file can\'t be read, so it can\'t be exported. Open the project to start a new mask.'**
  String get productMaskUnreadable;

  /// No description provided for @productMaskDamagedTitle.
  ///
  /// In en, this message translates to:
  /// **'The mask can\'t be read'**
  String get productMaskDamagedTitle;

  /// No description provided for @productMaskDamagedBody.
  ///
  /// In en, this message translates to:
  /// **'The saved cutout for this project is missing or damaged. You can start a new mask; the damaged file is replaced only after your next edit. Your original photo and composition settings stay unchanged.'**
  String get productMaskDamagedBody;

  /// No description provided for @productMaskDamagedAction.
  ///
  /// In en, this message translates to:
  /// **'Start a new mask'**
  String get productMaskDamagedAction;

  /// No description provided for @productPngNote.
  ///
  /// In en, this message translates to:
  /// **'PNG is lossless.'**
  String get productPngNote;

  /// No description provided for @productPngTransparentNote.
  ///
  /// In en, this message translates to:
  /// **'PNG keeps transparent areas transparent.'**
  String get productPngTransparentNote;

  /// No description provided for @productJpegNote.
  ///
  /// In en, this message translates to:
  /// **'JPEG can\'t store transparency. Transparent areas are filled with the color you choose.'**
  String get productJpegNote;

  /// No description provided for @productFlattenColor.
  ///
  /// In en, this message translates to:
  /// **'Fill transparent areas with'**
  String get productFlattenColor;

  /// No description provided for @productExportCanvasSize.
  ///
  /// In en, this message translates to:
  /// **'Canvas · {size}'**
  String productExportCanvasSize(String size);

  /// No description provided for @productExportDoubleSize.
  ///
  /// In en, this message translates to:
  /// **'Double · {size}'**
  String productExportDoubleSize(String size);

  /// No description provided for @productExportOutput.
  ///
  /// In en, this message translates to:
  /// **'Output {size}. Needs about {memory} of memory.'**
  String productExportOutput(String size, String memory);

  /// No description provided for @productExportUpscaled.
  ///
  /// In en, this message translates to:
  /// **'At this size the product is enlarged beyond its original pixels, so it may look softer.'**
  String get productExportUpscaled;

  /// No description provided for @productExportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Rendered from your original photo, not the preview. Location, camera details, and other metadata aren\'t copied.'**
  String get productExportPrivacy;

  /// No description provided for @productExportPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved composition preview'**
  String get productExportPreviewLabel;

  /// No description provided for @studioProductBadge.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get studioProductBadge;

  /// No description provided for @designIntro.
  ///
  /// In en, this message translates to:
  /// **'Start from a photo, a template or a blank canvas, then export PNG or JPEG on this device.'**
  String get designIntro;

  /// No description provided for @designSize.
  ///
  /// In en, this message translates to:
  /// **'Canvas size'**
  String get designSize;

  /// No description provided for @designText.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get designText;

  /// No description provided for @designEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get designEdit;

  /// No description provided for @designShape.
  ///
  /// In en, this message translates to:
  /// **'Add rectangle'**
  String get designShape;

  /// No description provided for @designImage.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get designImage;

  /// No description provided for @designLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get designLayers;

  /// No description provided for @designUp.
  ///
  /// In en, this message translates to:
  /// **'Bring forward'**
  String get designUp;

  /// No description provided for @designDown.
  ///
  /// In en, this message translates to:
  /// **'Send backward'**
  String get designDown;

  /// No description provided for @designPan.
  ///
  /// In en, this message translates to:
  /// **'Pan and zoom'**
  String get designPan;

  /// No description provided for @designMove.
  ///
  /// In en, this message translates to:
  /// **'Move layer'**
  String get designMove;

  /// No description provided for @designBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand Kit'**
  String get designBrand;

  /// No description provided for @designCreate.
  ///
  /// In en, this message translates to:
  /// **'New brand'**
  String get designCreate;

  /// No description provided for @designName.
  ///
  /// In en, this message translates to:
  /// **'Brand name'**
  String get designName;

  /// No description provided for @designColors.
  ///
  /// In en, this message translates to:
  /// **'Palette (2–8 hex colors, separated by spaces)'**
  String get designColors;

  /// No description provided for @designBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get designBold;

  /// No description provided for @designPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary logo'**
  String get designPrimary;

  /// No description provided for @designSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary logo'**
  String get designSecondary;

  /// No description provided for @designAssets.
  ///
  /// In en, this message translates to:
  /// **'Brand assets'**
  String get designAssets;

  /// No description provided for @designLimit.
  ///
  /// In en, this message translates to:
  /// **'Use an image up to 1024 × 1024 and 512 KB as PNG.'**
  String get designLimit;

  /// No description provided for @designApply.
  ///
  /// In en, this message translates to:
  /// **'Apply style'**
  String get designApply;

  /// No description provided for @designInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the name, colors and image limits.'**
  String get designInvalid;

  /// No description provided for @designFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not complete this action. Try again.'**
  String get designFailure;

  /// No description provided for @designRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete this brand? Saved designs will keep their style.'**
  String get designRemove;

  /// No description provided for @designMax.
  ///
  /// In en, this message translates to:
  /// **'Limit reached: 100 layers, 12 images, and 9 MB of embedded pictures in total.'**
  String get designMax;

  /// No description provided for @designEmpty.
  ///
  /// In en, this message translates to:
  /// **'No layers yet'**
  String get designEmpty;

  /// No description provided for @designLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving your changes?'**
  String get designLeave;

  /// No description provided for @designCaption.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get designCaption;

  /// No description provided for @designRectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get designRectangle;

  /// No description provided for @designPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get designPhoto;

  /// No description provided for @designAsset.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get designAsset;

  /// No description provided for @designPaletteHint.
  ///
  /// In en, this message translates to:
  /// **'First color for background, second for text, last for shapes.'**
  String get designPaletteHint;

  /// No description provided for @designEditBrand.
  ///
  /// In en, this message translates to:
  /// **'Edit brand'**
  String get designEditBrand;

  /// No description provided for @designAddAsset.
  ///
  /// In en, this message translates to:
  /// **'Add brand asset'**
  String get designAddAsset;

  /// No description provided for @designWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get designWidth;

  /// No description provided for @designHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get designHeight;

  /// No description provided for @designTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get designTemplates;

  /// No description provided for @designElements.
  ///
  /// In en, this message translates to:
  /// **'Elements'**
  String get designElements;

  /// No description provided for @designStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get designStyle;

  /// No description provided for @designTypography.
  ///
  /// In en, this message translates to:
  /// **'Typography'**
  String get designTypography;

  /// No description provided for @designArrange.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get designArrange;

  /// No description provided for @designCanvasSize.
  ///
  /// In en, this message translates to:
  /// **'Canvas size'**
  String get designCanvasSize;

  /// No description provided for @designQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get designQuality;

  /// No description provided for @designJpegMatte.
  ///
  /// In en, this message translates to:
  /// **'JPEG has no transparency. A white background is added.'**
  String get designJpegMatte;

  /// No description provided for @designOutput.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} px · about {memory} MB of memory'**
  String designOutput(int width, int height, int memory);

  /// No description provided for @designExportImage.
  ///
  /// In en, this message translates to:
  /// **'Export image'**
  String get designExportImage;

  /// No description provided for @designLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get designLandscape;

  /// No description provided for @designMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace square'**
  String get designMarketplace;

  /// No description provided for @designPoster.
  ///
  /// In en, this message translates to:
  /// **'Poster'**
  String get designPoster;

  /// No description provided for @designCustomSize.
  ///
  /// In en, this message translates to:
  /// **'Custom size'**
  String get designCustomSize;

  /// No description provided for @designSizeRule.
  ///
  /// In en, this message translates to:
  /// **'{min}–{max} px per side, up to 12 megapixels.'**
  String designSizeRule(int min, int max);

  /// No description provided for @designRounded.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get designRounded;

  /// No description provided for @designEllipse.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get designEllipse;

  /// No description provided for @designTriangle.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get designTriangle;

  /// No description provided for @designLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get designLine;

  /// No description provided for @designArrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get designArrow;

  /// No description provided for @designBadge.
  ///
  /// In en, this message translates to:
  /// **'Badge'**
  String get designBadge;

  /// No description provided for @designDivider.
  ///
  /// In en, this message translates to:
  /// **'Divider'**
  String get designDivider;

  /// No description provided for @designFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get designFontSize;

  /// No description provided for @designItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get designItalic;

  /// No description provided for @designUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get designUnderline;

  /// No description provided for @designAlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get designAlignLeft;

  /// No description provided for @designAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get designAlignCenter;

  /// No description provided for @designAlignRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get designAlignRight;

  /// No description provided for @designAlignTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get designAlignTop;

  /// No description provided for @designAlignMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle'**
  String get designAlignMiddle;

  /// No description provided for @designAlignBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get designAlignBottom;

  /// No description provided for @designSpacing.
  ///
  /// In en, this message translates to:
  /// **'Letter spacing'**
  String get designSpacing;

  /// No description provided for @designLineHeight.
  ///
  /// In en, this message translates to:
  /// **'Line height'**
  String get designLineHeight;

  /// No description provided for @designBoxWidth.
  ///
  /// In en, this message translates to:
  /// **'Text box width'**
  String get designBoxWidth;

  /// No description provided for @designShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get designShadow;

  /// No description provided for @designOutline.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get designOutline;

  /// No description provided for @designOutlineColor.
  ///
  /// In en, this message translates to:
  /// **'Outline color'**
  String get designOutlineColor;

  /// No description provided for @designFill.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get designFill;

  /// No description provided for @designFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled'**
  String get designFilled;

  /// No description provided for @designStrokeWidth.
  ///
  /// In en, this message translates to:
  /// **'Border width'**
  String get designStrokeWidth;

  /// No description provided for @designStrokeColor.
  ///
  /// In en, this message translates to:
  /// **'Border color'**
  String get designStrokeColor;

  /// No description provided for @designCorner.
  ///
  /// In en, this message translates to:
  /// **'Corner radius'**
  String get designCorner;

  /// No description provided for @designReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace image'**
  String get designReplace;

  /// No description provided for @designFitCover.
  ///
  /// In en, this message translates to:
  /// **'Fill frame'**
  String get designFitCover;

  /// No description provided for @designFitContain.
  ///
  /// In en, this message translates to:
  /// **'Fit inside'**
  String get designFitContain;

  /// No description provided for @designFitStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get designFitStretch;

  /// No description provided for @designCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop from each side'**
  String get designCrop;

  /// No description provided for @designLockAspect.
  ///
  /// In en, this message translates to:
  /// **'Lock aspect ratio'**
  String get designLockAspect;

  /// No description provided for @designCenter.
  ///
  /// In en, this message translates to:
  /// **'Center on canvas'**
  String get designCenter;

  /// No description provided for @designReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get designReset;

  /// No description provided for @designTransparent.
  ///
  /// In en, this message translates to:
  /// **'Transparent background'**
  String get designTransparent;

  /// No description provided for @designGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get designGradient;

  /// No description provided for @designGradientColor.
  ///
  /// In en, this message translates to:
  /// **'Second color'**
  String get designGradientColor;

  /// No description provided for @designDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get designDirection;

  /// No description provided for @designBackgroundImage.
  ///
  /// In en, this message translates to:
  /// **'Background image'**
  String get designBackgroundImage;

  /// No description provided for @designScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get designScale;

  /// No description provided for @designRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove background image'**
  String get designRemoveImage;

  /// No description provided for @designToFront.
  ///
  /// In en, this message translates to:
  /// **'Bring to front'**
  String get designToFront;

  /// No description provided for @designToBack.
  ///
  /// In en, this message translates to:
  /// **'Send to back'**
  String get designToBack;

  /// No description provided for @designDistributeH.
  ///
  /// In en, this message translates to:
  /// **'Space horizontally'**
  String get designDistributeH;

  /// No description provided for @designDistributeV.
  ///
  /// In en, this message translates to:
  /// **'Space vertically'**
  String get designDistributeV;

  /// No description provided for @designGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get designGroup;

  /// No description provided for @designUngroup.
  ///
  /// In en, this message translates to:
  /// **'Ungroup'**
  String get designUngroup;

  /// No description provided for @designGrouped.
  ///
  /// In en, this message translates to:
  /// **'Grouped'**
  String get designGrouped;

  /// No description provided for @designFlipH.
  ///
  /// In en, this message translates to:
  /// **'Flip horizontally'**
  String get designFlipH;

  /// No description provided for @designFlipV.
  ///
  /// In en, this message translates to:
  /// **'Flip vertically'**
  String get designFlipV;

  /// No description provided for @designOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get designOpacity;

  /// No description provided for @designApplyOpacity.
  ///
  /// In en, this message translates to:
  /// **'Apply opacity'**
  String get designApplyOpacity;

  /// No description provided for @designRename.
  ///
  /// In en, this message translates to:
  /// **'Rename layer'**
  String get designRename;

  /// No description provided for @designSelectMore.
  ///
  /// In en, this message translates to:
  /// **'Add to selection'**
  String get designSelectMore;

  /// No description provided for @designHide.
  ///
  /// In en, this message translates to:
  /// **'Hide layer'**
  String get designHide;

  /// No description provided for @designShow.
  ///
  /// In en, this message translates to:
  /// **'Show layer'**
  String get designShow;

  /// No description provided for @designLock.
  ///
  /// In en, this message translates to:
  /// **'Lock layer'**
  String get designLock;

  /// No description provided for @designUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock layer'**
  String get designUnlock;

  /// No description provided for @designSnapOn.
  ///
  /// In en, this message translates to:
  /// **'Snapping on'**
  String get designSnapOn;

  /// No description provided for @designSnapOff.
  ///
  /// In en, this message translates to:
  /// **'Snapping off'**
  String get designSnapOff;

  /// No description provided for @designPreview.
  ///
  /// In en, this message translates to:
  /// **'Full preview'**
  String get designPreview;

  /// No description provided for @designSearchTemplates.
  ///
  /// In en, this message translates to:
  /// **'Search templates'**
  String get designSearchTemplates;

  /// No description provided for @designSearchBrands.
  ///
  /// In en, this message translates to:
  /// **'Search brands'**
  String get designSearchBrands;

  /// No description provided for @designAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get designAll;

  /// No description provided for @designFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get designFavorites;

  /// No description provided for @designRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get designRecent;

  /// No description provided for @designNoTemplates.
  ///
  /// In en, this message translates to:
  /// **'No matching templates.'**
  String get designNoTemplates;

  /// No description provided for @designUseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Use this template'**
  String get designUseTemplate;

  /// No description provided for @designTemplateBrand.
  ///
  /// In en, this message translates to:
  /// **'Works with Brand Kit colors and logo.'**
  String get designTemplateBrand;

  /// No description provided for @designCatBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get designCatBusiness;

  /// No description provided for @designCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get designCatFood;

  /// No description provided for @designCatCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get designCatCreator;

  /// No description provided for @designCatLifestyle.
  ///
  /// In en, this message translates to:
  /// **'Lifestyle'**
  String get designCatLifestyle;

  /// No description provided for @designCatBranding.
  ///
  /// In en, this message translates to:
  /// **'Branding'**
  String get designCatBranding;

  /// No description provided for @designBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank canvas'**
  String get designBlank;

  /// No description provided for @designFromTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start from a template'**
  String get designFromTemplate;

  /// No description provided for @designUseInSocial.
  ///
  /// In en, this message translates to:
  /// **'Use in a Social design'**
  String get designUseInSocial;

  /// No description provided for @designDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get designDescription;

  /// No description provided for @designRoles.
  ///
  /// In en, this message translates to:
  /// **'Color roles'**
  String get designRoles;

  /// No description provided for @designRolePrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary color'**
  String get designRolePrimary;

  /// No description provided for @designRoleSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary color'**
  String get designRoleSecondary;

  /// No description provided for @designRoleAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get designRoleAccent;

  /// No description provided for @designRoleNeutral.
  ///
  /// In en, this message translates to:
  /// **'Neutral color'**
  String get designRoleNeutral;

  /// No description provided for @designFromPalette.
  ///
  /// In en, this message translates to:
  /// **'From palette order'**
  String get designFromPalette;

  /// No description provided for @designMark.
  ///
  /// In en, this message translates to:
  /// **'Icon or brand mark'**
  String get designMark;

  /// No description provided for @designFromTemplateBody.
  ///
  /// In en, this message translates to:
  /// **'Editable layouts with your own text, photo and colors.'**
  String get designFromTemplateBody;

  /// No description provided for @designBlankBody.
  ///
  /// In en, this message translates to:
  /// **'Add text, shapes and images yourself.'**
  String get designBlankBody;

  /// No description provided for @designImageStored.
  ///
  /// In en, this message translates to:
  /// **'This design keeps the image at {width} × {height} px.'**
  String designImageStored(int width, int height);

  /// No description provided for @designUpscaled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 image is enlarged beyond its stored pixels at this size and may look soft.} other{{count} images are enlarged beyond their stored pixels at this size and may look soft.}}'**
  String designUpscaled(int count);

  /// No description provided for @designUpgradeLater.
  ///
  /// In en, this message translates to:
  /// **'This design opened as before. Lumora will try again to move its images into separate files next time. Check that the device has free storage.'**
  String get designUpgradeLater;

  /// No description provided for @storageDesignImages.
  ///
  /// In en, this message translates to:
  /// **'Design images and videos'**
  String get storageDesignImages;

  /// No description provided for @storageDesignImagesNote.
  ///
  /// In en, this message translates to:
  /// **'Original images in Social designs and videos in Video Studio. Removed only with their project.'**
  String get storageDesignImagesNote;

  /// No description provided for @storageDesignPreviews.
  ///
  /// In en, this message translates to:
  /// **'Design previews and video frames'**
  String get storageDesignPreviews;

  /// No description provided for @storageDesignPreviewsNote.
  ///
  /// In en, this message translates to:
  /// **'Smaller copies for editing. Rebuilt when a project opens.'**
  String get storageDesignPreviewsNote;

  /// No description provided for @clearPreviewsAction.
  ///
  /// In en, this message translates to:
  /// **'Clear previews'**
  String get clearPreviewsAction;

  /// No description provided for @previewsCleared.
  ///
  /// In en, this message translates to:
  /// **'Previews cleared. Originals were not changed.'**
  String get previewsCleared;

  /// No description provided for @designImagesMissing.
  ///
  /// In en, this message translates to:
  /// **'An image in this design is missing or damaged. It shows as a gray box. Replace or delete it to save changes and export.'**
  String get designImagesMissing;

  /// No description provided for @designReduceTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep a smaller copy?'**
  String get designReduceTitle;

  /// No description provided for @designReduceBody.
  ///
  /// In en, this message translates to:
  /// **'This image is {width} × {height} px, more than a Social design can keep. Lumora can keep a copy at {keptWidth} × {keptHeight} px. The exported file is not changed.'**
  String designReduceBody(int width, int height, int keptWidth, int keptHeight);

  /// No description provided for @designReduceAction.
  ///
  /// In en, this message translates to:
  /// **'Keep smaller copy'**
  String get designReduceAction;

  /// No description provided for @cmpStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Storage is not ready yet. Try again in a moment.'**
  String get cmpStorageUnavailable;

  /// No description provided for @cmpOpenAction.
  ///
  /// In en, this message translates to:
  /// **'Open campaigns'**
  String get cmpOpenAction;

  /// No description provided for @cmpStudioIntro.
  ///
  /// In en, this message translates to:
  /// **'Turn one product or a whole catalog into posts, stories and banners in several sizes. Everything is made on this device from layouts, not generative AI.'**
  String get cmpStudioIntro;

  /// No description provided for @cmpNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New campaign'**
  String get cmpNewTitle;

  /// No description provided for @cmpNewAction.
  ///
  /// In en, this message translates to:
  /// **'New campaign'**
  String get cmpNewAction;

  /// No description provided for @cmpNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Campaign name'**
  String get cmpNameLabel;

  /// No description provided for @cmpCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get cmpCreateAction;

  /// No description provided for @cmpSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Check free storage and try again.'**
  String get cmpSaveFailed;

  /// No description provided for @cmpRenameAction.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get cmpRenameAction;

  /// No description provided for @cmpDuplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get cmpDuplicateAction;

  /// No description provided for @cmpDuplicateNote.
  ///
  /// In en, this message translates to:
  /// **'Copies the brief, products and choices, not generated designs'**
  String get cmpDuplicateNote;

  /// No description provided for @cmpDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cmpDeleteAction;

  /// No description provided for @cmpSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get cmpSaveAction;

  /// No description provided for @cmpCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String cmpCopyName(String name);

  /// No description provided for @cmpDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String cmpDeleteTitle(String name);

  /// No description provided for @cmpDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The brief, catalog and campaign photos are deleted. Generated designs stay in Projects.'**
  String get cmpDeleteBody;

  /// No description provided for @cmpLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Campaigns couldn’t be read'**
  String get cmpLoadFailedTitle;

  /// No description provided for @cmpLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your files were not changed. Try again.'**
  String get cmpLoadFailedBody;

  /// No description provided for @cmpRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cmpRetryAction;

  /// No description provided for @cmpEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No campaigns yet'**
  String get cmpEmptyTitle;

  /// No description provided for @cmpEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a campaign, add your products, pick layouts and sizes, and Lumora makes every design for you to review.'**
  String get cmpEmptyBody;

  /// No description provided for @cmpSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search campaigns'**
  String get cmpSearchHint;

  /// No description provided for @cmpSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get cmpSortRecent;

  /// No description provided for @cmpSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cmpSortName;

  /// No description provided for @cmpNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches these filters.'**
  String get cmpNoMatch;

  /// No description provided for @cmpTooNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Made with a newer version'**
  String get cmpTooNewTitle;

  /// No description provided for @cmpTooNewBody.
  ///
  /// In en, this message translates to:
  /// **'Update Lumora to open this campaign. It was left unchanged.'**
  String get cmpTooNewBody;

  /// No description provided for @cmpDamagedTitle.
  ///
  /// In en, this message translates to:
  /// **'A campaign couldn’t be read'**
  String get cmpDamagedTitle;

  /// No description provided for @cmpDamagedBody.
  ///
  /// In en, this message translates to:
  /// **'Its files were left as they are. Other campaigns are not affected.'**
  String get cmpDamagedBody;

  /// No description provided for @cmpStatusInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Generation stopped when the app closed. Resume when ready.'**
  String get cmpStatusInterrupted;

  /// No description provided for @cmpStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get cmpStatusPaused;

  /// No description provided for @cmpStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 design failed} other{{count} designs failed}}'**
  String cmpStatusFailed(int count);

  /// No description provided for @cmpLibraryCounts.
  ///
  /// In en, this message translates to:
  /// **'{products, plural, =1{1 product} other{{products} products}}, {designs, plural, =1{1 design} other{{designs} designs}}'**
  String cmpLibraryCounts(int products, int designs);

  /// No description provided for @cmpUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String cmpUpdated(String date);

  /// No description provided for @cmpExportsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported once} other{Exported {count} times}}'**
  String cmpExportsCount(int count);

  /// No description provided for @cmpMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get cmpMoreActions;

  /// No description provided for @cmpCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cmpCancelAction;

  /// No description provided for @cmpSetupTab.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get cmpSetupTab;

  /// No description provided for @cmpResultsTab.
  ///
  /// In en, this message translates to:
  /// **'Results ({count})'**
  String cmpResultsTab(int count);

  /// No description provided for @cmpBriefStep.
  ///
  /// In en, this message translates to:
  /// **'Campaign brief'**
  String get cmpBriefStep;

  /// No description provided for @cmpBriefEmpty.
  ///
  /// In en, this message translates to:
  /// **'Business name, call to action and dates'**
  String get cmpBriefEmpty;

  /// No description provided for @cmpProductsStep.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get cmpProductsStep;

  /// No description provided for @cmpProductsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add products by hand or from a CSV'**
  String get cmpProductsEmpty;

  /// No description provided for @cmpProductsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product} other{{count} products}}, {photos} with a photo'**
  String cmpProductsSummary(int count, int photos);

  /// No description provided for @cmpBrandStep.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get cmpBrandStep;

  /// No description provided for @cmpBrandNone.
  ///
  /// In en, this message translates to:
  /// **'Pack colors, no brand'**
  String get cmpBrandNone;

  /// No description provided for @cmpPacksStep.
  ///
  /// In en, this message translates to:
  /// **'Layout packs'**
  String get cmpPacksStep;

  /// No description provided for @cmpPacksEmpty.
  ///
  /// In en, this message translates to:
  /// **'Choose one or more'**
  String get cmpPacksEmpty;

  /// No description provided for @cmpFormatsStep.
  ///
  /// In en, this message translates to:
  /// **'Sizes'**
  String get cmpFormatsStep;

  /// No description provided for @cmpFormatsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Square, story, banner and more'**
  String get cmpFormatsEmpty;

  /// No description provided for @cmpInterruptedNotice.
  ///
  /// In en, this message translates to:
  /// **'Generation stopped with {done} of {total} designs finished. Finished designs are kept; resume from Results.'**
  String cmpInterruptedNotice(int done, int total);

  /// No description provided for @cmpSetupIntro.
  ///
  /// In en, this message translates to:
  /// **'Work through the steps in order. You can come back and change anything before generating.'**
  String get cmpSetupIntro;

  /// No description provided for @cmpReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review designs'**
  String get cmpReviewAction;

  /// No description provided for @cmpNotReady.
  ///
  /// In en, this message translates to:
  /// **'Add a product with a photo, a layout pack and a size first.'**
  String get cmpNotReady;

  /// No description provided for @cmpObjectiveLaunch.
  ///
  /// In en, this message translates to:
  /// **'Product launch'**
  String get cmpObjectiveLaunch;

  /// No description provided for @cmpObjectiveFlashSale.
  ///
  /// In en, this message translates to:
  /// **'Flash sale'**
  String get cmpObjectiveFlashSale;

  /// No description provided for @cmpObjectiveSeasonal.
  ///
  /// In en, this message translates to:
  /// **'Seasonal promotion'**
  String get cmpObjectiveSeasonal;

  /// No description provided for @cmpObjectiveNewArrival.
  ///
  /// In en, this message translates to:
  /// **'New arrival'**
  String get cmpObjectiveNewArrival;

  /// No description provided for @cmpObjectiveAwareness.
  ///
  /// In en, this message translates to:
  /// **'Brand awareness'**
  String get cmpObjectiveAwareness;

  /// No description provided for @cmpObjectiveCatalog.
  ///
  /// In en, this message translates to:
  /// **'Product catalog'**
  String get cmpObjectiveCatalog;

  /// No description provided for @cmpObjectiveService.
  ///
  /// In en, this message translates to:
  /// **'Service promotion'**
  String get cmpObjectiveService;

  /// No description provided for @cmpObjectiveEvent.
  ///
  /// In en, this message translates to:
  /// **'Event promotion'**
  String get cmpObjectiveEvent;

  /// No description provided for @cmpNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get cmpNameRequired;

  /// No description provided for @cmpDatesInvalid.
  ///
  /// In en, this message translates to:
  /// **'The end date is before the start date.'**
  String get cmpDatesInvalid;

  /// No description provided for @cmpTextTooLong.
  ///
  /// In en, this message translates to:
  /// **'A field is longer than allowed. Shorten it and save again.'**
  String get cmpTextTooLong;

  /// No description provided for @cmpObjectiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Objective'**
  String get cmpObjectiveLabel;

  /// No description provided for @cmpBusinessLabel.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get cmpBusinessLabel;

  /// No description provided for @cmpCtaLabel.
  ///
  /// In en, this message translates to:
  /// **'Call to action'**
  String get cmpCtaLabel;

  /// No description provided for @cmpCtaHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown on the button, for example “Order on WhatsApp”'**
  String get cmpCtaHelp;

  /// No description provided for @cmpContactLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get cmpContactLabel;

  /// No description provided for @cmpPromoLabel.
  ///
  /// In en, this message translates to:
  /// **'Promotional text'**
  String get cmpPromoLabel;

  /// No description provided for @cmpPromoHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown as written in the badge, instead of a discount calculated from prices'**
  String get cmpPromoHelp;

  /// No description provided for @cmpDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get cmpDescriptionLabel;

  /// No description provided for @cmpCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get cmpCurrencyLabel;

  /// No description provided for @cmpCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'Products already have prices in this currency. Remove their prices to change it.'**
  String get cmpCurrencyLocked;

  /// No description provided for @cmpPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Campaign dates'**
  String get cmpPeriodLabel;

  /// No description provided for @cmpStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get cmpStartDate;

  /// No description provided for @cmpEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get cmpEndDate;

  /// No description provided for @cmpClearDates.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get cmpClearDates;

  /// No description provided for @cmpTermsLabel.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get cmpTermsLabel;

  /// No description provided for @cmpUsePacks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Use no packs} =1{Use 1 pack} other{Use {count} packs}}'**
  String cmpUsePacks(int count);

  /// No description provided for @cmpPacksIntro.
  ///
  /// In en, this message translates to:
  /// **'Each pack has its own layout for every size. Previews use your first product; the gray area is where its photo goes.'**
  String get cmpPacksIntro;

  /// No description provided for @cmpSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suits your objective'**
  String get cmpSuggested;

  /// No description provided for @cmpNeedsSalePrice.
  ///
  /// In en, this message translates to:
  /// **'Needs a promotional price or text'**
  String get cmpNeedsSalePrice;

  /// No description provided for @cmpCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom size'**
  String get cmpCustomTitle;

  /// No description provided for @cmpWidthLabel.
  ///
  /// In en, this message translates to:
  /// **'Width (px)'**
  String get cmpWidthLabel;

  /// No description provided for @cmpHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (px)'**
  String get cmpHeightLabel;

  /// No description provided for @cmpCustomInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use whole pixels from {min} to {max} on each side, up to 12 megapixels.'**
  String cmpCustomInvalid(int min, int max);

  /// No description provided for @cmpAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get cmpAddAction;

  /// No description provided for @cmpUseFormats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Use no sizes} =1{Use 1 size} other{Use {count} sizes}}'**
  String cmpUseFormats(int count);

  /// No description provided for @cmpFormatsIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose where the designs will be used. Each size gets its own layout instead of a stretched copy.'**
  String get cmpFormatsIntro;

  /// No description provided for @cmpCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom size'**
  String get cmpCustomLabel;

  /// No description provided for @cmpFormatsNote.
  ///
  /// In en, this message translates to:
  /// **'Sizes are common starting points, not requirements of any platform.'**
  String get cmpFormatsNote;

  /// No description provided for @cmpBrandPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a Brand Kit'**
  String get cmpBrandPick;

  /// No description provided for @cmpBrandPickNote.
  ///
  /// In en, this message translates to:
  /// **'Colors and logo are copied into this campaign'**
  String get cmpBrandPickNote;

  /// No description provided for @cmpBrandNoneNote.
  ///
  /// In en, this message translates to:
  /// **'Each pack keeps its own colors'**
  String get cmpBrandNoneNote;

  /// No description provided for @cmpDeleteProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 product?} other{Delete {count} products?}}'**
  String cmpDeleteProductsTitle(int count);

  /// No description provided for @cmpDeleteProductsBody.
  ///
  /// In en, this message translates to:
  /// **'Their photos are removed from this campaign.'**
  String get cmpDeleteProductsBody;

  /// No description provided for @cmpDeleteProductsUsed.
  ///
  /// In en, this message translates to:
  /// **'Their photos are removed from this campaign, and their designs are removed from Results. Designs you edited stay in Projects.'**
  String get cmpDeleteProductsUsed;

  /// No description provided for @cmpImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 product} other{Added {count} products}}'**
  String cmpImported(int count);

  /// No description provided for @cmpSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String cmpSelected(int count);

  /// No description provided for @cmpImportCsv.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get cmpImportCsv;

  /// No description provided for @cmpAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get cmpAddProduct;

  /// No description provided for @cmpCatalogEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get cmpCatalogEmptyTitle;

  /// No description provided for @cmpCatalogEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a product with its photo and price, or paste a CSV from a spreadsheet.'**
  String get cmpCatalogEmptyBody;

  /// No description provided for @cmpSearchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search name or SKU'**
  String get cmpSearchProducts;

  /// No description provided for @cmpSortAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get cmpSortAdded;

  /// No description provided for @cmpSortPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get cmpSortPrice;

  /// No description provided for @cmpAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get cmpAllCategories;

  /// No description provided for @cmpCatalogFull.
  ///
  /// In en, this message translates to:
  /// **'A campaign holds up to {max} products.'**
  String cmpCatalogFull(int max);

  /// No description provided for @cmpNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get cmpNoPhoto;

  /// No description provided for @cmpPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter digits only, for example 25000 or 25.000.'**
  String get cmpPriceInvalid;

  /// No description provided for @cmpSaleAbovePrice.
  ///
  /// In en, this message translates to:
  /// **'The promotional price is higher than the regular price.'**
  String get cmpSaleAbovePrice;

  /// No description provided for @cmpAddProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get cmpAddProductTitle;

  /// No description provided for @cmpEditProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get cmpEditProduct;

  /// No description provided for @cmpProductPhoto.
  ///
  /// In en, this message translates to:
  /// **'Product photo'**
  String get cmpProductPhoto;

  /// No description provided for @cmpPhotoNote.
  ///
  /// In en, this message translates to:
  /// **'The original file is kept at full quality. A transparent PNG cutout from Product Studio works best.'**
  String get cmpPhotoNote;

  /// No description provided for @cmpChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get cmpChoosePhoto;

  /// No description provided for @cmpReplacePhoto.
  ///
  /// In en, this message translates to:
  /// **'Replace photo'**
  String get cmpReplacePhoto;

  /// No description provided for @cmpProductNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get cmpProductNameLabel;

  /// No description provided for @cmpSkuLabel.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get cmpSkuLabel;

  /// No description provided for @cmpCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get cmpCategoryLabel;

  /// No description provided for @cmpPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Regular price ({currency})'**
  String cmpPriceLabel(String currency);

  /// No description provided for @cmpSalePriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Promotional price ({currency})'**
  String cmpSalePriceLabel(String currency);

  /// No description provided for @cmpDiscountNone.
  ///
  /// In en, this message translates to:
  /// **'Leave empty when there is no promotion'**
  String get cmpDiscountNone;

  /// No description provided for @cmpDiscountDerived.
  ///
  /// In en, this message translates to:
  /// **'Shown as {percent}% off, calculated from the two prices'**
  String cmpDiscountDerived(int percent);

  /// No description provided for @cmpProductCtaHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional; replaces the campaign’s call to action for this product'**
  String get cmpProductCtaHelp;

  /// No description provided for @cmpAvailabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get cmpAvailabilityLabel;

  /// No description provided for @cmpCsvMissingName.
  ///
  /// In en, this message translates to:
  /// **'name is empty'**
  String get cmpCsvMissingName;

  /// No description provided for @cmpCsvPrice.
  ///
  /// In en, this message translates to:
  /// **'price is not a number'**
  String get cmpCsvPrice;

  /// No description provided for @cmpCsvSalePrice.
  ///
  /// In en, this message translates to:
  /// **'sale_price is not a number'**
  String get cmpCsvSalePrice;

  /// No description provided for @cmpCsvCurrency.
  ///
  /// In en, this message translates to:
  /// **'currency is not {code}'**
  String cmpCsvCurrency(String code);

  /// No description provided for @cmpCsvDuplicate.
  ///
  /// In en, this message translates to:
  /// **'SKU appears earlier in the file'**
  String get cmpCsvDuplicate;

  /// No description provided for @cmpCsvTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This text is larger than 512 KB. Split it into smaller files.'**
  String get cmpCsvTooLarge;

  /// No description provided for @cmpCsvTooManyRows.
  ///
  /// In en, this message translates to:
  /// **'Import up to {max} rows at a time.'**
  String cmpCsvTooManyRows(int max);

  /// No description provided for @cmpCsvQuote.
  ///
  /// In en, this message translates to:
  /// **'A quoted value is not closed near line {line}.'**
  String cmpCsvQuote(int line);

  /// No description provided for @cmpCsvNoName.
  ///
  /// In en, this message translates to:
  /// **'The first row needs a name column.'**
  String get cmpCsvNoName;

  /// No description provided for @cmpCsvColumns.
  ///
  /// In en, this message translates to:
  /// **'A column name appears twice in the first row.'**
  String get cmpCsvColumns;

  /// No description provided for @cmpCsvEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no rows to import.'**
  String get cmpCsvEmpty;

  /// No description provided for @cmpCsvIntro.
  ///
  /// In en, this message translates to:
  /// **'Paste CSV text from a spreadsheet. The first row names the columns: {columns}. Only name is required.'**
  String cmpCsvIntro(String columns);

  /// No description provided for @cmpPasteCsv.
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get cmpPasteCsv;

  /// No description provided for @cmpCopyExample.
  ///
  /// In en, this message translates to:
  /// **'Copy example CSV'**
  String get cmpCopyExample;

  /// No description provided for @cmpExampleCopied.
  ///
  /// In en, this message translates to:
  /// **'Example copied. Paste it into a spreadsheet to start.'**
  String get cmpExampleCopied;

  /// No description provided for @cmpCsvTextLabel.
  ///
  /// In en, this message translates to:
  /// **'CSV text'**
  String get cmpCsvTextLabel;

  /// No description provided for @cmpCsvSafety.
  ///
  /// In en, this message translates to:
  /// **'Values are read as plain text. Formulas are not calculated and links are not opened.'**
  String get cmpCsvSafety;

  /// No description provided for @cmpCsvSummary.
  ///
  /// In en, this message translates to:
  /// **'{valid} ready, {invalid} with problems'**
  String cmpCsvSummary(int valid, int invalid);

  /// No description provided for @cmpCsvIgnored.
  ///
  /// In en, this message translates to:
  /// **'Ignored columns: {columns}'**
  String cmpCsvIgnored(String columns);

  /// No description provided for @cmpCsvUpdateExisting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Update 1 product with the same SKU} other{Update {count} products with the same SKU}}'**
  String cmpCsvUpdateExisting(int count);

  /// No description provided for @cmpCsvUpdateNote.
  ///
  /// In en, this message translates to:
  /// **'Off: rows with an SKU already in the catalog are skipped. Photos are kept either way.'**
  String get cmpCsvUpdateNote;

  /// No description provided for @cmpCsvRow.
  ///
  /// In en, this message translates to:
  /// **'Line {line}'**
  String cmpCsvRow(int line);

  /// No description provided for @cmpCsvExisting.
  ///
  /// In en, this message translates to:
  /// **'Line {line}, SKU already in the catalog'**
  String cmpCsvExisting(int line);

  /// No description provided for @cmpCsvAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to add} =1{Add 1 product} other{Add {count} products}}'**
  String cmpCsvAdd(int count);

  /// No description provided for @cmpCsvPhotosLater.
  ///
  /// In en, this message translates to:
  /// **'Add photos afterwards from each product. Image links in the file are never downloaded.'**
  String get cmpCsvPhotosLater;

  /// No description provided for @cmpMissingPhoto.
  ///
  /// In en, this message translates to:
  /// **'a photo'**
  String get cmpMissingPhoto;

  /// No description provided for @cmpMissingPrice.
  ///
  /// In en, this message translates to:
  /// **'a price'**
  String get cmpMissingPrice;

  /// No description provided for @cmpMissingDiscount.
  ///
  /// In en, this message translates to:
  /// **'a promotional price or text'**
  String get cmpMissingDiscount;

  /// No description provided for @cmpPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Review before generating'**
  String get cmpPlanTitle;

  /// No description provided for @cmpPlanCounts.
  ///
  /// In en, this message translates to:
  /// **'{products, plural, =1{1 product} other{{products} products}} with photos, {packs, plural, =1{1 pack} other{{packs} packs}}, {sizes, plural, =1{1 size} other{{sizes} sizes}}'**
  String cmpPlanCounts(int products, int packs, int sizes);

  /// No description provided for @cmpPlanNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new designs} =1{1 design to make} other{{count} designs to make}}'**
  String cmpPlanNew(int count);

  /// No description provided for @cmpPlanExisting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 design already exists and is kept} other{{count} designs already exist and are kept}}'**
  String cmpPlanExisting(int count);

  /// No description provided for @cmpPlanStorage.
  ///
  /// In en, this message translates to:
  /// **'About {size} of storage'**
  String cmpPlanStorage(String size);

  /// No description provided for @cmpPlanFree.
  ///
  /// In en, this message translates to:
  /// **'{size} free on this device'**
  String cmpPlanFree(String size);

  /// No description provided for @cmpPlanOneAtATime.
  ///
  /// In en, this message translates to:
  /// **'Designs are made one at a time while this screen is open. If the app closes, finished designs are kept and you can resume.'**
  String get cmpPlanOneAtATime;

  /// No description provided for @cmpPlanLarge.
  ///
  /// In en, this message translates to:
  /// **'This is more than {count} designs, so you’ll be asked to confirm.'**
  String cmpPlanLarge(int count);

  /// No description provided for @cmpPlanOverLimit.
  ///
  /// In en, this message translates to:
  /// **'A campaign holds up to {max} designs. Choose fewer products, packs or sizes.'**
  String cmpPlanOverLimit(int max);

  /// No description provided for @cmpPlanNoSpace.
  ///
  /// In en, this message translates to:
  /// **'There isn’t enough free storage. Free some space, then review again.'**
  String get cmpPlanNoSpace;

  /// No description provided for @cmpPlanBlocked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 combination is skipped} other{{count} combinations are skipped}}'**
  String cmpPlanBlocked(int count);

  /// No description provided for @cmpPlanNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs {fields}'**
  String cmpPlanNeeds(String fields);

  /// No description provided for @cmpGenerateAction.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to generate} =1{Generate 1 design} other{Generate {count} designs}}'**
  String cmpGenerateAction(int count);

  /// No description provided for @cmpLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'Generate {count} designs?'**
  String cmpLargeTitle(int count);

  /// No description provided for @cmpLargeBody.
  ///
  /// In en, this message translates to:
  /// **'This can take several minutes and uses storage for each design. Keep the screen open; you can pause between designs.'**
  String get cmpLargeBody;

  /// No description provided for @cmpProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Generating designs'**
  String get cmpProgressTitle;

  /// No description provided for @cmpProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String cmpProgressCount(int done, int total);

  /// No description provided for @cmpProgressNow.
  ///
  /// In en, this message translates to:
  /// **'Now: {product}, {format}, {pack}'**
  String cmpProgressNow(String product, String format, String pack);

  /// No description provided for @cmpProgressFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 design failed} other{{count} designs failed}}'**
  String cmpProgressFailed(int count);

  /// No description provided for @cmpProgressStayNote.
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open. Pausing or leaving stops after the current design.'**
  String get cmpProgressStayNote;

  /// No description provided for @cmpProgressPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused. Finished designs are saved.'**
  String get cmpProgressPaused;

  /// No description provided for @cmpProgressCancelled.
  ///
  /// In en, this message translates to:
  /// **'Stopped. Finished designs are saved; the rest are still queued.'**
  String get cmpProgressCancelled;

  /// No description provided for @cmpProgressStorage.
  ///
  /// In en, this message translates to:
  /// **'Stopped because the campaign couldn’t be saved. Free some storage, then resume.'**
  String get cmpProgressStorage;

  /// No description provided for @cmpProgressDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 design is ready to review} other{{count} designs are ready to review}}'**
  String cmpProgressDone(int count);

  /// No description provided for @cmpPauseAction.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get cmpPauseAction;

  /// No description provided for @cmpCancelRunAction.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get cmpCancelRunAction;

  /// No description provided for @cmpResumeAction.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get cmpResumeAction;

  /// No description provided for @cmpRetryFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Retry {count} failed'**
  String cmpRetryFailedAction(int count);

  /// No description provided for @cmpSkipFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Skip failed'**
  String get cmpSkipFailedAction;

  /// No description provided for @cmpSeeResults.
  ///
  /// In en, this message translates to:
  /// **'See results'**
  String get cmpSeeResults;

  /// No description provided for @cmpStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get cmpStatusDraft;

  /// No description provided for @cmpStatusGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get cmpStatusGenerated;

  /// No description provided for @cmpStatusEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get cmpStatusEdited;

  /// No description provided for @cmpStatusExported.
  ///
  /// In en, this message translates to:
  /// **'Exported'**
  String get cmpStatusExported;

  /// No description provided for @cmpStatusFailedItem.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get cmpStatusFailedItem;

  /// No description provided for @cmpReplaceEditedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Replace 1 edited design?} other{Replace {count} edited designs?}}'**
  String cmpReplaceEditedTitle(int count);

  /// No description provided for @cmpReplaceEditedBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes to these designs will be lost. To keep them, make a copy first from the design preview.'**
  String get cmpReplaceEditedBody;

  /// No description provided for @cmpReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get cmpReplaceAction;

  /// No description provided for @cmpRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 design?} other{Remove {count} designs?}}'**
  String cmpRemoveTitle(int count);

  /// No description provided for @cmpRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Designs you haven’t edited are deleted. Edited designs stay in Projects.'**
  String get cmpRemoveBody;

  /// No description provided for @cmpRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cmpRemoveAction;

  /// No description provided for @cmpRemoveKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 edited design was kept in Projects} other{{count} edited designs were kept in Projects}}'**
  String cmpRemoveKept(int count);

  /// No description provided for @cmpResultsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No designs yet'**
  String get cmpResultsEmptyTitle;

  /// No description provided for @cmpResultsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Finish the setup steps, then review and generate.'**
  String get cmpResultsEmptyBody;

  /// No description provided for @cmpQueuedNotice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 design is waiting to be generated} other{{count} designs are waiting to be generated}}'**
  String cmpQueuedNotice(int count);

  /// No description provided for @cmpFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get cmpFilterStatus;

  /// No description provided for @cmpFilterFormat.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get cmpFilterFormat;

  /// No description provided for @cmpFilterPack.
  ///
  /// In en, this message translates to:
  /// **'Pack'**
  String get cmpFilterPack;

  /// No description provided for @cmpFilterProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get cmpFilterProduct;

  /// No description provided for @cmpListView.
  ///
  /// In en, this message translates to:
  /// **'Show as list'**
  String get cmpListView;

  /// No description provided for @cmpGridView.
  ///
  /// In en, this message translates to:
  /// **'Show as grid'**
  String get cmpGridView;

  /// No description provided for @cmpClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get cmpClearSelection;

  /// No description provided for @cmpRegenerateAction.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get cmpRegenerateAction;

  /// No description provided for @cmpExportSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 design} other{Export {count} designs}}'**
  String cmpExportSelected(int count);

  /// No description provided for @cmpExportAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to export yet} =1{Export 1 design} other{Export all {count} designs}}'**
  String cmpExportAll(int count);

  /// No description provided for @cmpTextFit.
  ///
  /// In en, this message translates to:
  /// **'text reduced'**
  String get cmpTextFit;

  /// No description provided for @cmpTextFitNote.
  ///
  /// In en, this message translates to:
  /// **'Some text is long for its space. It was made smaller and may still need a check in the editor.'**
  String get cmpTextFitNote;

  /// No description provided for @cmpFailedCode.
  ///
  /// In en, this message translates to:
  /// **'Last attempt failed ({code}).'**
  String cmpFailedCode(String code);

  /// No description provided for @cmpEditDesign.
  ///
  /// In en, this message translates to:
  /// **'Edit in Social Studio'**
  String get cmpEditDesign;

  /// No description provided for @cmpMakeCopy.
  ///
  /// In en, this message translates to:
  /// **'Make an independent copy'**
  String get cmpMakeCopy;

  /// No description provided for @cmpCopyMade.
  ///
  /// In en, this message translates to:
  /// **'Copy saved in Projects'**
  String get cmpCopyMade;

  /// No description provided for @cmpEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edits are saved to this design. Regenerating asks first before replacing an edited design.'**
  String get cmpEditNote;

  /// No description provided for @cmpExportTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 design} other{Export {count} designs}}'**
  String cmpExportTitle(int count);

  /// No description provided for @cmpPngNote.
  ///
  /// In en, this message translates to:
  /// **'PNG keeps transparency and full detail.'**
  String get cmpPngNote;

  /// No description provided for @cmpJpegNote.
  ///
  /// In en, this message translates to:
  /// **'JPEG files are smaller. Transparent areas get the background below.'**
  String get cmpJpegNote;

  /// No description provided for @cmpJpegBackground.
  ///
  /// In en, this message translates to:
  /// **'Background for transparent areas'**
  String get cmpJpegBackground;

  /// No description provided for @cmpWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get cmpWhite;

  /// No description provided for @cmpBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get cmpBlack;

  /// No description provided for @cmpBrandColor.
  ///
  /// In en, this message translates to:
  /// **'Brand color'**
  String get cmpBrandColor;

  /// No description provided for @cmpQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality {value}'**
  String cmpQuality(int value);

  /// No description provided for @cmpZipToggle.
  ///
  /// In en, this message translates to:
  /// **'Also make a ZIP'**
  String get cmpZipToggle;

  /// No description provided for @cmpZipNote.
  ///
  /// In en, this message translates to:
  /// **'One file with a folder per size, for sharing'**
  String get cmpZipNote;

  /// No description provided for @cmpExportSizeNote.
  ///
  /// In en, this message translates to:
  /// **'Each design exports at its own size from the original photos, one at a time.'**
  String get cmpExportSizeNote;

  /// No description provided for @cmpExportStart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 design} other{Export {count} designs}}'**
  String cmpExportStart(int count);

  /// No description provided for @cmpErrorMemory.
  ///
  /// In en, this message translates to:
  /// **'Not enough memory for a design at this size'**
  String get cmpErrorMemory;

  /// No description provided for @cmpErrorStorage.
  ///
  /// In en, this message translates to:
  /// **'Not enough free storage'**
  String get cmpErrorStorage;

  /// No description provided for @cmpErrorUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This format isn’t available on this device'**
  String get cmpErrorUnsupported;

  /// No description provided for @cmpErrorMissing.
  ///
  /// In en, this message translates to:
  /// **'A design or its photo is missing'**
  String get cmpErrorMissing;

  /// No description provided for @cmpErrorExport.
  ///
  /// In en, this message translates to:
  /// **'The file couldn’t be written'**
  String get cmpErrorExport;

  /// No description provided for @cmpShareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sharing isn’t available here.'**
  String get cmpShareUnavailable;

  /// No description provided for @cmpExportingTitle.
  ///
  /// In en, this message translates to:
  /// **'Exporting'**
  String get cmpExportingTitle;

  /// No description provided for @cmpExportSummary.
  ///
  /// In en, this message translates to:
  /// **'Export summary'**
  String get cmpExportSummary;

  /// No description provided for @cmpZipping.
  ///
  /// In en, this message translates to:
  /// **'Making the ZIP…'**
  String get cmpZipping;

  /// No description provided for @cmpExportDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} exported'**
  String cmpExportDone(int done, int total);

  /// No description provided for @cmpExportBytes.
  ///
  /// In en, this message translates to:
  /// **'{size} in total'**
  String cmpExportBytes(String size);

  /// No description provided for @cmpExportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Stopped. Files finished before stopping are kept.'**
  String get cmpExportCancelled;

  /// No description provided for @cmpExportFailures.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 design wasn’t exported:} other{{count} designs weren’t exported:}}'**
  String cmpExportFailures(int count);

  /// No description provided for @cmpZipReady.
  ///
  /// In en, this message translates to:
  /// **'ZIP ready, {size}'**
  String cmpZipReady(String size);

  /// No description provided for @cmpZipFailed.
  ///
  /// In en, this message translates to:
  /// **'The ZIP couldn’t be made. The separate files are ready.'**
  String get cmpZipFailed;

  /// No description provided for @cmpSaveGallery.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Save 1 image to gallery} other{Save {count} images to gallery}}'**
  String cmpSaveGallery(int count);

  /// No description provided for @cmpGallerySaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Saved 1 image to Pictures/Lumora} other{Saved {count} images to Pictures/Lumora}}'**
  String cmpGallerySaved(int count);

  /// No description provided for @cmpGalleryPartial.
  ///
  /// In en, this message translates to:
  /// **'Saved {saved}; {failed} couldn’t be saved. Try again for the rest.'**
  String cmpGalleryPartial(int saved, int failed);

  /// No description provided for @cmpShareZip.
  ///
  /// In en, this message translates to:
  /// **'Share ZIP'**
  String get cmpShareZip;

  /// No description provided for @cmpShareOne.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get cmpShareOne;

  /// No description provided for @cmpShareNote.
  ///
  /// In en, this message translates to:
  /// **'Lumora opens the share sheet; it doesn’t post anything for you.'**
  String get cmpShareNote;

  /// No description provided for @vidStartAction.
  ///
  /// In en, this message translates to:
  /// **'Edit a video'**
  String get vidStartAction;

  /// No description provided for @vidEarlyAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Import a video from this device, trim and arrange clips, then export an MP4. Everything runs offline. Color, music, titles and speed aren’t included yet.'**
  String get vidEarlyAccessBody;

  /// No description provided for @vidImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a video'**
  String get vidImportTitle;

  /// No description provided for @vidImportIntro.
  ///
  /// In en, this message translates to:
  /// **'Up to {size} and {minutes} minutes. Lumora copies the video into its private storage, so the original is never changed.'**
  String vidImportIntro(String size, int minutes);

  /// No description provided for @vidImportGallery.
  ///
  /// In en, this message translates to:
  /// **'Video gallery'**
  String get vidImportGallery;

  /// No description provided for @vidImportGalleryBody.
  ///
  /// In en, this message translates to:
  /// **'Android’s picker shares only the video you choose.'**
  String get vidImportGalleryBody;

  /// No description provided for @vidImportPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'No storage permission is needed and nothing is uploaded. Deleting the project deletes the copy; your gallery stays as it is.'**
  String get vidImportPrivacyBody;

  /// No description provided for @vidCopying.
  ///
  /// In en, this message translates to:
  /// **'Copying video…'**
  String get vidCopying;

  /// No description provided for @vidCopyingOf.
  ///
  /// In en, this message translates to:
  /// **'Copied {copied} of {total}'**
  String vidCopyingOf(String copied, String total);

  /// No description provided for @vidCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {copied}'**
  String vidCopied(String copied);

  /// No description provided for @vidInspecting.
  ///
  /// In en, this message translates to:
  /// **'Reading the video…'**
  String get vidInspecting;

  /// No description provided for @vidChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another video'**
  String get vidChooseAnother;

  /// No description provided for @vidReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the video'**
  String get vidReviewTitle;

  /// No description provided for @vidCreateProject.
  ///
  /// In en, this message translates to:
  /// **'Start editing'**
  String get vidCreateProject;

  /// No description provided for @vidAddThisClip.
  ///
  /// In en, this message translates to:
  /// **'Add to timeline'**
  String get vidAddThisClip;

  /// No description provided for @vidFrameLabel.
  ///
  /// In en, this message translates to:
  /// **'Frame from {name}'**
  String vidFrameLabel(String name);

  /// No description provided for @vidInfoDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get vidInfoDuration;

  /// No description provided for @vidInfoSize.
  ///
  /// In en, this message translates to:
  /// **'Frame size'**
  String get vidInfoSize;

  /// No description provided for @vidInfoFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get vidInfoFps;

  /// No description provided for @vidInfoFpsValue.
  ///
  /// In en, this message translates to:
  /// **'{fps} fps'**
  String vidInfoFpsValue(String fps);

  /// No description provided for @vidInfoVideo.
  ///
  /// In en, this message translates to:
  /// **'Video format'**
  String get vidInfoVideo;

  /// No description provided for @vidInfoAudio.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get vidInfoAudio;

  /// No description provided for @vidInfoAudioValue.
  ///
  /// In en, this message translates to:
  /// **'{codec}, {channels} ch, {rate} kHz'**
  String vidInfoAudioValue(String codec, String channels, String rate);

  /// No description provided for @vidInfoNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No sound'**
  String get vidInfoNoAudio;

  /// No description provided for @vidInfoAudioUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device can’t decode the sound ({codec}). The clip will be silent.'**
  String vidInfoAudioUnsupported(String codec);

  /// No description provided for @vidInfoColor.
  ///
  /// In en, this message translates to:
  /// **'Color range'**
  String get vidInfoColor;

  /// No description provided for @vidInfoHdr.
  ///
  /// In en, this message translates to:
  /// **'HDR. Exports are converted to standard range.'**
  String get vidInfoHdr;

  /// No description provided for @vidInfoSdr.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get vidInfoSdr;

  /// No description provided for @vidInfoFileSize.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get vidInfoFileSize;

  /// No description provided for @vidUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get vidUnknown;

  /// No description provided for @vidErrorUnreadableTitle.
  ///
  /// In en, this message translates to:
  /// **'This file can’t be read'**
  String get vidErrorUnreadableTitle;

  /// No description provided for @vidErrorUnreadableBody.
  ///
  /// In en, this message translates to:
  /// **'It may be damaged or incomplete. Try playing it in your gallery first.'**
  String get vidErrorUnreadableBody;

  /// No description provided for @vidErrorNoVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'There’s no video in this file'**
  String get vidErrorNoVideoTitle;

  /// No description provided for @vidErrorNoVideoBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a file with a picture track.'**
  String get vidErrorNoVideoBody;

  /// No description provided for @vidErrorProtectedTitle.
  ///
  /// In en, this message translates to:
  /// **'This video is copy-protected'**
  String get vidErrorProtectedTitle;

  /// No description provided for @vidErrorProtectedBody.
  ///
  /// In en, this message translates to:
  /// **'Protected videos can’t be edited.'**
  String get vidErrorProtectedBody;

  /// No description provided for @vidErrorCodecTitle.
  ///
  /// In en, this message translates to:
  /// **'This device can’t play this video'**
  String get vidErrorCodecTitle;

  /// No description provided for @vidErrorCodecBody.
  ///
  /// In en, this message translates to:
  /// **'It has no decoder for this format or size. MP4 with H.264 works on most devices.'**
  String get vidErrorCodecBody;

  /// No description provided for @vidErrorHdrTitle.
  ///
  /// In en, this message translates to:
  /// **'HDR needs Android 10'**
  String get vidErrorHdrTitle;

  /// No description provided for @vidErrorHdrBody.
  ///
  /// In en, this message translates to:
  /// **'This Android version can’t convert HDR for export. Record or save the video in standard range.'**
  String get vidErrorHdrBody;

  /// No description provided for @vidErrorShortTitle.
  ///
  /// In en, this message translates to:
  /// **'This video is too short'**
  String get vidErrorShortTitle;

  /// No description provided for @vidErrorShortBody.
  ///
  /// In en, this message translates to:
  /// **'A clip needs at least 0.1 seconds.'**
  String get vidErrorShortBody;

  /// No description provided for @vidErrorLongTitle.
  ///
  /// In en, this message translates to:
  /// **'This video is too long'**
  String get vidErrorLongTitle;

  /// No description provided for @vidErrorLongBody.
  ///
  /// In en, this message translates to:
  /// **'The limit is {minutes} minutes. Trim it in another app first.'**
  String vidErrorLongBody(int minutes);

  /// No description provided for @vidErrorFrameTitle.
  ///
  /// In en, this message translates to:
  /// **'This video’s frame is too large'**
  String get vidErrorFrameTitle;

  /// No description provided for @vidErrorFrameBody.
  ///
  /// In en, this message translates to:
  /// **'Videos up to 4K are supported.'**
  String get vidErrorFrameBody;

  /// No description provided for @vidErrorFileTitle.
  ///
  /// In en, this message translates to:
  /// **'This file is too large'**
  String get vidErrorFileTitle;

  /// No description provided for @vidErrorFileBody.
  ///
  /// In en, this message translates to:
  /// **'The limit is {size}.'**
  String vidErrorFileBody(String size);

  /// No description provided for @vidErrorPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Android blocked access'**
  String get vidErrorPermissionTitle;

  /// No description provided for @vidErrorPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the video again to give Lumora access.'**
  String get vidErrorPermissionBody;

  /// No description provided for @vidErrorInaccessibleTitle.
  ///
  /// In en, this message translates to:
  /// **'The video isn’t available'**
  String get vidErrorInaccessibleTitle;

  /// No description provided for @vidErrorInaccessibleBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been moved, deleted, or stored only in the cloud.'**
  String get vidErrorInaccessibleBody;

  /// No description provided for @vidErrorStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space'**
  String get vidErrorStorageTitle;

  /// No description provided for @vidErrorStorageBody.
  ///
  /// In en, this message translates to:
  /// **'Lumora needs room for a copy and keeps 256 MB free. Free up space, then try again.'**
  String get vidErrorStorageBody;

  /// No description provided for @vidErrorInterruptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Copying was interrupted'**
  String get vidErrorInterruptedTitle;

  /// No description provided for @vidErrorInterruptedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved. Try again.'**
  String get vidErrorInterruptedBody;

  /// No description provided for @vidErrorPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'The picker didn’t open'**
  String get vidErrorPickerTitle;

  /// No description provided for @vidErrorPickerBody.
  ///
  /// In en, this message translates to:
  /// **'Try the other source.'**
  String get vidErrorPickerBody;

  /// No description provided for @vidErrorFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The video couldn’t be opened'**
  String get vidErrorFailedTitle;

  /// No description provided for @vidErrorFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your original is unchanged. Try again.'**
  String get vidErrorFailedBody;

  /// No description provided for @vidPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get vidPlay;

  /// No description provided for @vidPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get vidPause;

  /// No description provided for @vidTimeOf.
  ///
  /// In en, this message translates to:
  /// **'{time} of {total}'**
  String vidTimeOf(String time, String total);

  /// No description provided for @vidPlayhead.
  ///
  /// In en, this message translates to:
  /// **'Playhead'**
  String get vidPlayhead;

  /// No description provided for @vidZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in timeline'**
  String get vidZoomIn;

  /// No description provided for @vidZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out timeline'**
  String get vidZoomOut;

  /// No description provided for @vidClipLabel.
  ///
  /// In en, this message translates to:
  /// **'Clip {number} of {count}, {name}, {length}'**
  String vidClipLabel(int number, int count, String name, String length);

  /// No description provided for @vidMutedLabel.
  ///
  /// In en, this message translates to:
  /// **'muted'**
  String get vidMutedLabel;

  /// No description provided for @vidStartHandle.
  ///
  /// In en, this message translates to:
  /// **'Clip start'**
  String get vidStartHandle;

  /// No description provided for @vidEndHandle.
  ///
  /// In en, this message translates to:
  /// **'Clip end'**
  String get vidEndHandle;

  /// No description provided for @vidToolAdd.
  ///
  /// In en, this message translates to:
  /// **'Add clip'**
  String get vidToolAdd;

  /// No description provided for @vidToolSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get vidToolSplit;

  /// No description provided for @vidToolTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get vidToolTrim;

  /// No description provided for @vidToolFrame.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get vidToolFrame;

  /// No description provided for @vidToolVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get vidToolVolume;

  /// No description provided for @vidToolCanvas.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get vidToolCanvas;

  /// No description provided for @vidToolDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get vidToolDuplicate;

  /// No description provided for @vidToolEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get vidToolEarlier;

  /// No description provided for @vidToolLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get vidToolLater;

  /// No description provided for @vidToolDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get vidToolDelete;

  /// No description provided for @vidSelectClip.
  ///
  /// In en, this message translates to:
  /// **'Select a clip in the timeline to use this tool.'**
  String get vidSelectClip;

  /// No description provided for @vidTrimStart.
  ///
  /// In en, this message translates to:
  /// **'Start in the original'**
  String get vidTrimStart;

  /// No description provided for @vidTrimEnd.
  ///
  /// In en, this message translates to:
  /// **'End in the original'**
  String get vidTrimEnd;

  /// No description provided for @vidTrimLength.
  ///
  /// In en, this message translates to:
  /// **'Clip length {length}'**
  String vidTrimLength(String length);

  /// No description provided for @vidTrimNote.
  ///
  /// In en, this message translates to:
  /// **'Trimmed footage stays in the project so you can bring it back. It’s left out of exports.'**
  String get vidTrimNote;

  /// No description provided for @vidEarlierStep.
  ///
  /// In en, this message translates to:
  /// **'{label}: 0.1 seconds earlier'**
  String vidEarlierStep(String label);

  /// No description provided for @vidLaterStep.
  ///
  /// In en, this message translates to:
  /// **'{label}: 0.1 seconds later'**
  String vidLaterStep(String label);

  /// No description provided for @vidStartHere.
  ///
  /// In en, this message translates to:
  /// **'Start at playhead'**
  String get vidStartHere;

  /// No description provided for @vidEndHere.
  ///
  /// In en, this message translates to:
  /// **'End at playhead'**
  String get vidEndHere;

  /// No description provided for @vidCropShape.
  ///
  /// In en, this message translates to:
  /// **'Crop shape'**
  String get vidCropShape;

  /// No description provided for @vidCropWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole frame'**
  String get vidCropWhole;

  /// No description provided for @vidCropHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the corners on the preview, or use the sliders.'**
  String get vidCropHint;

  /// No description provided for @vidCropLeft.
  ///
  /// In en, this message translates to:
  /// **'Left edge'**
  String get vidCropLeft;

  /// No description provided for @vidCropTop.
  ///
  /// In en, this message translates to:
  /// **'Top edge'**
  String get vidCropTop;

  /// No description provided for @vidCropRight.
  ///
  /// In en, this message translates to:
  /// **'Right edge'**
  String get vidCropRight;

  /// No description provided for @vidCropBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom edge'**
  String get vidCropBottom;

  /// No description provided for @vidRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate 90°'**
  String get vidRotate;

  /// No description provided for @vidReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get vidReset;

  /// No description provided for @vidVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Clip volume'**
  String get vidVolumeLabel;

  /// No description provided for @vidMute.
  ///
  /// In en, this message translates to:
  /// **'Mute clip'**
  String get vidMute;

  /// No description provided for @vidNoAudioNote.
  ///
  /// In en, this message translates to:
  /// **'This clip has no sound.'**
  String get vidNoAudioNote;

  /// No description provided for @vidVolumeNote.
  ///
  /// In en, this message translates to:
  /// **'100% is the recorded level. Lumora doesn’t boost above it.'**
  String get vidVolumeNote;

  /// No description provided for @vidAspect.
  ///
  /// In en, this message translates to:
  /// **'Video shape'**
  String get vidAspect;

  /// No description provided for @vidAspectOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get vidAspectOriginal;

  /// No description provided for @vidFit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get vidFit;

  /// No description provided for @vidFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get vidFill;

  /// No description provided for @vidFitNote.
  ///
  /// In en, this message translates to:
  /// **'Fit shows the whole clip on a black background.'**
  String get vidFitNote;

  /// No description provided for @vidFillNote.
  ///
  /// In en, this message translates to:
  /// **'Fill covers the frame and cuts off the edges.'**
  String get vidFillNote;

  /// No description provided for @vidPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'The preview plays clips one after another, so a short pause can appear between them. The export joins them without it.'**
  String get vidPreviewNote;

  /// No description provided for @vidPlayerMissing.
  ///
  /// In en, this message translates to:
  /// **'A video file is missing from this project.'**
  String get vidPlayerMissing;

  /// No description provided for @vidPlayerDecode.
  ///
  /// In en, this message translates to:
  /// **'This device couldn’t play the clip. Close other video apps and try again.'**
  String get vidPlayerDecode;

  /// No description provided for @vidPlayerFailed.
  ///
  /// In en, this message translates to:
  /// **'The preview stopped. Your edits are safe.'**
  String get vidPlayerFailed;

  /// No description provided for @vidPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Video preview'**
  String get vidPreviewLabel;

  /// No description provided for @vidLimitClips.
  ///
  /// In en, this message translates to:
  /// **'A timeline holds up to {count} clips and {minutes} minutes.'**
  String vidLimitClips(int count, int minutes);

  /// No description provided for @vidLimitProject.
  ///
  /// In en, this message translates to:
  /// **'A project holds up to {count} files and {size} of video. Clips you deleted still count until you close the project.'**
  String vidLimitProject(int count, String size);

  /// No description provided for @vidDuplicating.
  ///
  /// In en, this message translates to:
  /// **'Copying project…'**
  String get vidDuplicating;

  /// No description provided for @vidDuplicateNoSpace.
  ///
  /// In en, this message translates to:
  /// **'A copy needs {size} and 256 MB of free space besides. Free up space, then try again.'**
  String vidDuplicateNoSpace(String size);

  /// No description provided for @vidDuplicateCancelled.
  ///
  /// In en, this message translates to:
  /// **'Copying stopped. The original project is unchanged.'**
  String get vidDuplicateCancelled;

  /// No description provided for @vidAddFailed.
  ///
  /// In en, this message translates to:
  /// **'The clip couldn’t be added. Your project is unchanged.'**
  String get vidAddFailed;

  /// No description provided for @vidCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'The project couldn’t be created. Check free space and try again.'**
  String get vidCreateFailed;

  /// No description provided for @vidClipCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip} other{{count} clips}}'**
  String vidClipCount(int count);

  /// No description provided for @vidProjectNote.
  ///
  /// In en, this message translates to:
  /// **'Lumora keeps private copies of the videos inside the app. Your gallery is never changed.'**
  String get vidProjectNote;

  /// No description provided for @vidExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export video'**
  String get vidExportTitle;

  /// No description provided for @vidExportName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get vidExportName;

  /// No description provided for @vidExportUntitled.
  ///
  /// In en, this message translates to:
  /// **'Lumora video'**
  String get vidExportUntitled;

  /// No description provided for @vidExportSize.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get vidExportSize;

  /// No description provided for @vidExportSizeValue.
  ///
  /// In en, this message translates to:
  /// **'{edge}p · {width} × {height}'**
  String vidExportSizeValue(int edge, int width, int height);

  /// No description provided for @vidExportEnlarges.
  ///
  /// In en, this message translates to:
  /// **'At this size, some clips are shown larger than recorded and look softer.'**
  String get vidExportEnlarges;

  /// No description provided for @vidExportFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get vidExportFps;

  /// No description provided for @vidExportFpsNote.
  ///
  /// In en, this message translates to:
  /// **'Rates above the recording aren’t offered. A slower clip keeps its own rate.'**
  String get vidExportFpsNote;

  /// No description provided for @vidExportQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get vidExportQuality;

  /// No description provided for @vidQualitySmall.
  ///
  /// In en, this message translates to:
  /// **'Smaller file'**
  String get vidQualitySmall;

  /// No description provided for @vidQualityStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get vidQualityStandard;

  /// No description provided for @vidQualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get vidQualityHigh;

  /// No description provided for @vidExportAudio.
  ///
  /// In en, this message translates to:
  /// **'Include sound'**
  String get vidExportAudio;

  /// No description provided for @vidExportNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No clip has sound to export.'**
  String get vidExportNoAudio;

  /// No description provided for @vidExportEstimate.
  ///
  /// In en, this message translates to:
  /// **'About {size} · {duration} · MP4 (H.264, AAC)'**
  String vidExportEstimate(String size, String duration);

  /// No description provided for @vidExportEstimateSilent.
  ///
  /// In en, this message translates to:
  /// **'About {size} · {duration} · MP4 (H.264, no sound)'**
  String vidExportEstimateSilent(String size, String duration);

  /// No description provided for @vidExportUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device can’t encode these settings. Choose a smaller resolution or a lower frame rate.'**
  String get vidExportUnsupported;

  /// No description provided for @vidExportStart.
  ///
  /// In en, this message translates to:
  /// **'Export video'**
  String get vidExportStart;

  /// No description provided for @vidExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get vidExporting;

  /// No description provided for @vidExportStarting.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get vidExportStarting;

  /// No description provided for @vidExportChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the finished file…'**
  String get vidExportChecking;

  /// No description provided for @vidExportCancelling.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get vidExportCancelling;

  /// No description provided for @vidExportKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep Lumora open. If Android closes the app, the export stops and has to be started again.'**
  String get vidExportKeepOpen;

  /// No description provided for @vidExportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled. Nothing was saved.'**
  String get vidExportCancelled;

  /// No description provided for @vidExportFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The export didn’t finish'**
  String get vidExportFailedTitle;

  /// No description provided for @vidExportFailMissing.
  ///
  /// In en, this message translates to:
  /// **'A video file is missing from this project.'**
  String get vidExportFailMissing;

  /// No description provided for @vidExportFailStorage.
  ///
  /// In en, this message translates to:
  /// **'There isn’t enough free space. Free some up or choose a smaller size.'**
  String get vidExportFailStorage;

  /// No description provided for @vidExportFailDecode.
  ///
  /// In en, this message translates to:
  /// **'This device couldn’t read one of the clips. Close other video apps and try again.'**
  String get vidExportFailDecode;

  /// No description provided for @vidExportFailEncode.
  ///
  /// In en, this message translates to:
  /// **'The device’s video encoder stopped. Try 720p or a lower frame rate.'**
  String get vidExportFailEncode;

  /// No description provided for @vidExportFailAudio.
  ///
  /// In en, this message translates to:
  /// **'The sound couldn’t be processed. Try exporting without sound.'**
  String get vidExportFailAudio;

  /// No description provided for @vidExportFailOutput.
  ///
  /// In en, this message translates to:
  /// **'The finished file didn’t match your settings, so Lumora deleted it. Try another resolution.'**
  String get vidExportFailOutput;

  /// No description provided for @vidExportFailHidden.
  ///
  /// In en, this message translates to:
  /// **'The finished file still contained trimmed footage, so Lumora deleted it. Please report this.'**
  String get vidExportFailHidden;

  /// No description provided for @vidExportFailOther.
  ///
  /// In en, this message translates to:
  /// **'Your project is unchanged. Try again.'**
  String get vidExportFailOther;

  /// No description provided for @vidExportDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your video is ready'**
  String get vidExportDoneTitle;

  /// No description provided for @vidExportDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Exported in {seconds} s. Trimmed footage and location are not in this file.'**
  String vidExportDoneBody(String seconds);

  /// No description provided for @vidGallerySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to Movies/Lumora in your gallery'**
  String get vidGallerySaved;

  /// No description provided for @vidShareNote.
  ///
  /// In en, this message translates to:
  /// **'Lumora opens the share sheet; it doesn’t post anything for you.'**
  String get vidShareNote;

  /// No description provided for @vidShareFailed.
  ///
  /// In en, this message translates to:
  /// **'The share sheet didn’t open. Try again.'**
  String get vidShareFailed;

  /// No description provided for @vidShareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sharing isn’t available on this device.'**
  String get vidShareUnavailable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
