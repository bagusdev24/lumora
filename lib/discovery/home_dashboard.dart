/// Home: start something, use a tool, or go on with a recent project.
library;

import 'package:material_ui/material_ui.dart';

import '../campaign/campaign_screens.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/import_screens.dart';
import '../presets/preset_catalog.dart';
import '../presets/preset_screens.dart';
import '../projects/project_screens.dart';
import '../studios/studio_copy.dart';
import '../studios/studio_registry.dart';
import 'discovery_widgets.dart';

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({super.key, this.onOpenProjects});

  /// Shows the Projects tab.
  final VoidCallback? onOpenProjects;

  @override
  Widget build(BuildContext context) => DiscoveryScroll(
    slivers: [
      const SliverToBoxAdapter(child: ProjectRecoveryBanner()),
      const SliverToBoxAdapter(child: _Create()),
      const SliverToBoxAdapter(child: SizedBox(height: LumoraSpacing.lg)),
      const SliverToBoxAdapter(child: _Tools()),
      const SliverToBoxAdapter(child: SizedBox(height: LumoraSpacing.xl)),
      SliverToBoxAdapter(
        child: RecentProjectsSection(onSeeAll: onOpenProjects),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: LumoraSpacing.xl)),
      const SliverToBoxAdapter(child: _Presets()),
    ],
  );
}

bool _largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) > 24;

/// The two ways most projects start.
class _Create extends StatelessWidget {
  const _Create();

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final video = _CreateTile(
      icon: Icons.add,
      label: copy.homeNewVideo,
      primary: true,
      onTap: () => openMediaImport(context, studio: StudioId.video),
    );
    final photo = _CreateTile(
      icon: Icons.add_photo_alternate_outlined,
      label: copy.photoShortcut,
      onTap: () => openMediaImport(context),
    );
    if (_largeText(context) && MediaQuery.sizeOf(context).width < 600) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          video,
          const SizedBox(height: LumoraSpacing.xs),
          photo,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: video),
          const SizedBox(width: LumoraSpacing.sm),
          Expanded(flex: 2, child: photo),
        ],
      ),
    );
  }
}

class _CreateTile extends StatelessWidget {
  const _CreateTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = primary ? scheme.onPrimary : scheme.onSurface;
    return Semantics(
      button: true,
      child: Material(
        color: primary ? scheme.primary : scheme.surface,
        borderRadius: BorderRadius.circular(LumoraRadius.large),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 112),
            child: Padding(
              padding: const EdgeInsets.all(LumoraSpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 32, color: color),
                  const SizedBox(height: LumoraSpacing.xs),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tools extends StatelessWidget {
  const _Tools();

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final tools = [
      _Tool(
        icon: studioIcon(StudioId.product),
        label: copy.productShortcut,
        onTap: () => openMediaImport(context, studio: StudioId.product),
      ),
      _Tool(
        icon: studioIcon(StudioId.social),
        label: copy.socialShortcut,
        onTap: () => openMediaImport(context, studio: StudioId.social),
      ),
      _Tool(
        icon: studioIcon(StudioId.campaign),
        label: copy.campaignShortcut,
        onTap: () => openCampaigns(context),
      ),
      _Tool(
        icon: Icons.auto_awesome_outlined,
        label: copy.presetsLabel,
        onTap: () => openPresetExplorer(context),
      ),
    ];
    // Wide enough that the longest label stays on one line.
    final tool = MediaQuery.textScalerOf(context).scale(72);
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= tool * tools.length ? 4 : 2;
        return Column(
          children: [
            for (var row = 0; row < tools.length; row += columns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final tool in tools.skip(row).take(columns))
                    Expanded(child: tool),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LumoraRadius.large),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xxs),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(LumoraRadius.large),
                ),
                child: SizedBox.square(
                  dimension: 56,
                  child: Icon(
                    icon,
                    color: LumoraThemeTokens.of(context).activeIcon,
                  ),
                ),
              ),
              const SizedBox(height: LumoraSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Looks to try, after the person's own work.
class _Presets extends StatelessWidget {
  const _Presets();

  static const _shown = [
    CollectionId.glacier,
    CollectionId.goldenHour,
    CollectionId.analogStories,
    CollectionId.softSeoul,
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeHeading(
          copy.curatedCollections,
          action: copy.browsePresets,
          onAction: () => openPresetExplorer(context),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final id in _shown)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: LumoraSpacing.sm,
                  ),
                  child: SizedBox(
                    width: _largeText(context) ? 220 : 144,
                    child: CollectionTile(collection: collectionById(id)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
