/// Campaign library and the campaign hub (setup steps and results).
library;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../projects/project_services.dart';
import 'campaign_choices.dart';
import 'campaign_catalog.dart';
import 'campaign_generator.dart' show campaignFormatLabel;
import 'campaign_layout.dart';
import 'campaign_model.dart';
import 'campaign_packs.dart';
import 'campaign_results.dart';
import 'campaign_session.dart';
import 'campaign_store.dart';

/// Opens the campaign library, or reports that storage is not ready.
Future<void> openCampaigns(BuildContext context) async {
  final env = ProjectServices.read(context)?.notifier?.environment;
  final copy = AppLocalizations.of(context)!;
  if (env == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(copy.cmpStorageUnavailable)));
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          CampaignLibraryScreen(store: CampaignStore(campaignsRootFor(env))),
    ),
  );
}

String _date(BuildContext context, DateTime t) =>
    MaterialLocalizations.of(context).formatMediumDate(t.toLocal());

enum _Sort { recent, name }

class CampaignLibraryScreen extends StatefulWidget {
  const CampaignLibraryScreen({super.key, required this.store});
  final CampaignStore store;
  @override
  State<CampaignLibraryScreen> createState() => _CampaignLibraryState();
}

class _CampaignLibraryState extends State<CampaignLibraryScreen> {
  late Future<CampaignScan> scan = widget.store.loadAll();
  final search = TextEditingController();
  String query = '';
  _Sort sort = _Sort.recent;

  AppLocalizations get c => AppLocalizations.of(context)!;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void reload() {
    final next = widget.store.loadAll();
    setState(() {
      scan = next;
    });
  }

  Future<void> create() async {
    final name = await askText(
      context,
      title: c.cmpNewTitle,
      label: c.cmpNameLabel,
      action: c.cmpCreateAction,
    );
    if (name == null || !mounted) return;
    try {
      final campaign = await widget.store.create(CampaignBrief(name: name));
      if (!mounted) return;
      await open(campaign);
    } on Object {
      if (mounted) _message(c.cmpSaveFailed);
    }
  }

  Future<void> open(Campaign campaign) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignScreen(store: widget.store, campaign: campaign),
      ),
    );
    if (mounted) reload();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> actions(Campaign campaign) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(c.cmpRenameAction),
              onTap: () => Navigator.pop(context, 'rename'),
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(c.cmpDuplicateAction),
              subtitle: Text(c.cmpDuplicateNote),
              onTap: () => Navigator.pop(context, 'duplicate'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(c.cmpDeleteAction),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    try {
      switch (choice) {
        case 'rename':
          final name = await askText(
            context,
            title: c.cmpRenameAction,
            label: c.cmpNameLabel,
            action: c.cmpSaveAction,
            initial: campaign.name,
          );
          if (name == null) return;
          await widget.store.save(
            campaign.copyWith(brief: campaign.brief.copyWith(name: name)),
          );
        case 'duplicate':
          await widget.store.duplicate(
            campaign,
            c.cmpCopyName(campaign.name).characters.take(80).toString(),
          );
        case 'delete':
          final ok = await confirm(
            context,
            title: c.cmpDeleteTitle(campaign.name),
            body: c.cmpDeleteBody,
            action: c.cmpDeleteAction,
          );
          if (!ok) return;
          await widget.store.delete(campaign.id);
      }
    } on Object {
      if (mounted) _message(c.cmpSaveFailed);
    }
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = LumoraThemeTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(c.campaignName)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: actionBarPadding(context),
          child: LumoraButton(
            label: c.cmpNewAction,
            icon: Icons.add,
            onPressed: create,
          ),
        ),
      ),
      body: FutureBuilder<CampaignScan>(
        future: scan,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(LumoraSpacing.lg),
              child: LumoraEmptyState(
                icon: Icons.error_outline,
                title: c.cmpLoadFailedTitle,
                message: c.cmpLoadFailedBody,
                action: LumoraButton(
                  label: c.cmpRetryAction,
                  onPressed: reload,
                ),
              ),
            );
          }
          final data = snap.data!;
          final q = query.trim().toLowerCase();
          final list = [
            for (final x in data.campaigns)
              if (q.isEmpty || x.name.toLowerCase().contains(q)) x,
          ];
          if (sort == _Sort.name) {
            list.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  LumoraSpacing.md,
                  LumoraSpacing.sm,
                  LumoraSpacing.md,
                  LumoraSpacing.md,
                ),
                children: [
                  if (data.campaigns.isEmpty && data.damaged.isEmpty)
                    LumoraEmptyState(
                      icon: Icons.campaign_outlined,
                      title: c.cmpEmptyTitle,
                      message: c.cmpEmptyBody,
                    )
                  else ...[
                    LumoraSearchBar(
                      label: c.cmpSearchHint,
                      controller: search,
                      onChanged: (v) => setState(() => query = v),
                    ),
                    const SizedBox(height: LumoraSpacing.sm),
                    Wrap(
                      spacing: LumoraSpacing.xs,
                      children: [
                        for (final s in _Sort.values)
                          ChoiceChip(
                            label: Text(
                              s == _Sort.recent
                                  ? c.cmpSortRecent
                                  : c.cmpSortName,
                            ),
                            selected: sort == s,
                            onSelected: (_) => setState(() => sort = s),
                          ),
                      ],
                    ),
                    const SizedBox(height: LumoraSpacing.sm),
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(LumoraSpacing.lg),
                        child: Text(c.cmpNoMatch),
                      ),
                    for (final x in list)
                      _CampaignTile(
                        campaign: x,
                        updated: _date(context, x.updatedAt),
                        onOpen: () => open(x),
                        onMore: () => actions(x),
                      ),
                    for (final d in data.damaged)
                      ListTile(
                        leading: Icon(
                          Icons.report_outlined,
                          color: tokens.secondaryText,
                        ),
                        title: Text(
                          d.tooNew ? c.cmpTooNewTitle : c.cmpDamagedTitle,
                        ),
                        subtitle: Text(
                          d.tooNew ? c.cmpTooNewBody : c.cmpDamagedBody,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CampaignTile extends StatelessWidget {
  const _CampaignTile({
    required this.campaign,
    required this.updated,
    required this.onOpen,
    required this.onMore,
  });
  final Campaign campaign;
  final String updated;
  final VoidCallback onOpen, onMore;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final done = campaign.count(ItemState.done);
    final status = switch (campaign.job) {
      JobState.interrupted => c.cmpStatusInterrupted,
      JobState.paused => c.cmpStatusPaused,
      _ when campaign.count(ItemState.failed) > 0 => c.cmpStatusFailed(
        campaign.count(ItemState.failed),
      ),
      _ => null,
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xs),
      leading: const CircleAvatar(child: Icon(Icons.campaign_outlined)),
      title: Text(campaign.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          c.cmpLibraryCounts(campaign.products.length, done),
          c.cmpUpdated(updated),
          if (campaign.exports.isNotEmpty)
            c.cmpExportsCount(campaign.exports.length),
          ?status,
        ].join('\n'),
      ),
      isThreeLine: true,
      onTap: onOpen,
      trailing: IconButton(
        tooltip: c.cmpMoreActions,
        icon: const Icon(Icons.more_vert),
        onPressed: onMore,
      ),
    );
  }
}

/// A single-field dialog. Returns trimmed text, or null when cancelled.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  String initial = '',
  int maxLength = 80,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (context) => _TextDialog(
      title: title,
      label: label,
      action: action,
      initial: initial,
      maxLength: maxLength,
    ),
  );
  final text = result?.trim();
  return text == null || text.isEmpty ? null : text;
}

/// Owns its controller, so it is disposed only after the closing
/// animation stops using it.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.label,
    required this.action,
    required this.initial,
    required this.maxLength,
  });
  final String title, label, action, initial;
  final int maxLength;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: widget.maxLength,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(c.cmpCancelAction),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: Text(widget.action),
        ),
      ],
    );
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final c = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c.cmpCancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

/// The campaign hub: ordered setup steps, then results.
class CampaignScreen extends StatefulWidget {
  const CampaignScreen({
    super.key,
    required this.store,
    required this.campaign,
  });
  final CampaignStore store;
  final Campaign campaign;
  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen> {
  CampaignSession? session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (session == null) {
      final services = ProjectServices.read(context)!;
      session = CampaignSession(
        store: widget.store,
        library: services.notifier!,
        platform: services.platform,
        campaign: widget.campaign,
        language: language,
      );
      session!.refreshEdited();
    } else {
      session!.language = language;
    }
  }

  @override
  void dispose() {
    session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final s = session!;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => DefaultTabController(
        length: 2,
        initialIndex: s.campaign.items.isEmpty ? 0 : 1,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              s.campaign.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            bottom: TabBar(
              // Long tab names stay whole at large text sizes.
              isScrollable: MediaQuery.textScalerOf(context).scale(1) > 1.3,
              tabAlignment: MediaQuery.textScalerOf(context).scale(1) > 1.3
                  ? TabAlignment.start
                  : null,
              tabs: [
                Tab(text: c.cmpSetupTab),
                Tab(text: c.cmpResultsTab(s.campaign.count(ItemState.done))),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              CampaignSetup(session: s),
              CampaignResults(session: s),
            ],
          ),
        ),
      ),
    );
  }
}

class CampaignSetup extends StatelessWidget {
  const CampaignSetup({super.key, required this.session});
  final CampaignSession session;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final campaign = session.campaign;
    final brief = campaign.brief;
    final withPhoto = campaign.products.where((p) => p.image != null).length;
    final steps = <(IconData, String, String, bool, Future<void> Function())>[
      (
        Icons.edit_note,
        c.cmpBriefStep,
        brief.cta.isEmpty && brief.business.isEmpty
            ? c.cmpBriefEmpty
            : [brief.business, brief.cta].where((v) => v.isNotEmpty).join(', '),
        brief.business.isNotEmpty || brief.cta.isNotEmpty,
        () => openBrief(context, session),
      ),
      (
        Icons.inventory_2_outlined,
        c.cmpProductsStep,
        campaign.products.isEmpty
            ? c.cmpProductsEmpty
            : c.cmpProductsSummary(campaign.products.length, withPhoto),
        withPhoto > 0,
        () => openCatalog(context, session),
      ),
      (
        Icons.palette_outlined,
        c.cmpBrandStep,
        campaign.brand?.name ?? c.cmpBrandNone,
        true,
        () => chooseBrand(context, session),
      ),
      (
        Icons.dashboard_customize_outlined,
        c.cmpPacksStep,
        campaign.packs.isEmpty
            ? c.cmpPacksEmpty
            : campaign.packs
                  .map((id) => campaignPackById(id)?.name(language) ?? id)
                  .join(', '),
        campaign.packs.isNotEmpty,
        () => openPacks(context, session),
      ),
      (
        Icons.aspect_ratio,
        c.cmpFormatsStep,
        campaign.formats.isEmpty
            ? c.cmpFormatsEmpty
            : campaign.formats.map(campaignFormatLabel).join(', '),
        campaign.formats.isNotEmpty,
        () => openFormats(context, session),
      ),
    ];
    final ready =
        withPhoto > 0 &&
        campaign.packs.isNotEmpty &&
        campaign.formats.isNotEmpty;
    final busy = session.runner.running;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(LumoraSpacing.md),
          children: [
            if (campaign.job == JobState.interrupted)
              _Notice(
                icon: Icons.pause_circle_outline,
                text: c.cmpInterruptedNotice(
                  campaign.count(ItemState.done),
                  campaign.items.length,
                ),
              ),
            Text(
              c.cmpSetupIntro,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: LumoraSpacing.sm),
            for (final (i, step) in steps.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: !busy,
                leading: CircleAvatar(
                  child: step.$4 && i != 2
                      ? const Icon(Icons.check, size: 20)
                      : Text('${i + 1}'),
                ),
                title: Text(step.$2),
                subtitle: Text(
                  step.$3,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Icon(step.$1),
                onTap: step.$5,
              ),
            const SizedBox(height: LumoraSpacing.lg),
            LumoraButton(
              label: c.cmpReviewAction,
              icon: Icons.fact_check_outlined,
              onPressed: ready && !busy
                  ? () => reviewPlan(context, session)
                  : null,
            ),
            if (!ready) ...[
              const SizedBox(height: LumoraSpacing.xs),
              Text(c.cmpNotReady, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: LumoraSpacing.md),
      padding: const EdgeInsets.all(LumoraSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(LumoraRadius.medium),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.onSecondaryContainer),
          const SizedBox(width: LumoraSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
