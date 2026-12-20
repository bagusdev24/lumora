import 'package:material_ui/material_ui.dart';

import '../campaign/campaign_screens.dart';
import '../design/design_start.dart';
import '../design_system/lumora_theme.dart';
import '../discovery/discovery_widgets.dart';
import '../design_system/lumora_components.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/import_screens.dart';
import '../presets/preset_catalog.dart';
import '../presets/preset_screens.dart';
import 'studio_copy.dart';
import 'studio_registry.dart';

void openStudioDetails(BuildContext context, StudioDefinition studio) =>
    openDiscovery(context, (_) => StudioDetails(studio: studio));

class StudioDetails extends StatelessWidget {
  const StudioDetails({super.key, required this.studio});

  final StudioDefinition studio;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final (name, description) = studioCopy(studio.id, copy);
    final related = presetCollections
        .where(
          (collection) =>
              collection.presets.any((preset) => preset.studioId == studio.id),
        )
        .toList();

    return DiscoveryScreen(
      title: copy.studiosNav,
      child: DiscoveryScroll(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DiscoveryDetailLead(
                  artwork: studio.artwork,
                  caption: copy.studioIllustration,
                  aspectRatio: 1.8,
                  details: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DiscoveryHeading(name, large: true),
                      const SizedBox(height: LumoraSpacing.xs),
                      Text(studioCategoryName(studio.category, copy)),
                      const SizedBox(height: LumoraSpacing.xs),
                      DiscoveryText(description),
                      const SizedBox(height: LumoraSpacing.lg),
                      DiscoveryHeading(studioStatusTitle(studio, copy)),
                      const SizedBox(height: LumoraSpacing.xs),
                      DiscoveryText(
                        studio.supports(StudioCapability.batchDesign)
                            ? copy.cmpStudioIntro
                            : !studio.supports(StudioCapability.mediaImport)
                            ? copy.studioDisabled
                            : switch (studio.id) {
                                StudioId.photo => copy.photoEarlyAccessBody,
                                StudioId.product => copy.productEarlyAccessBody,
                                StudioId.social => copy.designIntro,
                                StudioId.video => copy.vidEarlyAccessBody,
                                _ => copy.studioDisabled,
                              },
                      ),
                      if (studio.supports(StudioCapability.batchDesign)) ...[
                        const SizedBox(height: LumoraSpacing.sm),
                        LumoraButton(
                          label: copy.cmpOpenAction,
                          icon: Icons.campaign_outlined,
                          onPressed: () => openCampaigns(context),
                        ),
                      ],
                      if (studio.supports(StudioCapability.mediaImport)) ...[
                        const SizedBox(height: LumoraSpacing.sm),
                        LumoraButton(
                          label: studio.id == StudioId.video
                              ? copy.vidStartAction
                              : copy.importPhotoAction,
                          icon: studio.id == StudioId.video
                              ? Icons.video_library_outlined
                              : Icons.add_photo_alternate_outlined,
                          onPressed: () =>
                              openMediaImport(context, studio: studio.id),
                        ),
                        if (studio.id == StudioId.social) ...[
                          const SizedBox(height: LumoraSpacing.xs),
                          OutlinedButton.icon(
                            onPressed: () => startTemplateDesign(context),
                            icon: const Icon(
                              Icons.dashboard_customize_outlined,
                            ),
                            label: Text(copy.designFromTemplate),
                          ),
                          const SizedBox(height: LumoraSpacing.xs),
                          OutlinedButton.icon(
                            onPressed: () => startBlankDesign(context),
                            icon: const Icon(Icons.crop_square),
                            label: Text(copy.designBlank),
                          ),
                        ],
                      ],
                      const SizedBox(height: LumoraSpacing.lg),
                      DiscoveryHeading(copy.studioGuide),
                      const SizedBox(height: LumoraSpacing.xs),
                      DiscoveryText(studioCapabilities(studio.id, copy)),
                      const SizedBox(height: LumoraSpacing.lg),
                      DiscoveryHeading(copy.studioMedia),
                      const SizedBox(height: LumoraSpacing.xs),
                      _MediaLine(
                        label: copy.studioInput,
                        values: [
                          for (final media in studio.plannedInputs)
                            studioMediaName(media, copy),
                        ],
                      ),
                      const SizedBox(height: LumoraSpacing.xs),
                      _MediaLine(
                        label: copy.studioOutput,
                        values: [
                          for (final format in studio.plannedOutputs)
                            format.name.toUpperCase(),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: LumoraSpacing.xl),
                DiscoveryHeading(copy.relatedCollections),
                const SizedBox(height: LumoraSpacing.sm),
              ],
            ),
          ),
          DiscoveryGrid<PresetCollection>(
            minimumWidth: 136,
            items: related,
            itemBuilder: (context, collection) =>
                CollectionTile(collection: collection),
          ),
        ],
      ),
    );
  }
}

class _MediaLine extends StatelessWidget {
  const _MediaLine({required this.label, required this.values});
  final String label;
  final List<String> values;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: LumoraSpacing.xs,
    children: [
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      DiscoveryText(values.join(' · ')),
    ],
  );
}
