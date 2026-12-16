import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../discovery/discovery_copy.dart';
import '../discovery/discovery_widgets.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/import_screens.dart';
import '../studios/studio_copy.dart';
import 'favorites.dart';
import 'preset_catalog.dart';

void openPresetExplorer(BuildContext context) =>
    openDiscovery(context, (_) => const PresetExplorer());

void openPresetCollection(BuildContext context, PresetCollection collection) =>
    openDiscovery(context, (_) => PresetExplorer(collection: collection));

void openPresetDetails(BuildContext context, Preset preset) =>
    openDiscovery(context, (_) => PresetDetails(preset: preset));

void openFavorites(BuildContext context) =>
    openDiscovery(context, (_) => const PresetExplorer(favoritesOnly: true));

class PresetExplorer extends StatefulWidget {
  const PresetExplorer({
    super.key,
    this.category,
    this.collection,
    this.favoritesOnly = false,
  });

  final PresetCategory? category;
  final PresetCollection? collection;
  final bool favoritesOnly;

  @override
  State<PresetExplorer> createState() => _PresetExplorerState();
}

class _PresetExplorerState extends State<PresetExplorer> {
  final _query = TextEditingController();
  PresetCategory? _filter;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final collection = widget.collection;
    final category = widget.category ?? _filter;
    final favorites = PresetFavorites.of(context).ids;
    final title = widget.favoritesOnly
        ? copy.favorites
        : collection != null
        ? collectionCopy(collection.id, copy).$1
        : widget.category != null
        ? categoryName(widget.category!, copy)
        : copy.presetExplorer;
    final isExplorer =
        collection == null && widget.category == null && !widget.favoritesOnly;
    final presets = presetCatalog.where((preset) {
      if (widget.favoritesOnly && !favorites.contains(preset.id)) return false;
      if (collection != null && preset.collectionId != collection.id) {
        return false;
      }
      if (category != null && preset.category != category) return false;
      final (name, description) = presetCopy(preset.id, copy);
      return discoveryMatches(_query.text, [
        name,
        description,
        categoryName(preset.category, copy),
        collectionCopy(preset.collectionId, copy).$1,
      ]);
    }).toList();
    final noFavorites = widget.favoritesOnly && favorites.isEmpty;

    return DiscoveryScreen(
      title: title,
      actions: [
        if (!widget.favoritesOnly)
          LumoraIconButton(
            icon: Icons.favorite_border,
            label: copy.favorites,
            onPressed: () => openFavorites(context),
          ),
      ],
      child: DiscoveryScroll(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (collection != null) ...[
                  DiscoveryDetailLead(
                    artwork: collection.cover,
                    caption: copy.illustrativePreview,
                    aspectRatio: 2,
                    details: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DiscoveryText(collectionCopy(collection.id, copy).$2),
                        const SizedBox(height: LumoraSpacing.xs),
                        DiscoveryText(
                          availabilityLabel(collection.availability, copy),
                        ),
                      ],
                    ),
                  ),
                ] else if (!widget.favoritesOnly)
                  DiscoveryText(copy.presetCatalogIntro),
                if (isExplorer)
                  DiscoveryLink(
                    title: copy.browseCollections,
                    onTap: () => openDiscovery(
                      context,
                      (_) => const CollectionDirectory(),
                    ),
                  ),
                if (!noFavorites) ...[
                  const SizedBox(height: LumoraSpacing.md),
                  LumoraSearchBar(
                    label: copy.searchPresets,
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                if (isExplorer) ...[
                  const SizedBox(height: LumoraSpacing.xs),
                  DiscoveryFilters<PresetCategory>(
                    label: copy.presetCategoriesLabel,
                    options: {
                      null: copy.allCategories,
                      for (final category in PresetCategory.values)
                        category: categoryName(category, copy),
                    },
                    selected: _filter,
                    onChanged: (filter) => setState(() => _filter = filter),
                  ),
                ],
                const SizedBox(height: LumoraSpacing.md),
              ],
            ),
          ),
          if (presets.isEmpty)
            SliverToBoxAdapter(
              child: LumoraEmptyState(
                icon: noFavorites ? Icons.favorite_border : Icons.search_off,
                title: noFavorites ? copy.emptyFavorites : copy.emptyPresets,
                message: noFavorites
                    ? copy.emptyFavoritesBody
                    : copy.emptyPresetsBody,
                action: LumoraButton(
                  label: noFavorites ? copy.browsePresets : copy.resetSearch,
                  outlined: true,
                  onPressed: noFavorites
                      ? () => openPresetExplorer(context)
                      : () => setState(() {
                          _query.clear();
                          _filter = null;
                        }),
                ),
              ),
            )
          else
            DiscoveryGrid<Preset>(
              items: presets,
              minimumWidth: 136,
              itemBuilder: (context, preset) =>
                  PresetTile(key: ValueKey(preset.id), preset: preset),
            ),
        ],
      ),
    );
  }
}

class CollectionDirectory extends StatelessWidget {
  const CollectionDirectory({super.key});

  @override
  Widget build(BuildContext context) => DiscoveryScreen(
    title: AppLocalizations.of(context)!.presetCollections,
    child: DiscoveryScroll(
      slivers: [
        DiscoveryGrid<PresetCollection>(
          items: presetCollections,
          minimumWidth: 136,
          itemBuilder: (context, collection) => CollectionTile(
            key: ValueKey(collection.id),
            collection: collection,
          ),
        ),
      ],
    ),
  );
}

class CollectionTile extends StatelessWidget {
  const CollectionTile({super.key, required this.collection});
  final PresetCollection collection;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return _ArtworkLink(
      media: DiscoveryArtworkView(artwork: collection.cover, thumbnail: true),
      title: collectionCopy(collection.id, copy).$1,
      subtitle: categoryName(collection.category, copy),
      onTap: () => openPresetCollection(context, collection),
    );
  }
}

class PresetTile extends StatelessWidget {
  const PresetTile({super.key, required this.preset});
  final Preset preset;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ArtworkLink(
          media: DiscoveryArtworkView(artwork: preset.artwork, thumbnail: true),
          title: presetCopy(preset.id, copy).$1,
          subtitle: availabilityLabel(preset.availability, copy),
          onTap: () => openPresetDetails(context, preset),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: PresetFavoriteButton(id: preset.id),
        ),
      ],
    );
  }
}

class _ArtworkLink extends StatelessWidget {
  const _ArtworkLink({
    required this.media,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget media;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(LumoraRadius.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          media,
          const SizedBox(height: LumoraSpacing.xs),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          DiscoveryText(subtitle),
        ],
      ),
    ),
  );
}

class PresetDetails extends StatelessWidget {
  const PresetDetails({super.key, required this.preset});
  final Preset preset;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final (name, description) = presetCopy(preset.id, copy);
    final collection = collectionById(preset.collectionId);
    final related = presetCatalog
        .where(
          (item) =>
              item.id != preset.id &&
              (item.collectionId == preset.collectionId ||
                  item.studioId == preset.studioId),
        )
        .take(4)
        .toList();

    return DiscoveryScreen(
      title: copy.presetsLabel,
      actions: [PresetFavoriteButton(id: preset.id)],
      child: DiscoveryScroll(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DiscoveryDetailLead(
                  artwork: preset.artwork,
                  caption: copy.illustrativePreview,
                  aspectRatio: 1.66,
                  details: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DiscoveryHeading(name, large: true),
                      const SizedBox(height: LumoraSpacing.xs),
                      DiscoveryText(description),
                      const SizedBox(height: LumoraSpacing.lg),
                      DiscoveryHeading(copy.compatibleStudio),
                      DiscoveryText(studioCopy(preset.studioId, copy).$1),
                      const SizedBox(height: LumoraSpacing.xs),
                      DiscoveryLink(
                        title: categoryName(preset.category, copy),
                        subtitle: copy.presetCategoriesLabel,
                        onTap: () => openDiscovery(
                          context,
                          (_) => PresetExplorer(category: preset.category),
                        ),
                      ),
                      DiscoveryLink(
                        title: collectionCopy(collection.id, copy).$1,
                        subtitle: copy.presetCollections,
                        onTap: () => openPresetCollection(context, collection),
                      ),
                      const Divider(),
                      const SizedBox(height: LumoraSpacing.xs),
                      DiscoveryHeading(
                        availabilityLabel(preset.availability, copy),
                      ),
                      if (preset.availability ==
                          PresetAvailability.photoStudio) ...[
                        DiscoveryText(copy.presetAvailableBody),
                        const SizedBox(height: LumoraSpacing.sm),
                        LumoraButton(
                          label: copy.usePresetInPhotoStudio,
                          onPressed: () => openMediaImport(context),
                        ),
                      ] else ...[
                        DiscoveryText(copy.presetDisabled),
                        const SizedBox(height: LumoraSpacing.sm),
                        LumoraButton(label: copy.applyPreset, onPressed: null),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: LumoraSpacing.xl),
                DiscoveryHeading(copy.relatedPresets),
                const SizedBox(height: LumoraSpacing.sm),
              ],
            ),
          ),
          DiscoveryGrid<Preset>(
            items: related,
            minimumWidth: 136,
            itemBuilder: (context, item) => PresetTile(preset: item),
          ),
        ],
      ),
    );
  }
}
