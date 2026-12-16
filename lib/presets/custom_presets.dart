/// Local custom presets.
///
/// A custom preset stores a name, a random ID, a creation time, and validated
/// adjustment values. It never stores source images, paths, media metadata,
/// geometry, or project identifiers. Data stays on the device.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../processing/adjustments.dart';

@immutable
class CustomPreset {
  const CustomPreset({
    required this.id,
    required this.name,
    required this.created,
    required this.adjustments,
  });

  final String id;
  final String name;
  final DateTime created;
  final Adjustments adjustments;

  CustomPreset copyWith({String? id, String? name, DateTime? created}) =>
      CustomPreset(
        id: id ?? this.id,
        name: name ?? this.name,
        created: created ?? this.created,
        adjustments: adjustments,
      );

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'created': created.toUtc().toIso8601String(),
    'adjustments': adjustments.toJson(),
  };

  static final _idPattern = RegExp(r'^[0-9a-f]{32}$');

  static CustomPreset fromJson(Object? data) {
    if (data is! Map) throw const FormatException('Invalid preset');
    final id = data['id'];
    final name = data['name'];
    final created = DateTime.tryParse('${data['created']}');
    if (id is! String || !_idPattern.hasMatch(id)) {
      throw const FormatException('Invalid preset id');
    }
    if (name is! String || cleanPresetName(name) != name || name.isEmpty) {
      throw const FormatException('Invalid preset name');
    }
    if (created == null) throw const FormatException('Invalid date');
    final adjustments = Adjustments.fromJson(data['adjustments']);
    if (adjustments.isNeutral) throw const FormatException('Empty preset');
    return CustomPreset(
      id: id,
      name: name,
      created: created,
      adjustments: adjustments,
    );
  }
}

/// Trims, collapses whitespace, removes control and bidirectional override
/// characters, and limits the length of a preset name.
String cleanPresetName(String input) {
  final cleaned = input
      .replaceAll(
        RegExp('[\\x00-\\x1F\\x7F\\u202A-\\u202E\\u2066-\\u2069]'),
        '',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final runes = cleaned.runes.toList();
  if (runes.length <= CustomPresetLibrary.maxNameLength) return cleaned;
  return String.fromCharCodes(runes.take(CustomPresetLibrary.maxNameLength))
      .trim();
}

/// Key-value persistence for the custom preset document.
class CustomPresetStore {
  const CustomPresetStore({required this.read, required this.write});

  /// Device storage. The plugin is created on first use, so a missing
  /// platform implementation surfaces as a failed read or write.
  factory CustomPresetStore.device() {
    SharedPreferencesAsync? preferences;
    SharedPreferencesAsync instance() =>
        preferences ??= SharedPreferencesAsync();
    return CustomPresetStore(
      read: (key) => instance().getString(key),
      write: (key, value) => instance().setString(key, value),
    );
  }

  static const key = 'lumora.customPresets';

  /// Holds the last unreadable or partly invalid document before it is
  /// replaced, so a bad write or a bug never silently destroys presets.
  static const backupKey = 'lumora.customPresets.backup';

  final Future<String?> Function(String key) read;
  final Future<void> Function(String key, String value) write;
}

class CustomPresetLibrary extends ChangeNotifier {
  CustomPresetLibrary(this._store);

  static const _version = 1;
  static const maxPresets = 50;
  static const maxNameLength = 40;

  final CustomPresetStore _store;
  List<CustomPreset> _presets = const [];
  String? _pendingBackup;
  bool _loaded = false;
  bool _busy = false;

  List<CustomPreset> get presets => _presets;
  bool get loaded => _loaded;

  /// Number of stored entries that failed validation on load.
  int skipped = 0;

  /// True when the stored document is not valid preset data.
  bool corrupted = false;

  /// True when storage could not be read. Writes stay blocked so presets
  /// that could not be read are never overwritten.
  bool unavailable = false;

  /// True when the stored document comes from a newer version of the app.
  bool readOnly = false;

  /// Whether presets can be created, renamed, duplicated, or deleted.
  bool get canWrite => !readOnly && !unavailable;

  CustomPreset? byId(String id) {
    for (final preset in _presets) {
      if (preset.id == id) return preset;
    }
    return null;
  }

  Future<void> load() async {
    String? raw;
    try {
      raw = await _store.read(CustomPresetStore.key);
    } on Object {
      unavailable = true;
    }
    final loaded = <CustomPreset>[];
    if (raw != null) {
      Object? document;
      try {
        document = jsonDecode(raw);
      } on FormatException {
        document = null;
      }
      if (document is Map &&
          document['version'] is int &&
          (document['version'] as int) > _version) {
        readOnly = true;
      } else if (document is! Map ||
          document['version'] != _version ||
          document['presets'] is! List) {
        corrupted = true;
        _pendingBackup = raw;
      } else {
        final ids = <String>{};
        for (final entry in document['presets'] as List) {
          try {
            final preset = CustomPreset.fromJson(entry);
            if (!ids.add(preset.id) || loaded.length >= maxPresets) {
              throw const FormatException('Duplicate or excess preset');
            }
            loaded.add(preset);
          } on FormatException {
            skipped++;
          }
        }
        if (skipped > 0) _pendingBackup = raw;
      }
    }
    _presets = List.unmodifiable(loaded);
    _loaded = true;
    notifyListeners();
  }

  String _uniqueName(String name, {String? exceptId}) {
    final taken = {
      for (final p in _presets)
        if (p.id != exceptId) p.name.toLowerCase(),
    };
    if (!taken.contains(name.toLowerCase())) return name;
    for (var n = 2; ; n++) {
      final suffix = ' $n';
      final base = cleanPresetName(name);
      final limited = base.runes.length + suffix.length > maxNameLength
          ? String.fromCharCodes(base.runes.take(maxNameLength - suffix.length))
                .trim()
          : base;
      final candidate = '$limited$suffix';
      if (!taken.contains(candidate.toLowerCase())) return candidate;
    }
  }

  static String _newId() {
    final random = math.Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<bool> _save(List<CustomPreset> next) async {
    if (!canWrite || _busy) return false;
    _busy = true;
    try {
      final backup = _pendingBackup;
      if (backup != null) {
        await _store.write(CustomPresetStore.backupKey, backup);
        _pendingBackup = null;
      }
      await _store.write(
        CustomPresetStore.key,
        jsonEncode({
          'version': _version,
          'presets': [for (final p in next) p.toJson()],
        }),
      );
      _presets = List.unmodifiable(next);
      notifyListeners();
      return true;
    } on Object {
      return false;
    } finally {
      _busy = false;
    }
  }

  /// Saves [adjustments] under [name]. Returns null when the name is empty,
  /// the adjustments are neutral, the limit is reached, or saving fails.
  Future<CustomPreset?> create(String name, Adjustments adjustments) async {
    final cleaned = cleanPresetName(name);
    if (cleaned.isEmpty ||
        adjustments.isNeutral ||
        _presets.length >= maxPresets) {
      return null;
    }
    final preset = CustomPreset(
      id: _newId(),
      name: _uniqueName(cleaned),
      created: DateTime.now(),
      adjustments: adjustments,
    );
    return await _save([..._presets, preset]) ? preset : null;
  }

  Future<bool> rename(String id, String name) async {
    final preset = byId(id);
    final cleaned = cleanPresetName(name);
    if (preset == null || cleaned.isEmpty) return false;
    final renamed = preset.copyWith(name: _uniqueName(cleaned, exceptId: id));
    return _save([for (final p in _presets) p.id == id ? renamed : p]);
  }

  Future<CustomPreset?> duplicate(String id) async {
    final preset = byId(id);
    if (preset == null || _presets.length >= maxPresets) return null;
    final copy = preset.copyWith(
      id: _newId(),
      name: _uniqueName(preset.name),
      created: DateTime.now(),
    );
    return await _save([..._presets, copy]) ? copy : null;
  }

  Future<bool> delete(String id) async {
    if (byId(id) == null) return false;
    return _save([
      for (final p in _presets)
        if (p.id != id) p,
    ]);
  }
}
