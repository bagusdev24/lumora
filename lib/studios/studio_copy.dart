import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'studio_registry.dart';

IconData studioIcon(StudioId id) => switch (id) {
  StudioId.photo => Icons.photo_camera_outlined,
  StudioId.product => Icons.inventory_2_outlined,
  StudioId.social => Icons.phone_iphone,
  StudioId.campaign => Icons.campaign_outlined,
  StudioId.video => Icons.movie_outlined,
  StudioId.audio => Icons.graphic_eq,
  StudioId.portrait => Icons.person_outline,
  StudioId.interior => Icons.chair_outlined,
  StudioId.food => Icons.restaurant_outlined,
  StudioId.automotive => Icons.directions_car_outlined,
  StudioId.fashion => Icons.checkroom_outlined,
  StudioId.branding => Icons.stars_outlined,
  StudioId.realEstate => Icons.apartment_outlined,
};

(String, String) studioCopy(StudioId id, AppLocalizations l10n) => switch (id) {
  StudioId.photo => (l10n.photoName, l10n.photoDescription),
  StudioId.product => (l10n.productName, l10n.productDescription),
  StudioId.social => (l10n.socialName, l10n.socialDescription),
  StudioId.campaign => (l10n.campaignName, l10n.campaignDescription),
  StudioId.video => (l10n.videoName, l10n.videoDescription),
  StudioId.audio => (l10n.audioName, l10n.audioDescription),
  StudioId.portrait => (l10n.portraitName, l10n.portraitDescription),
  StudioId.interior => (l10n.interiorName, l10n.interiorDescription),
  StudioId.food => (l10n.foodName, l10n.foodDescription),
  StudioId.automotive => (l10n.automotiveName, l10n.automotiveDescription),
  StudioId.fashion => (l10n.fashionName, l10n.fashionDescription),
  StudioId.branding => (l10n.brandingName, l10n.brandingDescription),
  StudioId.realEstate => (l10n.realEstateName, l10n.realEstateDescription),
};

String studioCategoryName(StudioCategory category, AppLocalizations copy) =>
    switch (category) {
      StudioCategory.photography => copy.studioCategoryPhoto,
      StudioCategory.business => copy.studioCategoryBusiness,
      StudioCategory.design => copy.studioCategoryDesign,
      StudioCategory.media => copy.studioCategoryMedia,
    };

String studioMediaName(StudioMedia media, AppLocalizations copy) =>
    switch (media) {
      StudioMedia.image => copy.mediaImage,
      StudioMedia.video => copy.mediaVideo,
      StudioMedia.audio => copy.mediaAudio,
      StudioMedia.text => copy.mediaText,
      StudioMedia.vector => copy.mediaVector,
    };

String studioCapabilities(StudioId studio, AppLocalizations copy) =>
    switch (studio) {
      StudioId.photo => copy.photoCapabilities,
      StudioId.product => copy.productCapabilities,
      StudioId.social => copy.socialCapabilities,
      StudioId.campaign => copy.campaignCapabilities,
      StudioId.video => copy.videoCapabilities,
      StudioId.audio => copy.audioCapabilities,
      StudioId.portrait => copy.portraitCapabilities,
      StudioId.interior => copy.interiorCapabilities,
      StudioId.food => copy.foodCapabilities,
      StudioId.automotive => copy.automotiveCapabilities,
      StudioId.fashion => copy.fashionCapabilities,
      StudioId.branding => copy.brandingCapabilities,
      StudioId.realEstate => copy.realEstateCapabilities,
    };

/// Status shown on studio rows and details.
String studioStatusTitle(StudioDefinition studio, AppLocalizations copy) =>
    switch (studio.availability) {
      StudioAvailability.available => copy.available,
      StudioAvailability.earlyAccess =>
        studio.id == StudioId.photo ? copy.photoEarlyAccess : copy.earlyAccess,
      StudioAvailability.inDevelopment => copy.inDevelopment,
    };
