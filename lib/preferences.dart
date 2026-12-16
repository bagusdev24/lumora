import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'presets/preset_catalog.dart';

const supportedLanguageCodes = ['en', 'id'];

@immutable
class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.languageCode,
    this.onboardingComplete = false,
    this.favoritePresetIds = const {},
  });

  final ThemeMode themeMode;
  final String? languageCode;
  final bool onboardingComplete;
  final Set<PresetId> favoritePresetIds;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? onboardingComplete,
    Set<PresetId>? favoritePresetIds,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    languageCode: languageCode ?? this.languageCode,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    favoritePresetIds: favoritePresetIds == null
        ? this.favoritePresetIds
        : Set.unmodifiable(favoritePresetIds),
  );
}

class PreferenceStore {
  const PreferenceStore({required this.read, required this.write});

  factory PreferenceStore.device() {
    final preferences = SharedPreferencesAsync();
    return PreferenceStore(
      read: () => preferences.getString(_key),
      write: (data) => preferences.setString(_key, data),
    );
  }

  static const _key = 'lumora.preferences';
  static const _version = 1;

  final Future<String?> Function() read;
  final Future<void> Function(String data) write;

  Future<AppPreferences> load() async {
    final raw = await read();
    if (raw == null) return const AppPreferences();
    final data = jsonDecode(raw);
    // Earlier unversioned records have the same fields. Leave unknown versions
    // untouched so running an older build cannot erase newer preferences.
    if (data is! Map<String, dynamic> ||
        (data.containsKey('version') && data['version'] != _version)) {
      throw const FormatException('Unsupported Lumora preferences');
    }
    final theme = switch (data['theme']) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final language = data['language'];
    final encodedFavorites = data['favoritePresetIds'];
    return AppPreferences(
      themeMode: theme,
      languageCode:
          language is String && supportedLanguageCodes.contains(language)
          ? language
          : null,
      onboardingComplete: data['onboardingComplete'] == true,
      favoritePresetIds: encodedFavorites is List<dynamic>
          ? Set.unmodifiable(
              PresetId.values.where((id) => encodedFavorites.contains(id.name)),
            )
          : const {},
    );
  }

  Future<void> save(AppPreferences preferences) => write(
    jsonEncode({
      'version': _version,
      'theme': preferences.themeMode.name,
      'language': preferences.languageCode,
      'onboardingComplete': preferences.onboardingComplete,
      'favoritePresetIds': preferences.favoritePresetIds
          .map((id) => id.name)
          .toList(),
    }),
  );
}
