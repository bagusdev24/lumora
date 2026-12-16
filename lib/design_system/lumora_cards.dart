import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'lumora_components.dart';
import 'lumora_theme.dart';

class LumoraPresetCard extends StatelessWidget {
  const LumoraPresetCard({
    super.key,
    required this.name,
    required this.preview,
    required this.selected,
    required this.onSelected,
  });

  final String name;
  final Widget preview;
  final bool selected;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: preview),
        const SizedBox(height: LumoraSpacing.xs),
        LumoraButton(
          label: name,
          icon: selected ? Icons.check : null,
          outlined: !selected,
          onPressed: onSelected,
        ),
      ],
    ),
  );
}

class LumoraExportCard extends StatelessWidget {
  const LumoraExportCard({
    super.key,
    required this.title,
    required this.details,
    required this.preview,
    required this.onExport,
  });

  final String title;
  final String details;
  final Widget preview;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        preview,
        const SizedBox(height: LumoraSpacing.md),
        Text(title, style: theme.textTheme.titleLarge),
        Text(details, style: theme.textTheme.bodyMedium),
        const SizedBox(height: LumoraSpacing.md),
        LumoraButton(
          label: AppLocalizations.of(context)!.exportAction,
          icon: Icons.download,
          onPressed: onExport,
        ),
      ],
    );
  }
}

class LumoraSocialPlatformCard extends StatelessWidget {
  const LumoraSocialPlatformCard({
    super.key,
    required this.platformName,
    required this.platformIcon,
    required this.description,
    required this.onShare,
  });

  final String platformName;
  final Widget platformIcon;
  final String description;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: ExcludeSemantics(child: platformIcon),
    title: Text(platformName),
    subtitle: Text(description),
    minTileHeight: LumoraSpacing.touchTarget,
    enabled: onShare != null,
    onTap: onShare,
  );
}
