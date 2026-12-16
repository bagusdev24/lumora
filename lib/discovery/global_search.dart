import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../presets/preset_catalog.dart';
import '../presets/preset_screens.dart';
import '../studios/studio_copy.dart';
import '../studios/studio_details.dart';
import '../studios/studio_registry.dart';
import 'discovery_copy.dart';
import 'discovery_widgets.dart';

class GlobalDiscoverySearch extends StatefulWidget {
  const GlobalDiscoverySearch({super.key});

  @override
  State<GlobalDiscoverySearch> createState() => _GlobalDiscoverySearchState();
}

class _GlobalDiscoverySearchState extends State<GlobalDiscoverySearch> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final query = _query.text;
    final hasQuery = query.trim().isNotEmpty;
    final studios = hasQuery
        ? studioRegistry.where((studio) {
            final (name, description) = studioCopy(studio.id, copy);
            return discoveryMatches(query, [name, description]);
          }).toList()
        : <StudioDefinition>[];
    final presets = hasQuery
        ? presetCatalog.where((preset) {
            final (name, description) = presetCopy(preset.id, copy);
            return discoveryMatches(query, [
              name,
              description,
              categoryName(preset.category, copy),
              collectionCopy(preset.collectionId, copy).$1,
            ]);
          }).toList()
        : <Preset>[];
    final collections = hasQuery
        ? presetCollections.where((collection) {
            final (name, description) = collectionCopy(collection.id, copy);
            return discoveryMatches(query, [
              name,
              description,
              categoryName(collection.category, copy),
            ]);
          }).toList()
        : <PresetCollection>[];
    final categories = hasQuery
        ? PresetCategory.values
              .where(
                (category) =>
                    discoveryMatches(query, [categoryName(category, copy)]),
              )
              .toList()
        : <PresetCategory>[];

    return DiscoveryScreen(
      title: copy.globalSearch,
      child: DiscoveryScroll(
        slivers: [
          SliverToBoxAdapter(
            child: LumoraSearchBar(
              label: copy.searchDiscovery,
              controller: _query,
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (!hasQuery)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.lg),
                child: DiscoveryText(copy.searchDiscoveryIntro),
              ),
            )
          else if (studios.isEmpty &&
              collections.isEmpty &&
              presets.isEmpty &&
              categories.isEmpty)
            SliverToBoxAdapter(
              child: LumoraEmptyState(
                title: copy.noDiscovery,
                message: copy.noDiscoveryBody,
                icon: Icons.search_off,
              ),
            ),
          _resultGroup(
            copy.studiosNav,
            studios,
            (context, studio) => DiscoveryLink(
              title: studioCopy(studio.id, copy).$1,
              subtitle: studioCopy(studio.id, copy).$2,
              leading: Icon(studioIcon(studio.id)),
              onTap: () => openStudioDetails(context, studio),
            ),
          ),
          _resultGroup(
            copy.presetsLabel,
            presets,
            (context, preset) => DiscoveryLink(
              title: presetCopy(preset.id, copy).$1,
              subtitle: categoryName(preset.category, copy),
              onTap: () => openPresetDetails(context, preset),
            ),
          ),
          _resultGroup(
            copy.presetCollections,
            collections,
            (context, collection) => DiscoveryLink(
              title: collectionCopy(collection.id, copy).$1,
              subtitle: categoryName(collection.category, copy),
              onTap: () => openPresetCollection(context, collection),
            ),
          ),
          _resultGroup(
            copy.presetCategoriesLabel,
            categories,
            (context, category) => DiscoveryLink(
              title: categoryName(category, copy),
              onTap: () => openDiscovery(
                context,
                (_) => PresetExplorer(category: category),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultGroup<T>(
    String title,
    List<T> items,
    Widget Function(BuildContext, T) builder,
  ) => SliverList.builder(
    itemCount: items.isEmpty ? 0 : items.length + 1,
    itemBuilder: (context, index) => index == 0
        ? Padding(
            padding: const EdgeInsets.only(
              top: LumoraSpacing.lg,
              bottom: LumoraSpacing.xs,
            ),
            child: DiscoveryHeading(title),
          )
        : builder(context, items[index - 1]),
  );
}
