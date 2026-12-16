import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../discovery/discovery_widgets.dart';
import '../l10n/generated/app_localizations.dart';
import 'studio_copy.dart';
import 'studio_details.dart';
import 'studio_registry.dart';

class StudioDirectory extends StatefulWidget {
  const StudioDirectory({super.key});

  @override
  State<StudioDirectory> createState() => _StudioDirectoryState();
}

class _StudioDirectoryState extends State<StudioDirectory> {
  final _query = TextEditingController();
  StudioCategory? _category;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final studios = studioRegistry.where((studio) {
      final (name, description) = studioCopy(studio.id, copy);
      return (_category == null || _category == studio.category) &&
          discoveryMatches(_query.text, [name, description]);
    }).toList();

    return DiscoveryScroll(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DiscoveryHeading(copy.creativeStudios, large: true),
              const SizedBox(height: LumoraSpacing.xs),
              DiscoveryText(copy.creativeStudiosIntro),
              const SizedBox(height: LumoraSpacing.md),
              LumoraSearchBar(
                label: copy.searchStudios,
                controller: _query,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: LumoraSpacing.xs),
              DiscoveryFilters<StudioCategory>(
                label: copy.studioCategories,
                options: {
                  null: copy.allCategories,
                  for (final group in StudioCategory.values)
                    group: studioCategoryName(group, copy),
                },
                selected: _category,
                onChanged: (category) => setState(() => _category = category),
              ),
              const SizedBox(height: LumoraSpacing.md),
            ],
          ),
        ),
        if (studios.isEmpty)
          SliverToBoxAdapter(
            child: LumoraEmptyState(
              title: copy.noStudios,
              message: copy.searchHint,
              icon: Icons.search_off,
              action: LumoraButton(
                label: copy.resetSearch,
                outlined: true,
                onPressed: () => setState(() {
                  _query.clear();
                  _category = null;
                }),
              ),
            ),
          )
        else
          DiscoveryGrid<StudioDefinition>(
            items: studios,
            minimumWidth: 285,
            maxColumns: 2,
            itemBuilder: (context, studio) =>
                LumoraStudioCard(key: ValueKey(studio.id), studio: studio),
          ),
      ],
    );
  }
}

class LumoraStudioCard extends StatelessWidget {
  const LumoraStudioCard({super.key, required this.studio});

  final StudioDefinition studio;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final (name, description) = studioCopy(studio.id, copy);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openStudioDetails(context, studio),
        borderRadius: BorderRadius.circular(LumoraRadius.medium),
        child: Padding(
          padding: const EdgeInsets.only(bottom: LumoraSpacing.xs),
          child: Column(
            children: [
              const Divider(height: 1),
              const SizedBox(height: LumoraSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 72,
                    child: DiscoveryArtworkView(
                      artwork: studio.artwork,
                      thumbnail: true,
                      aspectRatio: 1,
                    ),
                  ),
                  const SizedBox(width: LumoraSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: LumoraSpacing.xxs),
                        DiscoveryText(description),
                        const SizedBox(height: LumoraSpacing.xxs),
                        Text(
                          studioStatusTitle(studio, copy),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: LumoraThemeTokens.of(context).secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LumoraSpacing.xxs),
                  Icon(
                    Icons.chevron_right,
                    color: LumoraThemeTokens.of(context).activeIcon,
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
