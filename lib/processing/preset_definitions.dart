/// Executable preset definitions.
///
/// Definitions are data: typed adjustment values validated against the
/// [Adjustment] ranges. Nothing in a definition is executed. Each definition
/// is validated independently, so one bad entry cannot disable the library.
library;

import 'dart:convert';

import '../presets/preset_catalog.dart';
import '../studios/studio_registry.dart';
import 'adjustments.dart';

/// Version of the definition document format this build reads.
const presetSchemaVersion = 1;

/// Version of the processing semantics this build implements. Definitions
/// that require a newer engine are rejected instead of rendered differently.
const imageEngineVersion = 1;

/// Capabilities the image engine can satisfy.
const _engineCapabilities = {StudioCapability.presetProcessing};

const _keys = {
  'id',
  'engineVersion',
  'studios',
  'requires',
  'intensity',
  'adjustments',
  'license',
};

class PresetDefinition {
  const PresetDefinition({
    required this.id,
    required this.engineVersion,
    required this.studios,
    required this.requires,
    required this.adjustments,
    required this.defaultIntensity,
    required this.minIntensity,
    required this.maxIntensity,
    required this.license,
  });

  final PresetId id;
  final int engineVersion;
  final Set<StudioId> studios;
  final Set<StudioCapability> requires;
  final Adjustments adjustments;

  /// Intensities as fractions of the full look, 0–1.
  final double defaultIntensity;
  final double minIntensity;
  final double maxIntensity;
  final String license;

  static PresetDefinition parse(Object? data) {
    if (data is! Map<String, Object?>) {
      throw const FormatException('Preset must be an object');
    }
    final unknown = data.keys.toSet().difference(_keys);
    if (unknown.isNotEmpty) {
      throw FormatException('Unsupported preset field', unknown.first);
    }
    final id = PresetId.values.asNameMap()[data['id']];
    if (id == null) throw const FormatException('Unknown preset id');
    final preset = presetCatalog.firstWhere((p) => p.id == id);
    if (preset.requiredEngine != StudioEngine.image) {
      throw const FormatException('Preset needs a different engine');
    }
    final engine = data['engineVersion'];
    if (engine is! int || engine < 1 || engine > imageEngineVersion) {
      throw const FormatException('Unsupported engine version');
    }
    final studios = _names(data['studios'], StudioId.values);
    if (studios.isEmpty) throw const FormatException('No compatible studio');
    final requires = _names(data['requires'], StudioCapability.values);
    if (!_engineCapabilities.containsAll(requires)) {
      throw const FormatException('Unsupported capability');
    }
    final intensity = data['intensity'];
    if (intensity is! Map<String, Object?> || intensity.length != 3) {
      throw const FormatException('Invalid intensity');
    }
    double percent(String key) {
      final v = intensity[key];
      if (v is! num || !v.isFinite || v < 0 || v > 100) {
        throw const FormatException('Invalid intensity');
      }
      return v / 100;
    }

    final low = percent('min');
    final high = percent('max');
    final initial = percent('default');
    if (low > initial || initial > high || low == high) {
      throw const FormatException('Invalid intensity range');
    }
    final license = data['license'];
    if (license is! String || license.trim().isEmpty) {
      throw const FormatException('Missing license');
    }
    final adjustments = Adjustments.fromJson(data['adjustments']);
    if (adjustments.isNeutral) {
      throw const FormatException('Preset has no adjustments');
    }
    return PresetDefinition(
      id: id,
      engineVersion: engine,
      studios: studios,
      requires: requires,
      adjustments: adjustments,
      defaultIntensity: initial,
      minIntensity: low,
      maxIntensity: high,
      license: license,
    );
  }

  static Set<T> _names<T extends Enum>(Object? data, List<T> values) {
    if (data is! List) throw const FormatException('Expected a list');
    final names = values.asNameMap();
    return {
      for (final entry in data)
        names[entry] ?? (throw const FormatException('Unknown name')),
    };
  }
}

class PresetLibrary {
  const PresetLibrary(this.definitions, this.rejected);

  static const asset = 'assets/presets/photo_presets.json';

  /// Valid definitions in document order.
  final Map<PresetId, PresetDefinition> definitions;

  /// Index and reason of every rejected entry.
  final List<(int, String)> rejected;

  /// Parses a definition document. Malformed documents and unsupported schema
  /// versions throw; individual invalid presets are skipped and reported.
  static PresetLibrary parse(String text) {
    final Object? document;
    try {
      document = jsonDecode(text);
    } on FormatException {
      throw const FormatException('Preset document is not valid JSON');
    }
    if (document is! Map<String, Object?> ||
        document['schemaVersion'] != presetSchemaVersion ||
        document['presets'] is! List) {
      throw const FormatException('Unsupported preset document');
    }
    final definitions = <PresetId, PresetDefinition>{};
    final rejected = <(int, String)>[];
    final entries = document['presets']! as List;
    for (var i = 0; i < entries.length; i++) {
      try {
        final definition = PresetDefinition.parse(entries[i]);
        if (definitions.containsKey(definition.id)) {
          throw const FormatException('Duplicate preset id');
        }
        definitions[definition.id] = definition;
      } on FormatException catch (error) {
        rejected.add((i, error.message));
      }
    }
    return PresetLibrary(
      Map.unmodifiable(definitions),
      List.unmodifiable(rejected),
    );
  }
}
