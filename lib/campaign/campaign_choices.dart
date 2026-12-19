/// Campaign brief, pack, output size and brand choices.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../design/brand_panel.dart' show showBrands;
import '../design/design_document.dart';
import '../design/design_renderer.dart';
import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'campaign_binding.dart' show campaignTexts;
import 'campaign_generator.dart' show campaignFormatLabel;
import 'campaign_layout.dart';
import 'campaign_model.dart';
import 'campaign_packs.dart';
import 'campaign_session.dart';

void _failed(BuildContext context) {
  final c = AppLocalizations.of(context)!;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(c.cmpSaveFailed)));
}

String objectiveName(CampaignObjective o, AppLocalizations c) => switch (o) {
  CampaignObjective.launch => c.cmpObjectiveLaunch,
  CampaignObjective.flashSale => c.cmpObjectiveFlashSale,
  CampaignObjective.seasonal => c.cmpObjectiveSeasonal,
  CampaignObjective.newArrival => c.cmpObjectiveNewArrival,
  CampaignObjective.awareness => c.cmpObjectiveAwareness,
  CampaignObjective.catalog => c.cmpObjectiveCatalog,
  CampaignObjective.service => c.cmpObjectiveService,
  CampaignObjective.event => c.cmpObjectiveEvent,
};

/// Packs that suit each objective first; all packs stay available.
const _suggested = <CampaignObjective, List<String>>{
  CampaignObjective.launch: ['launch', 'new-arrival'],
  CampaignObjective.flashSale: ['flash-sale', 'seasonal'],
  CampaignObjective.seasonal: ['seasonal', 'flash-sale'],
  CampaignObjective.newArrival: ['new-arrival', 'fashion'],
  CampaignObjective.awareness: ['awareness', 'local'],
  CampaignObjective.catalog: ['catalog', 'electronics'],
  CampaignObjective.service: ['service', 'local'],
  CampaignObjective.event: ['seasonal', 'awareness'],
};

Future<void> openBrief(BuildContext context, CampaignSession session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => BriefScreen(session: session)),
    );

class BriefScreen extends StatefulWidget {
  const BriefScreen({super.key, required this.session});
  final CampaignSession session;
  @override
  State<BriefScreen> createState() => _BriefScreenState();
}

class _BriefScreenState extends State<BriefScreen> {
  late final brief = widget.session.campaign.brief;
  late final name = TextEditingController(text: brief.name);
  late final description = TextEditingController(text: brief.description);
  late final cta = TextEditingController(text: brief.cta);
  late final contact = TextEditingController(text: brief.contact);
  late final business = TextEditingController(text: brief.business);
  late final promo = TextEditingController(text: brief.promo);
  late final terms = TextEditingController(text: brief.terms);
  late CampaignObjective objective = brief.objective;
  late CampaignCurrency currency = brief.currency;
  late DateTime? start = brief.start, end = brief.end;
  String? error;

  bool get pricesSet => widget.session.campaign.products.any(
    (p) => p.price != null || p.salePrice != null,
  );

  @override
  void dispose() {
    for (final c in [name, description, cta, contact, business, promo, terms]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? start : end) ?? start ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => isStart ? start = picked : end = picked);
  }

  Future<void> save() async {
    final c = AppLocalizations.of(context)!;
    final CampaignBrief next;
    try {
      next = CampaignBrief(
        name: name.text,
        objective: objective,
        description: description.text,
        currency: currency,
        cta: cta.text,
        contact: contact.text,
        business: business.text,
        terms: terms.text,
        promo: promo.text,
        start: start,
        end: end,
      );
    } on FormatException {
      setState(() {
        error = name.text.trim().isEmpty
            ? c.cmpNameRequired
            : start != null && end != null && end!.isBefore(start!)
            ? c.cmpDatesInvalid
            : c.cmpTextTooLong;
      });
      return;
    }
    try {
      await widget.session.update((x) => x.copyWith(brief: next));
      if (mounted) Navigator.pop(context);
    } on Object {
      if (mounted) _failed(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final local = MaterialLocalizations.of(context);
    Widget field(
      TextEditingController ctl,
      String label,
      int max, {
      int lines = 1,
      String? help,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: LumoraSpacing.sm),
      child: TextField(
        controller: ctl,
        maxLength: max,
        minLines: 1,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          helperText: help,
          helperMaxLines: 3,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(c.cmpBriefStep)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            children: [
              field(name, c.cmpNameLabel, 80),
              DropdownButtonFormField<CampaignObjective>(
                initialValue: objective,
                isExpanded: true,
                decoration: InputDecoration(labelText: c.cmpObjectiveLabel),
                items: [
                  for (final o in CampaignObjective.values)
                    DropdownMenuItem(
                      value: o,
                      child: Text(
                        objectiveName(o, c),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => objective = v ?? objective),
              ),
              const SizedBox(height: LumoraSpacing.md),
              field(business, c.cmpBusinessLabel, 60),
              field(cta, c.cmpCtaLabel, 40, help: c.cmpCtaHelp),
              field(contact, c.cmpContactLabel, 80),
              field(promo, c.cmpPromoLabel, 60, help: c.cmpPromoHelp),
              field(description, c.cmpDescriptionLabel, 300, lines: 4),
              DropdownButtonFormField<CampaignCurrency>(
                initialValue: currency,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: c.cmpCurrencyLabel,
                  helperText: pricesSet ? c.cmpCurrencyLocked : null,
                  helperMaxLines: 3,
                ),
                items: [
                  for (final x in CampaignCurrency.values)
                    DropdownMenuItem(value: x, child: Text(x.code)),
                ],
                onChanged: pricesSet
                    ? null
                    : (v) => setState(() => currency = v ?? currency),
              ),
              const SizedBox(height: LumoraSpacing.md),
              Text(
                c.cmpPeriodLabel,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(c.cmpStartDate),
                subtitle: start == null
                    ? null
                    : Text(local.formatMediumDate(start!)),
                onTap: () => pickDate(true),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_available_outlined),
                title: Text(c.cmpEndDate),
                subtitle: end == null
                    ? null
                    : Text(local.formatMediumDate(end!)),
                onTap: () => pickDate(false),
              ),
              if (start != null || end != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => setState(() => start = end = null),
                    child: Text(c.cmpClearDates),
                  ),
                ),
              const SizedBox(height: LumoraSpacing.md),
              field(terms, c.cmpTermsLabel, 200, lines: 3),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: LumoraSpacing.sm),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              LumoraButton(label: c.cmpSaveAction, onPressed: save),
            ],
          ),
        ),
      ),
    );
  }
}

const _sampleImage = '00000000000000000000000000000000-1000x1000.png';

/// A real render of [pack] with sample or catalog text and a neutral box
/// where the product photo goes.
class PackPreview extends StatelessWidget {
  const PackPreview({
    super.key,
    required this.pack,
    required this.format,
    required this.texts,
  });
  final CampaignPack pack;
  final CampaignFormat format;
  final Map<CampaignSlot, String> texts;

  @override
  Widget build(BuildContext context) {
    final page = pack.layout(format, CampaignCopy(texts, image: _sampleImage));
    return AspectRatio(
      aspectRatio: format.size.width / format.size.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: CustomPaint(
          painter: DesignRenderer(page, null, const {}, placeholders: true),
        ),
      ),
    );
  }
}

Map<CampaignSlot, String> sampleTexts(
  CampaignPack pack,
  Campaign campaign,
  String language,
) {
  final product =
      campaign.products.firstOrNull ??
      CampaignProduct(
        id: '0' * 32,
        name: language == 'id' ? 'Nama produk' : 'Product name',
        price: campaign.brief.currency.decimals == 0 ? 150000 : 1500,
        salePrice: campaign.brief.currency.decimals == 0 ? 120000 : 1200,
      );
  return campaignTexts(
    pack,
    product,
    campaign.brief,
    brand: campaign.brand,
    language: language,
  );
}

Future<void> openPacks(BuildContext context, CampaignSession session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PacksScreen(session: session)),
    );

class PacksScreen extends StatefulWidget {
  const PacksScreen({super.key, required this.session});
  final CampaignSession session;
  @override
  State<PacksScreen> createState() => _PacksScreenState();
}

class _PacksScreenState extends State<PacksScreen> {
  late final selected = {...widget.session.campaign.packs};

  Future<void> save() async {
    try {
      await widget.session.update(
        (x) => x.copyWith(
          packs: [
            for (final p in campaignPacks)
              if (selected.contains(p.id)) p.id,
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } on Object {
      if (mounted) _failed(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final campaign = widget.session.campaign;
    final suggested = _suggested[campaign.brief.objective] ?? const [];
    final ordered = [
      for (final id in suggested) ?campaignPackById(id),
      for (final p in campaignPacks)
        if (!suggested.contains(p.id)) p,
    ];
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(c.cmpPacksStep)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: actionBarPadding(context),
          child: LumoraButton(
            label: c.cmpUsePacks(selected.length),
            onPressed: save,
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            sliver: SliverToBoxAdapter(child: Text(c.cmpPacksIntro)),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.md),
            sliver: SliverGrid.builder(
              // The preview keeps about 180 dp; the labels below grow with
              // the text size instead of squeezing it.
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: LumoraSpacing.sm,
                crossAxisSpacing: LumoraSpacing.sm,
                mainAxisExtent:
                    180 + MediaQuery.textScalerOf(context).scale(110),
              ),
              itemCount: ordered.length,
              itemBuilder: (context, i) {
                final pack = ordered[i];
                final on = selected.contains(pack.id);
                return Semantics(
                  selected: on,
                  button: true,
                  label: pack.name(language),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(LumoraRadius.medium),
                    onTap: () => setState(
                      () =>
                          on ? selected.remove(pack.id) : selected.add(pack.id),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(LumoraSpacing.xs),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          LumoraRadius.medium,
                        ),
                        border: Border.all(
                          color: on ? scheme.primary : scheme.outlineVariant,
                          width: on ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Center(
                              child: ExcludeSemantics(
                                child: PackPreview(
                                  pack: pack,
                                  format: const CampaignFormat(
                                    DesignFormat.post,
                                  ),
                                  texts: sampleTexts(pack, campaign, language),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: LumoraSpacing.xs),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pack.name(language),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              Icon(
                                on ? Icons.check_circle : Icons.circle_outlined,
                                color: on ? scheme.primary : scheme.outline,
                              ),
                            ],
                          ),
                          if (suggested.contains(pack.id))
                            Text(
                              c.cmpSuggested,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          if (pack.required.contains(CampaignField.discount))
                            Text(
                              c.cmpNeedsSalePrice,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: LumoraSpacing.lg)),
        ],
      ),
    );
  }
}

Future<void> openFormats(BuildContext context, CampaignSession session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FormatsScreen(session: session)),
    );

const presetFormats = [
  DesignFormat.post,
  DesignFormat.portrait,
  DesignFormat.story,
  DesignFormat.thumbnail,
  DesignFormat.landscape,
  DesignFormat.marketplace,
  DesignFormat.poster,
];

class FormatsScreen extends StatefulWidget {
  const FormatsScreen({super.key, required this.session});
  final CampaignSession session;
  @override
  State<FormatsScreen> createState() => _FormatsScreenState();
}

class _FormatsScreenState extends State<FormatsScreen> {
  late final selected = [...widget.session.campaign.formats];

  Future<void> addCustom() async {
    final size = await showDialog<CampaignFormat>(
      context: context,
      builder: (_) => const _CustomSizeDialog(),
    );
    if (size != null && !selected.contains(size)) {
      setState(() => selected.add(size));
    }
  }

  Future<void> save() async {
    try {
      await widget.session.update((x) => x.copyWith(formats: selected));
      if (mounted) Navigator.pop(context);
    } on Object {
      if (mounted) _failed(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final full = selected.length >= CampaignLimits.formats;
    return Scaffold(
      appBar: AppBar(title: Text(c.cmpFormatsStep)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: actionBarPadding(context),
          child: LumoraButton(
            label: c.cmpUseFormats(selected.length),
            onPressed: save,
          ),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            children: [
              Text(c.cmpFormatsIntro),
              const SizedBox(height: LumoraSpacing.sm),
              for (final f in presetFormats)
                () {
                  final format = CampaignFormat(f);
                  final on = selected.contains(format);
                  final s = f.size;
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: on,
                    onChanged: !on && full
                        ? null
                        : (v) => setState(
                            () => v!
                                ? selected.add(format)
                                : selected.remove(format),
                          ),
                    title: Text(campaignFormatLabel(format)),
                    subtitle: Text(
                      '${s.width.toInt()} × ${s.height.toInt()} px',
                    ),
                    secondary: _Shape(size: s),
                  );
                }(),
              for (final f in selected.where(
                (f) => f.format == DesignFormat.custom,
              ))
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  onChanged: (_) => setState(() => selected.remove(f)),
                  title: Text(c.cmpCustomLabel),
                  subtitle: Text('${f.width} × ${f.height} px'),
                  secondary: _Shape(size: f.size),
                ),
              const SizedBox(height: LumoraSpacing.sm),
              OutlinedButton.icon(
                onPressed: full ? null : addCustom,
                icon: const Icon(Icons.add),
                label: Text(c.cmpCustomTitle),
              ),
              const SizedBox(height: LumoraSpacing.sm),
              Text(
                c.cmpFormatsNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The output's proportions, drawn to scale.
class _Shape extends StatelessWidget {
  const _Shape({required this.size});
  final Size size;
  @override
  Widget build(BuildContext context) {
    final scale = 36 / size.longestSide;
    return SizedBox(
      width: 40,
      height: 40,
      child: Center(
        child: Container(
          width: size.width * scale,
          height: size.height * scale,
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).colorScheme.primary,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

Future<void> chooseBrand(BuildContext context, CampaignSession session) async {
  final c = AppLocalizations.of(context)!;
  final root = session.library.environment?.projectsRoot.parent;
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(c.cmpBrandPick),
            subtitle: Text(c.cmpBrandPickNote),
            onTap: () => Navigator.pop(context, 'pick'),
          ),
          ListTile(
            leading: const Icon(Icons.format_color_reset_outlined),
            title: Text(c.cmpBrandNone),
            subtitle: Text(c.cmpBrandNoneNote),
            onTap: () => Navigator.pop(context, 'none'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  try {
    if (choice == 'none') {
      await session.useBrand(null);
    } else if (root != null) {
      await showBrands(context, Directory('${root.path}/brands'), (kit) async {
        try {
          await session.useBrand(kit);
        } on Object {
          if (context.mounted) _failed(context);
        }
      }, (_) async {});
    }
  } on Object {
    if (context.mounted) _failed(context);
  }
}

/// Width and height for a custom output. Owns its controllers, so they are
/// disposed only after the closing animation stops using them.
class _CustomSizeDialog extends StatefulWidget {
  const _CustomSizeDialog();
  @override
  State<_CustomSizeDialog> createState() => _CustomSizeDialogState();
}

class _CustomSizeDialogState extends State<_CustomSizeDialog> {
  final width = TextEditingController(), height = TextEditingController();
  String? error;

  @override
  void dispose() {
    width.dispose();
    height.dispose();
    super.dispose();
  }

  void add() {
    final c = AppLocalizations.of(context)!;
    try {
      Navigator.pop(
        context,
        CampaignFormat.custom(
          int.parse(width.text.trim()),
          int.parse(height.text.trim()),
        ),
      );
    } on FormatException {
      setState(() => error = c.cmpCustomInvalid(minCanvasEdge, maxCanvasEdge));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(c.cmpCustomTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: width,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: c.cmpWidthLabel),
          ),
          TextField(
            controller: height,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: c.cmpHeightLabel,
              errorText: error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(c.cmpCancelAction),
        ),
        FilledButton(onPressed: add, child: Text(c.cmpAddAction)),
      ],
    );
  }
}
