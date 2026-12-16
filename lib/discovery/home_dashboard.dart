import 'package:material_ui/material_ui.dart';

import '../projects/project_screens.dart';
import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/import_screens.dart';
import '../presets/preset_catalog.dart';
import '../presets/preset_screens.dart';
import '../studios/studio_copy.dart';
import '../studios/studio_details.dart';
import '../studios/studio_directory.dart';
import '../studios/studio_registry.dart';
import 'discovery_copy.dart';
import 'discovery_widgets.dart';

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.onExploreStudios,
    this.onOpenProjects,
  });

  final VoidCallback onExploreStudios;

  /// Shows the Projects tab.
  final VoidCallback? onOpenProjects;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final featured = collectionById(CollectionId.glacier);
    return DiscoveryScroll(
      slivers: [
        const SliverToBoxAdapter(child: ProjectRecoveryBanner()),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  copy.homeHeadline,
                  style: theme.textTheme.displayMedium,
                ),
              ),
              const SizedBox(height: LumoraSpacing.xs),
              DiscoveryText(copy.homeIntro),
              const SizedBox(height: LumoraSpacing.lg),
              _FeaturedCollection(collection: featured),
              const SizedBox(height: LumoraSpacing.xl),
              _QuickCreate(onExplore: onExploreStudios),
            ],
          ),
        ),
        SliverToBoxAdapter(child: _SectionHeading(copy.discoverStudios)),
        DiscoveryGrid<StudioDefinition>(
          items: [studioById(StudioId.photo), studioById(StudioId.product)],
          minimumWidth: 285,
          maxColumns: 2,
          itemBuilder: (context, studio) => LumoraStudioCard(studio: studio),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeading(copy.curatedCollections),
              Wrap(
                spacing: LumoraSpacing.sm,
                runSpacing: LumoraSpacing.xs,
                children: [
                  LumoraButton(
                    label: copy.browsePresets,
                    onPressed: () => openPresetExplorer(context),
                  ),
                  LumoraButton(
                    label: copy.favorites,
                    icon: Icons.favorite_border,
                    outlined: true,
                    onPressed: () => openFavorites(context),
                  ),
                ],
              ),
              const SizedBox(height: LumoraSpacing.md),
            ],
          ),
        ),
        DiscoveryGrid<PresetCollection>(
          items: [
            collectionById(CollectionId.goldenHour),
            collectionById(CollectionId.analogStories),
            collectionById(CollectionId.softSeoul),
          ],
          minimumWidth: 136,
          itemBuilder: (context, collection) =>
              CollectionTile(collection: collection),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DiscoveryLink(
                title: copy.browseCollections,
                onTap: () =>
                    openDiscovery(context, (_) => const CollectionDirectory()),
              ),
              const Divider(),
              _SectionHeading(copy.recentProjects),
              RecentProjectsSection(onSeeAll: onOpenProjects),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeaturedCollection extends StatelessWidget {
  const _FeaturedCollection({required this.collection});
  final PresetCollection collection;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final (title, description) = collectionCopy(collection.id, copy);
    final details = Padding(
      padding: const EdgeInsets.all(LumoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DiscoveryHeading(title),
          const SizedBox(height: LumoraSpacing.xxs),
          DiscoveryText(description),
          const SizedBox(height: LumoraSpacing.sm),
          LumoraButton(
            label: copy.exploreCollection,
            icon: Icons.arrow_forward,
            onPressed: () => openPresetCollection(context, collection),
          ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(LumoraRadius.large),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth >= 580 &&
                MediaQuery.textScalerOf(context).scale(16) <= 24
            ? Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DiscoveryArtworkView(
                      artwork: collection.cover,
                      aspectRatio: 2.15,
                      describe: true,
                    ),
                  ),
                  Expanded(flex: 2, child: details),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DiscoveryArtworkView(
                    artwork: collection.cover,
                    aspectRatio: 2.25,
                    describe: true,
                  ),
                  details,
                ],
              ),
      ),
    );
  }
}

class _QuickCreate extends StatelessWidget {
  const _QuickCreate({required this.onExplore});
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DiscoveryHeading(copy.quickCreate),
        const SizedBox(height: LumoraSpacing.sm),
        Wrap(
          spacing: LumoraSpacing.xs,
          runSpacing: LumoraSpacing.xs,
          children: [
            for (final (id, label) in [
              (StudioId.photo, copy.photoShortcut),
              (StudioId.product, copy.productShortcut),
              (StudioId.social, copy.socialShortcut),
              (StudioId.video, copy.videoShortcut),
            ])
              LumoraButton(
                label: label,
                icon: studioIcon(id),
                outlined: true,
                onPressed: () {
                  final studio = studioById(id);
                  studio.supports(StudioCapability.mediaImport)
                      ? openMediaImport(context, studio: id)
                      : openStudioDetails(context, studio);
                },
              ),
          ],
        ),
        DiscoveryLink(title: copy.exploreStudios, onTap: onExplore),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: LumoraSpacing.lg,
      bottom: LumoraSpacing.sm,
    ),
    child: DiscoveryHeading(title),
  );
}
