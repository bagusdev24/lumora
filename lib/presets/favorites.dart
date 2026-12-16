import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_feedback.dart';
import '../l10n/generated/app_localizations.dart';
import 'preset_catalog.dart';

class PresetFavorites extends InheritedWidget {
  const PresetFavorites({
    super.key,
    required this.ids,
    required this.saving,
    required this.onToggle,
    required super.child,
  });

  final Set<PresetId> ids;
  final bool saving;
  final Future<bool> Function(PresetId) onToggle;

  static PresetFavorites of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PresetFavorites>()!;

  @override
  bool updateShouldNotify(PresetFavorites oldWidget) =>
      ids != oldWidget.ids || saving != oldWidget.saving;
}

class PresetFavoriteButton extends StatelessWidget {
  const PresetFavoriteButton({super.key, required this.id});
  final PresetId id;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final favorites = PresetFavorites.of(context);
    final selected = favorites.ids.contains(id);
    return Semantics(
      toggled: selected,
      child: LumoraIconButton(
        icon: selected ? Icons.favorite : Icons.favorite_border,
        label: selected ? copy.removeFavorite : copy.addFavorite,
        onPressed: favorites.saving
            ? null
            : () async {
                final saved = await favorites.onToggle(id);
                if (!saved && context.mounted) {
                  LumoraSnackbar.show(
                    context,
                    message: AppLocalizations.of(context)!.favoriteSaveError,
                  );
                }
              },
      ),
    );
  }
}
