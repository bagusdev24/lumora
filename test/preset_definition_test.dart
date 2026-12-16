import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/presets/preset_catalog.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/preset_definitions.dart';
import 'package:lumora/studios/studio_registry.dart';

final _asset = File('assets/presets/photo_presets.json').readAsStringSync();

Map<String, Object?> _valid(String id) => {
  'id': id,
  'engineVersion': 1,
  'studios': ['photo'],
  'requires': ['presetProcessing'],
  'intensity': {'default': 80, 'min': 0, 'max': 100},
  'adjustments': {'exposure': 0.2, 'contrast': 10},
  'license': 'Original Lumora Studio parameters',
};

PresetLibrary _parse(List<Map<String, Object?>> presets, {int schema = 1}) =>
    PresetLibrary.parse(
      jsonEncode({'schemaVersion': schema, 'presets': presets}),
    );

void main() {
  test('bundled library is valid and covers exactly the image presets', () {
    final library = PresetLibrary.parse(_asset);
    expect(library.rejected, isEmpty);
    final imagePresets = {
      for (final p in presetCatalog)
        if (p.requiredEngine == StudioEngine.image) p.id,
    };
    expect(library.definitions.keys.toSet(), imagePresets);
    expect(library.definitions.length, 15);
    for (final definition in library.definitions.values) {
      expect(definition.studios, contains(StudioId.photo));
      expect(definition.adjustments.isNeutral, isFalse);
      expect(definition.defaultIntensity, inInclusiveRange(0, 1));
      expect(definition.license, isNotEmpty);
    }
  });

  test('catalog availability matches the executable definitions', () {
    final library = PresetLibrary.parse(_asset);
    for (final preset in presetCatalog) {
      expect(
        preset.availability == PresetAvailability.photoStudio,
        library.definitions.containsKey(preset.id),
        reason: preset.id.name,
      );
    }
    expect(
      collectionById(CollectionId.glacier).availability,
      PresetAvailability.photoStudio,
    );
    expect(
      collectionById(CollectionId.analogStories).availability,
      PresetAvailability.partial,
    );
    expect(
      collectionById(CollectionId.afterDark).availability,
      PresetAvailability.inDevelopment,
    );
  });

  test('valid definitions parse into typed adjustments', () {
    final library = _parse([_valid('glacialLight')]);
    final definition = library.definitions[PresetId.glacialLight]!;
    expect(definition.adjustments[Adjustment.exposure], 0.2);
    expect(definition.defaultIntensity, 0.8);
    expect(definition.engineVersion, 1);
  });

  test('rejects unsupported or invalid definitions individually', () {
    final library = _parse([
      _valid('glacialLight'),
      _valid('glacialLight'), // duplicate
      {..._valid('alpineAir'), 'engineVersion': 2},
      {..._valid('amberTerrace'), 'lut': 'luts/amber.cube'},
      {
        ..._valid('lastSun'),
        'adjustments': {'sharpness': 20},
      },
      {
        ..._valid('contactPrint'),
        'adjustments': {'exposure': 9},
      },
      {
        ..._valid('peachMilk'),
        'intensity': {'default': 120, 'min': 0, 'max': 100},
      },
      {..._valid('softMeadow'), 'script': 'return 1'},
      _valid('unknownPreset'),
      // Video presets cannot run on the image engine.
      _valid('neonRain'),
      {
        ..._valid('daylightBalance'),
        'requires': ['export'],
      },
      {
        ..._valid('amberGlass'),
        'studios': ['photo', 'nowhere'],
      },
      {..._valid('graphiteDrive'), 'license': ''},
    ]);
    expect(library.definitions.keys, [PresetId.glacialLight]);
    expect(library.rejected, hasLength(12));
  });

  test('non-finite numbers are rejected', () {
    final text = _asset.replaceFirst(
      RegExp(r'"exposure": [-0-9.]+'),
      '"exposure": 1e999',
    );
    final library = PresetLibrary.parse(text);
    expect(library.rejected, hasLength(1));
  });

  test('unsupported schema versions and malformed documents are rejected', () {
    expect(
      () => _parse([_valid('glacialLight')], schema: 2),
      throwsFormatException,
    );
    expect(() => PresetLibrary.parse('[]'), throwsFormatException);
    expect(() => PresetLibrary.parse('{'), throwsFormatException);
  });
}
