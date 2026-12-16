import 'package:material_ui/material_ui.dart';

import '../processing/preset_definitions.dart';
import 'custom_presets.dart';

/// Provides executable preset definitions and the user's custom presets.
class PresetServices extends InheritedWidget {
  const PresetServices({
    super.key,
    required this.definitions,
    required this.custom,
    required super.child,
  });

  /// Bundled definitions, loaded and validated once per app run.
  final Future<PresetLibrary> definitions;
  final CustomPresetLibrary custom;

  static PresetServices of(BuildContext context) {
    final services = context
        .dependOnInheritedWidgetOfExactType<PresetServices>();
    assert(services != null, 'PresetServices is missing above this context');
    return services!;
  }

  @override
  bool updateShouldNotify(PresetServices oldWidget) =>
      definitions != oldWidget.definitions || custom != oldWidget.custom;
}
