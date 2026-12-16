import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/discovery/discovery_widgets.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/presets/preset_catalog.dart';
import 'package:lumora/studios/studio_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Catalog IDs are unique and all categories, studios and collections resolve', () {
    expect(
      presetCatalog.map((preset) => preset.id),
      unorderedEquals(PresetId.values),
    );
    expect(
      presetCollections.map((collection) => collection.id),
      unorderedEquals(CollectionId.values),
    );
    expect(
      presetCatalog.map((preset) => preset.category).toSet(),
      unorderedEquals(PresetCategory.values),
    );
    expect(
      presetCatalog.map((preset) => preset.studioId).toSet(),
      unorderedEquals(StudioId.values),
    );
    for (final preset in presetCatalog) {
      expect(collectionById(preset.collectionId).presets, contains(preset));
      expect(
        studioById(preset.studioId).requiredEngines,
        contains(preset.requiredEngine),
      );
      expect(preset.version, 1);
      // Only image-engine presets run in Photo Studio (Phase 05).
      expect(
        preset.availability,
        preset.requiredEngine == StudioEngine.image
            ? PresetAvailability.photoStudio
            : PresetAvailability.inDevelopment,
      );
    }
    for (final collection in presetCollections) {
      expect(collection.presets.length, greaterThanOrEqualTo(2));
      final runnable = collection.presets.where(
        (p) => p.availability == PresetAvailability.photoStudio,
      );
      expect(
        collection.availability,
        runnable.isEmpty
            ? PresetAvailability.inDevelopment
            : runnable.length == collection.presets.length
            ? PresetAvailability.photoStudio
            : PresetAvailability.partial,
      );
    }
  });

  test('All referenced covers and preview assets are bundled', () async {
    final art = {
      ...presetCatalog.map((preset) => preset.artwork),
      ...presetCollections.map((collection) => collection.cover),
      ...studioRegistry.map((studio) => studio.artwork),
    };
    for (final image in art) {
      expect(
        (await rootBundle.load(image.asset)).lengthInBytes,
        greaterThan(0),
        reason: image.asset,
      );
      expect(image.licenseRecord, isNotEmpty);
    }
  });

  test('Local search matches normalized terms across localized fields', () {
    expect(
      discoveryMatches('   FOTO  \t cahaya ', [
        'Studio Foto',
        'Atur cahaya sehari-hari',
      ]),
      isTrue,
    );
    expect(discoveryMatches('aUtOmOtIVe', ['Automotive Studio']), isTrue);
    expect(discoveryMatches('foto automotive', ['Studio Foto']), isFalse);
  });

  test('Favorite storage accepts only recognized unique IDs and preserves other preferences', () async {
    String? storage =
        '{"version":1,"theme":"dark","language":"id","onboardingComplete":true,'
        '"favoritePresetIds":["glacialLight","removed","glacialLight",7]}';
    final store = PreferenceStore(
      read: () async => storage,
      write: (value) async {
        storage = value;
      },
    );
    final restored = await store.load();
    expect(restored.favoritePresetIds, {PresetId.glacialLight});
    await store.save(
      restored.copyWith(favoritePresetIds: {PresetId.amberGlass}),
    );
    final reloaded = await store.load();
    expect(reloaded.favoritePresetIds, {PresetId.amberGlass});
    expect(reloaded.themeMode.name, 'dark');
    expect(reloaded.languageCode, 'id');
    expect(reloaded.onboardingComplete, isTrue);
  });
}
