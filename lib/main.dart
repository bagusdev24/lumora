import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'android_licenses.dart';
import 'design_system/lumora_theme.dart';
import 'export/export_job.dart';
import 'export/export_platform.dart';
import 'l10n/generated/app_localizations.dart';
import 'media/media_import.dart';
import 'media/media_services.dart';
import 'onboarding/entry_screens.dart';
import 'onboarding/onboarding_screen.dart';
import 'preferences.dart';
import 'presets/custom_presets.dart';
import 'presets/favorites.dart';
import 'presets/preset_catalog.dart';
import 'presets/preset_services.dart';
import 'processing/preset_definitions.dart';
import 'projects/project_library.dart';
import 'projects/project_services.dart';
import 'studio_shell.dart';
import 'video/video_platform.dart';

void main() {
  registerAndroidLicenses();
  runApp(const LumoraApp());
}

enum _Entry { initializing, recovery, language, welcome, onboarding, workspace }

class LumoraApp extends StatefulWidget {
  const LumoraApp({
    super.key,
    this.store,
    this.mediaPicker,
    this.presetStore,
    this.projectEnvironment,
    this.exportPlatform,
    this.videoPlatform = const AndroidVideoPlatform(),
  });

  final PreferenceStore? store;

  /// Custom preset storage. Defaults to device storage.
  final CustomPresetStore? presetStore;

  /// System picker bridge. Defaults to the Android media channel.
  final MediaPickerPlatform? mediaPicker;

  /// Project and export directories. Defaults to private app storage.
  final Future<ProjectEnvironment> Function()? projectEnvironment;

  /// Encoder, gallery, and share bridge. Defaults to the Android channel.
  final ExportPlatform? exportPlatform;

  /// Video import, playback and export bridge.
  final VideoPlatform videoPlatform;

  @override
  State<LumoraApp> createState() => _LumoraAppState();
}

class _LumoraAppState extends State<LumoraApp> {
  late final PreferenceStore _store;
  late final MediaImporter _importer;
  late final CustomPresetLibrary _customPresets;
  late final Future<PresetLibrary> _presetDefinitions;
  late final ProjectLibrary _projects;
  late final ExportPlatform _exportPlatform;
  final _projectsRequests = ValueNotifier(0);
  AppPreferences _preferences = const AppPreferences();
  _Entry _entry = _Entry.initializing;
  bool _returnToWelcome = false;
  bool _sessionOnly = false;
  bool _saving = false;
  bool _saveFailed = false;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? PreferenceStore.device();
    _importer = MediaImporter(widget.mediaPicker ?? const AndroidMediaPicker());
    _customPresets = CustomPresetLibrary(
      widget.presetStore ?? CustomPresetStore.device(),
    )..load();
    _presetDefinitions = _loadPresetDefinitions();
    _exportPlatform = widget.exportPlatform ?? const AndroidExportPlatform();
    final environment =
        (widget.projectEnvironment ?? ProjectEnvironment.resolve)();
    _projects = ProjectLibrary(environment)..load();
    _sweepExports(environment);
    _sweepAbandonedImports();
    _load();
  }

  Future<void> _load() async {
    try {
      final preferences = await _store.load();
      if (!mounted) return;
      setState(() {
        _preferences = preferences;
        _entry = preferences.onboardingComplete
            ? _Entry.workspace
            : _Entry.language;
      });
    } catch (_) {
      if (mounted) _goTo(_Entry.recovery);
    }
  }

  Future<PresetLibrary> _loadPresetDefinitions() async {
    final library = PresetLibrary.parse(
      await rootBundle.loadString(PresetLibrary.asset, cache: false),
    );
    for (final (index, reason) in library.rejected) {
      debugPrint('Lumora: preset definition $index rejected: $reason');
    }
    return library;
  }

  @override
  void dispose() {
    _customPresets.dispose();
    _projects.dispose();
    _projectsRequests.dispose();
    super.dispose();
  }

  /// No editing session exists at launch, so every session import left by a
  /// terminated process is abandoned. Project files are stored elsewhere.
  Future<void> _sweepAbandonedImports() async {
    try {
      final removed = await _importer.platform.cleanupAbandoned();
      if (removed > 0) debugPrint('Lumora: removed $removed abandoned imports');
    } catch (error) {
      debugPrint('Lumora: abandoned import cleanup failed: $error');
    }
  }

  /// Temporary exports from earlier sessions are no longer being shared.
  Future<void> _sweepExports(Future<ProjectEnvironment> environment) async {
    try {
      final removed = await sweepExports((await environment).exportsDir);
      if (removed > 0) debugPrint('Lumora: removed $removed old exports');
    } catch (error) {
      debugPrint('Lumora: export cleanup failed: ${error.runtimeType}');
    }
  }

  void _goTo(_Entry entry) => setState(() {
    _entry = entry;
    _saveFailed = false;
  });

  Future<bool> _save(
    AppPreferences preferences, {
    _Entry? next,
    bool reportFailure = true,
  }) async {
    if (_saving) return false;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      if (!_sessionOnly) await _store.save(preferences);
      if (!mounted) return false;
      setState(() {
        _preferences = preferences;
        if (next != null) _entry = next;
      });
      return true;
    } catch (_) {
      if (mounted && reportFailure) setState(() => _saveFailed = true);
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _toggleFavorite(PresetId id) {
    final ids = {..._preferences.favoritePresetIds};
    if (!ids.remove(id)) ids.add(id);
    return _save(
      _preferences.copyWith(favoritePresetIds: ids),
      reportFailure: false,
    );
  }

  void _recoverForSession() => setState(() {
    _sessionOnly = true;
    _saveFailed = false;
    _entry = _Entry.workspace;
  });

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
    debugShowCheckedModeBanner: false,
    theme: LumoraTheme.light,
    darkTheme: LumoraTheme.dark,
    themeMode: _preferences.themeMode,
    themeAnimationDuration: Duration.zero,
    locale: _preferences.languageCode == null
        ? null
        : Locale(_preferences.languageCode!),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) {
      final theme = Theme.of(context);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: LumoraTheme.systemOverlay(
          brightness: theme.brightness,
          background: theme.scaffoldBackgroundColor,
        ),
        child: MediaServices(
          importer: _importer,
          child: PresetServices(
            definitions: _presetDefinitions,
            custom: _customPresets,
            child: PresetFavorites(
              ids: _preferences.favoritePresetIds,
              saving: _saving,
              onToggle: _toggleFavorite,
              child: ProjectServices(
                library: _projects,
                platform: _exportPlatform,
                video: widget.videoPlatform,
                projectsRequests: _projectsRequests,
                child: child!,
              ),
            ),
          ),
        ),
      );
    },
    home: Builder(builder: _buildEntry),
  );

  Widget _buildEntry(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final entry = switch (_entry) {
      _Entry.initializing => const StartupLoadingScreen(),
      _Entry.recovery => StartupRecoveryScreen(
        onRetry: () {
          _goTo(_Entry.initializing);
          _load();
        },
        onContinue: _recoverForSession,
      ),
      _Entry.language => LanguageScreen(
        selected: language,
        saving: _saving,
        saveFailed: _saveFailed,
        onRecover: _recoverForSession,
        onSelected: (code) => _save(_preferences.copyWith(languageCode: code)),
        onContinue: () => _save(
          _preferences.copyWith(languageCode: language),
          next: _Entry.welcome,
        ),
        onBack: _returnToWelcome ? () => _goTo(_Entry.welcome) : null,
      ),
      _Entry.welcome => WelcomeScreen(
        onStart: () => _goTo(_Entry.onboarding),
        onLanguage: () {
          _returnToWelcome = true;
          _goTo(_Entry.language);
        },
      ),
      _Entry.onboarding => OnboardingScreen(
        saving: _saving,
        saveFailed: _saveFailed,
        onRecover: _recoverForSession,
        onFinish: () => _save(
          _preferences.copyWith(onboardingComplete: true),
          next: _Entry.workspace,
        ),
        onBack: () => _goTo(_Entry.welcome),
      ),
      _Entry.workspace => StudioShell(
        preferences: _preferences,
        saving: _saving,
        saveFailed: _saveFailed,
        sessionOnly: _sessionOnly,
        onThemeChanged: (mode) => _save(_preferences.copyWith(themeMode: mode)),
        onLanguageChanged: (code) =>
            _save(_preferences.copyWith(languageCode: code)),
      ),
    };
    final returnsToWelcome = _entry == _Entry.language && _returnToWelcome;
    final returnsToLanguage = _entry == _Entry.welcome;
    return PopScope(
      canPop: !returnsToWelcome && !returnsToLanguage,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _saving) return;
        if (returnsToWelcome) _goTo(_Entry.welcome);
        if (returnsToLanguage) {
          _returnToWelcome = false;
          _goTo(_Entry.language);
        }
      },
      child: entry,
    );
  }
}
