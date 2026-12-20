/// Generation review, progress, results, design preview and batch export.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../design/design_export.dart';
import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../export/export_format.dart';
import '../export/export_platform.dart';
import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart' show formatBytes;
import '../projects/project_screens.dart' show openProject;
import 'campaign_export.dart';
import 'campaign_generator.dart' show campaignFormatLabel;
import 'campaign_layout.dart';
import 'campaign_model.dart';
import 'campaign_packs.dart';
import 'campaign_session.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

String _missing(Set<CampaignField> fields, AppLocalizations c) => fields
    .map(
      (f) => switch (f) {
        CampaignField.image => c.cmpMissingPhoto,
        CampaignField.price => c.cmpMissingPrice,
        CampaignField.discount => c.cmpMissingDiscount,
      },
    )
    .join(', ');

/// Shows what would be generated, then starts after confirmation.
Future<void> reviewPlan(BuildContext context, CampaignSession session) async {
  final c = AppLocalizations.of(context)!;
  final language = Localizations.localeOf(context).languageCode;
  final locale = _locale(context);
  final plan = await session.plan();
  final free = await session.freeStorage();
  if (!context.mounted) return;
  final storageShort =
      free != null && free < plan.estimatedBytes + 64 * 1024 * 1024;
  final queued = session.campaign.count(ItemState.queued);
  final go = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .7,
      maxChildSize: .95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.all(LumoraSpacing.md),
        children: [
          Text(c.cmpPlanTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: LumoraSpacing.sm),
          Text(
            c.cmpPlanCounts(
              session.campaign.products.where((p) => p.image != null).length,
              session.campaign.packs.length,
              session.campaign.formats.length,
            ),
          ),
          const SizedBox(height: LumoraSpacing.sm),
          Text(
            c.cmpPlanNew(plan.add.length + queued),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (plan.existing > 0) Text(c.cmpPlanExisting(plan.existing)),
          Text(c.cmpPlanStorage(formatBytes(plan.estimatedBytes, locale))),
          if (free != null) Text(c.cmpPlanFree(formatBytes(free, locale))),
          const SizedBox(height: LumoraSpacing.xs),
          Text(
            c.cmpPlanOneAtATime,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (plan.needsConfirmation) ...[
            const SizedBox(height: LumoraSpacing.sm),
            Text(c.cmpPlanLarge(CampaignLimits.confirmAbove)),
          ],
          if (plan.overLimit) ...[
            const SizedBox(height: LumoraSpacing.sm),
            Text(
              c.cmpPlanOverLimit(CampaignLimits.items),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (storageShort) ...[
            const SizedBox(height: LumoraSpacing.sm),
            Text(
              c.cmpPlanNoSpace,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (plan.blocked.isNotEmpty) ...[
            const SizedBox(height: LumoraSpacing.md),
            Text(
              c.cmpPlanBlocked(plan.blocked.length),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final b in plan.blocked)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_outline),
                title: Text('${b.product.name} · ${b.pack.name(language)}'),
                subtitle: Text(c.cmpPlanNeeds(_missing(b.missing, c))),
              ),
          ],
          const SizedBox(height: LumoraSpacing.md),
          LumoraButton(
            label: c.cmpGenerateAction(plan.add.length + queued),
            icon: Icons.auto_awesome_mosaic_outlined,
            onPressed:
                plan.overLimit || storageShort || plan.add.length + queued == 0
                ? null
                : () => Navigator.pop(context, true),
          ),
        ],
      ),
    ),
  );
  if (go != true || !context.mounted) return;
  if (plan.needsConfirmation) {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(c.cmpLargeTitle(plan.add.length)),
        content: Text(c.cmpLargeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(c.cmpCancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(c.cmpGenerateAction(plan.add.length)),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
  }
  try {
    await session.update((x) => plan.apply(x));
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(c.cmpSaveFailed)));
    }
    return;
  }
  if (!context.mounted) return;
  await runGeneration(context, session);
  // Back from progress: show what was made.
  if (context.mounted) DefaultTabController.maybeOf(context)?.animateTo(1);
}

Future<void> runGeneration(BuildContext context, CampaignSession session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProgressScreen(session: session)),
    );

/// Generation progress. Counts are finished designs, never an estimate.
/// Leaving the screen pauses after the current design.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, required this.session});
  final CampaignSession session;
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  CampaignSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    s.language = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      s.language = Localizations.localeOf(context).languageCode;
      if (!s.runner.running) s.runner.start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final campaign = s.campaign;
        final runner = s.runner;
        final total = campaign.items.length;
        final done = campaign.count(ItemState.done);
        final failed = campaign.count(ItemState.failed);
        final settled = done + failed + campaign.count(ItemState.skipped);
        final current = runner.current == null
            ? null
            : campaign.items.where((i) => i.id == runner.current).firstOrNull;
        final product = current == null
            ? null
            : campaign.product(current.product);
        final finished = !runner.running;
        return PopScope(
          canPop: finished,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) runner.pause();
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(c.cmpProgressTitle),
              automaticallyImplyLeading: finished,
            ),
            body: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(LumoraSpacing.lg),
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        c.cmpProgressCount(settled, total),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: LumoraSpacing.sm),
                    LinearProgressIndicator(
                      value: total == 0 ? 0 : settled / total,
                      semanticsLabel: c.cmpProgressTitle,
                    ),
                    const SizedBox(height: LumoraSpacing.sm),
                    if (current != null && product != null)
                      Text(
                        c.cmpProgressNow(
                          product.name,
                          campaignFormatLabel(current.format),
                          campaignPackById(current.pack)?.name(language) ??
                              current.pack,
                        ),
                      ),
                    if (failed > 0) Text(c.cmpProgressFailed(failed)),
                    const SizedBox(height: LumoraSpacing.xs),
                    Text(
                      runner.running
                          ? c.cmpProgressStayNote
                          : switch (campaign.job) {
                              JobState.paused => c.cmpProgressPaused,
                              JobState.cancelled => c.cmpProgressCancelled,
                              JobState.interrupted =>
                                runner.storageFailed
                                    ? c.cmpProgressStorage
                                    : c.cmpStatusInterrupted,
                              _ => c.cmpProgressDone(done),
                            },
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: LumoraSpacing.lg),
                    if (runner.running)
                      Wrap(
                        spacing: LumoraSpacing.xs,
                        runSpacing: LumoraSpacing.xs,
                        children: [
                          LumoraButton(
                            label: c.cmpPauseAction,
                            icon: Icons.pause,
                            outlined: true,
                            onPressed: runner.pause,
                          ),
                          LumoraButton(
                            label: c.cmpCancelRunAction,
                            icon: Icons.stop,
                            outlined: true,
                            onPressed: runner.cancel,
                          ),
                        ],
                      )
                    else
                      Wrap(
                        spacing: LumoraSpacing.xs,
                        runSpacing: LumoraSpacing.xs,
                        children: [
                          if (campaign.count(ItemState.queued) > 0)
                            LumoraButton(
                              label: c.cmpResumeAction,
                              icon: Icons.play_arrow,
                              onPressed: runner.start,
                            ),
                          if (failed > 0) ...[
                            LumoraButton(
                              label: c.cmpRetryFailedAction(failed),
                              icon: Icons.refresh,
                              outlined: true,
                              onPressed: () async {
                                await runner.retryFailed();
                                await runner.start();
                              },
                            ),
                            LumoraButton(
                              label: c.cmpSkipFailedAction,
                              outlined: true,
                              onPressed: runner.skipFailed,
                            ),
                          ],
                          LumoraButton(
                            label: c.cmpSeeResults,
                            outlined: campaign.count(ItemState.queued) > 0,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

enum ResultStatus { queued, generated, edited, exported, failed }

ResultStatus resultStatus(CampaignSession s, CampaignItem item) =>
    switch (item.state) {
      ItemState.failed => ResultStatus.failed,
      ItemState.done when s.edited.contains(item.id) => ResultStatus.edited,
      ItemState.done when s.exported.contains(item.id) => ResultStatus.exported,
      ItemState.done => ResultStatus.generated,
      _ => ResultStatus.queued,
    };

String statusName(ResultStatus r, AppLocalizations c) => switch (r) {
  ResultStatus.queued => c.cmpStatusDraft,
  ResultStatus.generated => c.cmpStatusGenerated,
  ResultStatus.edited => c.cmpStatusEdited,
  ResultStatus.exported => c.cmpStatusExported,
  ResultStatus.failed => c.cmpStatusFailedItem,
};

class CampaignResults extends StatefulWidget {
  const CampaignResults({super.key, required this.session});
  final CampaignSession session;
  @override
  State<CampaignResults> createState() => _CampaignResultsState();
}

class _CampaignResultsState extends State<CampaignResults> {
  ResultStatus? status;
  String? format, pack, product;
  bool grid = true;
  final picked = <String>{};

  CampaignSession get s => widget.session;
  AppLocalizations get c => AppLocalizations.of(context)!;

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> regenerate(Set<String> ids) async {
    final edited = ids.where(s.edited.contains).length;
    if (edited > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(c.cmpReplaceEditedTitle(edited)),
          content: Text(c.cmpReplaceEditedBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c.cmpCancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(c.cmpReplaceAction),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    try {
      await s.regenerate(ids);
      picked.clear();
      if (mounted) await runGeneration(context, s);
    } on Object {
      if (mounted) _message(c.cmpSaveFailed);
    }
  }

  Future<void> remove(Set<String> ids) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(c.cmpRemoveTitle(ids.length)),
        content: Text(c.cmpRemoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(c.cmpCancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(c.cmpRemoveAction),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final kept = await s.remove(ids);
      picked.clear();
      if (mounted && kept > 0) _message(c.cmpRemoveKept(kept));
    } on Object {
      if (mounted) _message(c.cmpSaveFailed);
    }
  }

  Future<void> open(CampaignItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DesignPreviewScreen(session: s, item: item),
      ),
    );
    if (mounted) await s.refreshEdited();
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final campaign = s.campaign;
    if (campaign.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(LumoraSpacing.md),
        children: [
          LumoraEmptyState(
            icon: Icons.grid_view_outlined,
            title: c.cmpResultsEmptyTitle,
            message: c.cmpResultsEmptyBody,
          ),
        ],
      );
    }
    final items = [
      for (final i in campaign.items)
        if ((status == null || resultStatus(s, i) == status) &&
            (format == null || i.format.key == format) &&
            (pack == null || i.pack == pack) &&
            (product == null || i.product == product))
          i,
    ];
    final formats = {for (final i in campaign.items) i.format.key: i.format};
    final packs = {for (final i in campaign.items) i.pack};
    final products = {for (final i in campaign.items) i.product};
    final selectedDone = [
      for (final i in campaign.items)
        if (picked.contains(i.id) && i.state == ItemState.done) i,
    ];
    final busy = s.runner.running;
    Widget menu<T>(
      String label,
      T? value,
      Map<T, String> options,
      ValueChanged<T?> set,
    ) => Padding(
      padding: const EdgeInsets.only(right: LumoraSpacing.xs),
      child: DropdownButton<T?>(
        value: value,
        hint: Text(label),
        items: [
          DropdownMenuItem<T?>(child: Text(label)),
          for (final e in options.entries)
            DropdownMenuItem<T?>(value: e.key, child: Text(e.value)),
        ],
        onChanged: set,
      ),
    );
    return Column(
      children: [
        if (campaign.job == JobState.interrupted ||
            campaign.job == JobState.paused ||
            campaign.count(ItemState.queued) > 0 && !busy)
          MaterialBanner(
            content: Text(c.cmpQueuedNotice(campaign.count(ItemState.queued))),
            actions: [
              TextButton(
                onPressed: () => runGeneration(context, s),
                child: Text(c.cmpResumeAction),
              ),
            ],
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.md),
          child: Row(
            children: [
              menu<ResultStatus>(c.cmpFilterStatus, status, {
                for (final r in ResultStatus.values) r: statusName(r, c),
              }, (v) => setState(() => status = v)),
              menu<String>(c.cmpFilterFormat, format, {
                for (final e in formats.entries)
                  e.key: campaignFormatLabel(e.value),
              }, (v) => setState(() => format = v)),
              menu<String>(c.cmpFilterPack, pack, {
                for (final p in packs)
                  p: campaignPackById(p)?.name(language) ?? p,
              }, (v) => setState(() => pack = v)),
              menu<String>(c.cmpFilterProduct, product, {
                for (final p in products) p: campaign.product(p)?.name ?? '—',
              }, (v) => setState(() => product = v)),
              IconButton(
                tooltip: grid ? c.cmpListView : c.cmpGridView,
                icon: Icon(
                  grid ? Icons.view_list_outlined : Icons.grid_view_outlined,
                ),
                onPressed: () => setState(() => grid = !grid),
              ),
            ],
          ),
        ),
        if (picked.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.md),
            child: Wrap(
              spacing: LumoraSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(c.cmpSelected(picked.length)),
                TextButton(
                  onPressed: () => setState(picked.clear),
                  child: Text(c.cmpClearSelection),
                ),
                TextButton(
                  onPressed: busy ? null : () => regenerate({...picked}),
                  child: Text(c.cmpRegenerateAction),
                ),
                TextButton(
                  onPressed: busy ? null : () => remove({...picked}),
                  child: Text(c.cmpRemoveAction),
                ),
              ],
            ),
          ),
        Expanded(
          child: items.isEmpty
              ? Center(child: Text(c.cmpNoMatch))
              : grid
              ? GridView.builder(
                  padding: const EdgeInsets.all(LumoraSpacing.md),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    mainAxisSpacing: LumoraSpacing.sm,
                    crossAxisSpacing: LumoraSpacing.sm,
                    childAspectRatio: .7,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) => _ResultTile(
                    session: s,
                    item: items[i],
                    selected: picked.contains(items[i].id),
                    onTap: () => picked.isNotEmpty
                        ? setState(
                            () => picked.contains(items[i].id)
                                ? picked.remove(items[i].id)
                                : picked.add(items[i].id),
                          )
                        : open(items[i]),
                    onLongPress: () => setState(() => picked.add(items[i].id)),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(LumoraSpacing.md),
                  children: [
                    for (final item in items)
                      _ResultTile(
                        session: s,
                        item: item,
                        row: true,
                        selected: picked.contains(item.id),
                        onTap: () => picked.isNotEmpty
                            ? setState(
                                () => picked.contains(item.id)
                                    ? picked.remove(item.id)
                                    : picked.add(item.id),
                              )
                            : open(item),
                        onLongPress: () => setState(() => picked.add(item.id)),
                      ),
                  ],
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: actionBarPadding(context),
            child: SizedBox(
              width: double.infinity,
              child: LumoraButton(
                label: selectedDone.isNotEmpty
                    ? c.cmpExportSelected(selectedDone.length)
                    : c.cmpExportAll(campaign.count(ItemState.done)),
                icon: Icons.ios_share,
                onPressed: busy || campaign.count(ItemState.done) == 0
                    ? null
                    : () => exportItems(
                        context,
                        s,
                        selectedDone.isNotEmpty
                            ? selectedDone
                            : [
                                for (final i in campaign.items)
                                  if (i.state == ItemState.done) i,
                              ],
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.session,
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    this.row = false,
  });
  final CampaignSession session;
  final CampaignItem item;
  final bool selected, row;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final product = session.campaign.product(item.product);
    final status = resultStatus(session, item);
    final label = [
      product?.name ?? '',
      campaignFormatLabel(item.format),
      campaignPackById(item.pack)?.name(language) ?? item.pack,
    ];
    final thumb = Thumbnail(session: session, item: item);
    final scheme = Theme.of(context).colorScheme;
    final badge = Text(
      [statusName(status, c), if (item.overflow) c.cmpTextFit].join(' · '),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: status == ResultStatus.failed ? scheme.error : scheme.primary,
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: '${label.join(', ')}, ${statusName(status, c)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(LumoraRadius.medium),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(LumoraSpacing.xs),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LumoraRadius.medium),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: ExcludeSemantics(
            child: row
                ? Row(
                    children: [
                      SizedBox(width: 72, height: 72, child: thumb),
                      const SizedBox(width: LumoraSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label[0],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text('${label[1]}, ${label[2]}'),
                            badge,
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Center(child: thumb)),
                      const SizedBox(height: LumoraSpacing.xs),
                      Text(
                        label[0],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        label[1],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      badge,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// The project's rendered thumbnail, or a plain frame in the output's
/// proportions while there is none. Never an illustration.
class Thumbnail extends StatelessWidget {
  const Thumbnail({
    super.key,
    required this.session,
    required this.item,
    this.width = 200,
  });
  final CampaignSession session;
  final CampaignItem item;
  final int width;

  @override
  Widget build(BuildContext context) {
    final size = item.format.size;
    final id = item.project;
    final library = session.library;
    final file =
        id == null || item.state != ItemState.done || library.byId(id) == null
        ? null
        : library.thumbnailFile(id);
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: size.width / size.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: file == null
            ? ColoredBox(
                color: scheme.surfaceContainerHighest,
                child: Icon(
                  item.state == ItemState.failed
                      ? Icons.error_outline
                      : Icons.hourglass_empty,
                  color: scheme.outline,
                ),
              )
            : Image.file(
                file,
                key: ValueKey('${file.path}#${library.thumbnailVersion(id!)}'),
                fit: BoxFit.contain,
                cacheWidth: width * 2,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: scheme.surfaceContainerHighest,
                  child: const Icon(Icons.image_outlined),
                ),
              ),
      ),
    );
  }
}

class DesignPreviewScreen extends StatelessWidget {
  const DesignPreviewScreen({
    super.key,
    required this.session,
    required this.item,
  });
  final CampaignSession session;
  final CampaignItem item;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final product = session.campaign.product(item.product);
    final project = item.project == null
        ? null
        : session.library.byId(item.project!);
    final size = item.format.size;
    final error = item.error;
    return Scaffold(
      appBar: AppBar(title: Text(product?.name ?? c.campaignName)),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > 720;
          final preview = Center(
            child: Padding(
              padding: const EdgeInsets.all(LumoraSpacing.md),
              child: Thumbnail(session: session, item: item, width: 512),
            ),
          );
          final details = ListView(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            shrinkWrap: !wide,
            physics: wide ? null : const NeverScrollableScrollPhysics(),
            children: [
              Text(
                '${campaignFormatLabel(item.format)}, ${size.width.toInt()} × ${size.height.toInt()} px',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(campaignPackById(item.pack)?.name(language) ?? item.pack),
              Text(statusName(resultStatus(session, item), c)),
              if (item.overflow) Text(c.cmpTextFitNote),
              if (error != null) Text(c.cmpFailedCode(error)),
              const SizedBox(height: LumoraSpacing.md),
              if (project != null) ...[
                LumoraButton(
                  label: c.cmpEditDesign,
                  icon: Icons.edit_outlined,
                  onPressed: () => openProject(context, project),
                ),
                const SizedBox(height: LumoraSpacing.xs),
                LumoraButton(
                  label: c.cmpMakeCopy,
                  icon: Icons.copy_outlined,
                  outlined: true,
                  onPressed: () async {
                    try {
                      await session.library.duplicate(
                        project,
                        c.cmpCopyName(project.title),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(c.cmpCopyMade)));
                      }
                    } on Object {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(c.cmpSaveFailed)),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: LumoraSpacing.xs),
                Text(
                  c.cmpEditNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          );
          return wide
              ? Row(
                  children: [
                    Expanded(child: preview),
                    SizedBox(width: 360, child: details),
                  ],
                )
              : ListView(children: [preview, details]);
        },
      ),
    );
  }
}

/// Export settings, then a sequential export, then the summary.
Future<void> exportItems(
  BuildContext context,
  CampaignSession session,
  List<CampaignItem> items,
) async {
  final spec = await showModalBottomSheet<(DesignExportSpec, bool)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ExportSettings(count: items.length, session: session),
  );
  if (spec == null || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ExportRunScreen(
        session: session,
        items: items,
        spec: spec.$1,
        zip: spec.$2,
      ),
    ),
  );
}

class _ExportSettings extends StatefulWidget {
  const _ExportSettings({required this.count, required this.session});
  final int count;
  final CampaignSession session;
  @override
  State<_ExportSettings> createState() => _ExportSettingsState();
}

class _ExportSettingsState extends State<_ExportSettings> {
  ExportFormat format = ExportFormat.png;
  int quality = 92;
  int matte = 0xffffffff;
  bool zip = false;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final brand = widget.session.campaign.brand?.palette.first;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(LumoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            c.cmpExportTitle(widget.count),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: LumoraSpacing.sm),
          SegmentedButton<ExportFormat>(
            segments: [
              for (final f in ExportFormat.images)
                ButtonSegment(value: f, label: Text(f.label)),
            ],
            selected: {format},
            onSelectionChanged: (v) => setState(() => format = v.single),
          ),
          const SizedBox(height: LumoraSpacing.xs),
          Text(
            format == ExportFormat.png ? c.cmpPngNote : c.cmpJpegNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (format == ExportFormat.jpeg) ...[
            const SizedBox(height: LumoraSpacing.sm),
            Text(
              c.cmpJpegBackground,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: LumoraSpacing.xs,
              children: [
                for (final (value, label) in [
                  (0xffffffff, c.cmpWhite),
                  (0xff000000, c.cmpBlack),
                  if (brand != null) (brand, c.cmpBrandColor),
                ])
                  ChoiceChip(
                    label: Text(label),
                    avatar: CircleAvatar(backgroundColor: Color(value)),
                    selected: matte == value,
                    onSelected: (_) => setState(() => matte = value),
                  ),
              ],
            ),
            Text(c.cmpQuality(quality)),
            Slider(
              value: quality.toDouble(),
              min: 60,
              max: 100,
              divisions: 8,
              label: '$quality',
              onChanged: (v) => setState(() => quality = v.round()),
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: zip,
            onChanged: (v) => setState(() => zip = v),
            title: Text(c.cmpZipToggle),
            subtitle: Text(c.cmpZipNote),
          ),
          Text(
            c.cmpExportSizeNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: LumoraSpacing.md),
          SizedBox(
            width: double.infinity,
            child: LumoraButton(
              label: c.cmpExportStart(widget.count),
              onPressed: () => Navigator.pop(context, (
                DesignExportSpec(
                  format: format,
                  quality: quality,
                  matte: matte,
                ),
                zip,
              )),
            ),
          ),
        ],
      ),
    );
  }
}

class ExportRunScreen extends StatefulWidget {
  const ExportRunScreen({
    super.key,
    required this.session,
    required this.items,
    required this.spec,
    required this.zip,
  });
  final CampaignSession session;
  final List<CampaignItem> items;
  final DesignExportSpec spec;
  final bool zip;
  @override
  State<ExportRunScreen> createState() => _ExportRunScreenState();
}

class _ExportRunScreenState extends State<ExportRunScreen> {
  final cancel = ExportCancel();
  CampaignExportRun? run;
  File? archive;
  String? archiveError;
  int done = 0;
  bool working = true, zipping = false, failed = false;
  int archiveBytes = 0;
  int? galleryFailed;
  bool saving = false;

  CampaignSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final CampaignExportRun result;
    try {
      result = await exportCampaignDesigns(
        campaign: s.campaign,
        items: widget.items,
        library: s.library,
        platform: s.platform,
        exportsDir: s.library.environment!.exportsDir,
        spec: widget.spec,
        cancel: cancel,
        onProgress: (d, _) {
          if (mounted) setState(() => done = d);
        },
      );
    } on Object {
      // Nothing was written, or the folder could not be made: the summary
      // says so and the screen can be left.
      if (mounted) {
        setState(() {
          failed = true;
          working = false;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      run = result;
      zipping = widget.zip && result.outputs.isNotEmpty && !result.cancelled;
    });
    if (zipping) {
      try {
        archive = await zipCampaignExport(
          result,
          platform: s.platform,
          cancelled: () => cancel.requested,
        );
        archiveBytes = await archive!.length();
      } on ExportPlatformException catch (e) {
        archiveError = e.code;
      } on Object {
        archiveError = 'zipFailed';
      }
    }
    for (final o in result.outputs) {
      s.exported.add(o.item);
    }
    try {
      await s.update(
        (x) => x.copyWith(
          exports: [
            ...x.exports,
            CampaignExportRecord(
              at: DateTime.now().toUtc(),
              format: widget.spec.format.name,
              saved: result.outputs.length,
              failed: result.failures.length,
              bytes: result.bytes,
              archive: archive != null,
            ),
          ],
        ),
      );
    } on Object {
      // The files exist; only the history entry is missing.
    }
    if (mounted) setState(() => working = zipping = false);
  }

  String _code(String code, AppLocalizations c) => switch (code) {
    'insufficientMemory' => c.cmpErrorMemory,
    'insufficientStorage' => c.cmpErrorStorage,
    'unsupported' => c.cmpErrorUnsupported,
    'missingDesign' || 'missingImage' => c.cmpErrorMissing,
    _ => c.cmpErrorExport,
  };

  Future<void> share(File file, {bool zip = false}) async {
    final c = AppLocalizations.of(context)!;
    try {
      if (zip) {
        await s.platform.shareArchive(path: file.path);
      } else {
        await s.platform.share(path: file.path, format: widget.spec.format);
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.cmpShareUnavailable)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final locale = _locale(context);
    final r = run;
    final total = widget.items.length;
    return PopScope(
      canPop: !working,
      child: Scaffold(
        appBar: AppBar(
          title: Text(working ? c.cmpExportingTitle : c.cmpExportSummary),
          automaticallyImplyLeading: !working,
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(LumoraSpacing.lg),
              children: [
                if (working) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      zipping ? c.cmpZipping : c.cmpProgressCount(done, total),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: LumoraSpacing.sm),
                  LinearProgressIndicator(
                    value: zipping ? null : (total == 0 ? 0 : done / total),
                  ),
                  const SizedBox(height: LumoraSpacing.lg),
                  LumoraButton(
                    label: c.cmpCancelRunAction,
                    outlined: true,
                    onPressed: cancel.requested
                        ? null
                        : () => setState(() => cancel.requested = true),
                  ),
                ] else if (failed) ...[
                  Text(
                    c.cmpExportDone(0, total),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: LumoraSpacing.sm),
                  Text(
                    c.cmpErrorExport,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ] else if (r != null) ...[
                  Text(
                    c.cmpExportDone(r.outputs.length, total),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(c.cmpExportBytes(formatBytes(r.bytes, locale))),
                  if (r.cancelled) Text(c.cmpExportCancelled),
                  if (r.failures.isNotEmpty) ...[
                    const SizedBox(height: LumoraSpacing.sm),
                    Text(
                      c.cmpExportFailures(r.failures.length),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    for (final reason in {...r.failures.values})
                      Text('• ${_code(reason, c)}'),
                  ],
                  if (archive != null)
                    Text(c.cmpZipReady(formatBytes(archiveBytes, locale))),
                  if (archiveError != null) Text(c.cmpZipFailed),
                  const SizedBox(height: LumoraSpacing.md),
                  if (r.outputs.isNotEmpty) ...[
                    LumoraButton(
                      label: c.cmpSaveGallery(r.outputs.length),
                      icon: Icons.photo_library_outlined,
                      onPressed: saving
                          ? null
                          : () async {
                              setState(() => saving = true);
                              final failed = await saveCampaignToGallery(
                                r,
                                s.platform,
                                widget.spec,
                              );
                              if (mounted) {
                                setState(() {
                                  saving = false;
                                  galleryFailed = failed;
                                });
                              }
                            },
                    ),
                    if (galleryFailed != null)
                      Text(
                        galleryFailed == 0
                            ? c.cmpGallerySaved(r.outputs.length)
                            : c.cmpGalleryPartial(
                                r.outputs.length - galleryFailed!,
                                galleryFailed!,
                              ),
                      ),
                    const SizedBox(height: LumoraSpacing.xs),
                    if (archive != null)
                      LumoraButton(
                        label: c.cmpShareZip,
                        icon: Icons.share_outlined,
                        outlined: true,
                        onPressed: () => share(archive!, zip: true),
                      )
                    else if (r.outputs.length == 1)
                      LumoraButton(
                        label: c.cmpShareOne,
                        icon: Icons.share_outlined,
                        outlined: true,
                        onPressed: () => share(r.outputs.single.file),
                      ),
                    const SizedBox(height: LumoraSpacing.xs),
                    Text(
                      c.cmpShareNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: LumoraSpacing.md),
                  for (final o in r.outputs)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(o.archiveName.split('/').last),
                      subtitle: Text(
                        '${o.width} × ${o.height} px, ${formatBytes(o.bytes, locale)}',
                      ),
                      trailing: archive == null && r.outputs.length > 1
                          ? IconButton(
                              tooltip: c.cmpShareOne,
                              icon: const Icon(Icons.share_outlined),
                              onPressed: () => share(o.file),
                            )
                          : null,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
