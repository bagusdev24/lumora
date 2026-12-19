/// The campaign's local product catalog and CSV import.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design/brand_panel.dart' show pickLayerImage;
import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'campaign_csv.dart';
import 'campaign_layout.dart';
import 'campaign_model.dart';
import 'campaign_session.dart';

Future<void> openCatalog(BuildContext context, CampaignSession session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CatalogScreen(session: session)),
    );

enum _Order { added, name, price }

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.session});
  final CampaignSession session;
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final search = TextEditingController();
  String? category;
  _Order order = _Order.added;
  final picked = <String>{};

  CampaignSession get s => widget.session;
  AppLocalizations get c => AppLocalizations.of(context)!;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> change(Campaign Function(Campaign) fn) async {
    try {
      await s.update(fn);
    } on Object {
      if (mounted) _message(c.cmpSaveFailed);
    }
    if (mounted) setState(() {});
  }

  Future<void> edit([CampaignProduct? product]) async {
    final result = await Navigator.of(context).push<CampaignProduct>(
      MaterialPageRoute(
        builder: (_) => ProductForm(session: s, product: product),
      ),
    );
    if (result == null) return;
    await change(
      (x) => x.copyWith(
        products: product == null
            ? [...x.products, result]
            : [for (final p in x.products) p.id == result.id ? result : p],
      ),
    );
  }

  Future<void> duplicate(CampaignProduct p) => change(
    (x) => x.copyWith(
      products: [
        ...x.products,
        p.copyWith(
          id: newProductId(),
          name: c.cmpCopyName(p.name).characters.take(80).toString(),
          sku: '',
        ),
      ],
    ),
  );

  /// Items generated from a deleted product stay in Results until removed.
  Future<void> delete(Set<String> ids) async {
    final used = s.campaign.items.any((i) => ids.contains(i.product));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(c.cmpDeleteProductsTitle(ids.length)),
        content: Text(used ? c.cmpDeleteProductsUsed : c.cmpDeleteProductsBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(c.cmpCancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(c.cmpDeleteAction),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (used) {
      await s.remove({
        for (final i in s.campaign.items)
          if (ids.contains(i.product)) i.id,
      });
    }
    await change(
      (x) => x.copyWith(
        products: [
          for (final p in x.products)
            if (!ids.contains(p.id)) p,
        ],
      ),
    );
    picked.clear();
  }

  Future<void> import() async {
    final added = await Navigator.of(context).push<List<CampaignProduct>>(
      MaterialPageRoute(builder: (_) => CsvImportScreen(session: s)),
    );
    if (added == null || added.isEmpty || !mounted) return;
    await change((x) {
      final bySku = {
        for (final p in added)
          if (p.sku.isNotEmpty) p.sku.toLowerCase(): p,
      };
      // Rows that match an existing SKU update that product, keeping its photo.
      final updated = [
        for (final p in x.products)
          if (p.sku.isNotEmpty && bySku.containsKey(p.sku.toLowerCase()))
            bySku
                .remove(p.sku.toLowerCase())!
                .copyWith(id: p.id, image: p.image, extraImages: p.extraImages)
          else
            p,
      ];
      return x.copyWith(
        products: [
          ...updated,
          for (final p in added)
            if (p.sku.isEmpty || bySku.containsKey(p.sku.toLowerCase())) p,
        ],
      );
    });
    if (mounted) _message(c.cmpImported(added.length));
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final campaign = s.campaign;
    final currency = campaign.brief.currency;
    final categories = {
      for (final p in campaign.products)
        if (p.category.isNotEmpty) p.category,
    }.toList()..sort();
    final q = search.text.trim().toLowerCase();
    final list = [
      for (final p in campaign.products)
        if ((category == null || p.category == category) &&
            (q.isEmpty ||
                p.name.toLowerCase().contains(q) ||
                p.sku.toLowerCase().contains(q)))
          p,
    ];
    switch (order) {
      case _Order.name:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case _Order.price:
        list.sort(
          (a, b) => (a.salePrice ?? a.price ?? 0).compareTo(
            b.salePrice ?? b.price ?? 0,
          ),
        );
      case _Order.added:
    }
    final full = campaign.products.length >= CampaignLimits.products;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          picked.isEmpty ? c.cmpProductsStep : c.cmpSelected(picked.length),
        ),
        actions: [
          if (picked.isNotEmpty)
            IconButton(
              tooltip: c.cmpDeleteAction,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => delete({...picked}),
            )
          else
            IconButton(
              tooltip: c.cmpImportCsv,
              icon: const Icon(Icons.upload_file_outlined),
              onPressed: full ? null : import,
            ),
        ],
      ),
      bottomNavigationBar: picked.isEmpty && !full
          ? SafeArea(
              child: Padding(
                padding: actionBarPadding(context),
                child: LumoraButton(
                  label: c.cmpAddProduct,
                  icon: Icons.add,
                  onPressed: edit,
                ),
              ),
            )
          : null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: campaign.products.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(LumoraSpacing.md),
                  children: [
                    LumoraEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: c.cmpCatalogEmptyTitle,
                      message: c.cmpCatalogEmptyBody,
                      action: Wrap(
                        spacing: LumoraSpacing.xs,
                        runSpacing: LumoraSpacing.xs,
                        children: [
                          LumoraButton(
                            label: c.cmpAddProduct,
                            icon: Icons.add,
                            onPressed: edit,
                          ),
                          LumoraButton(
                            label: c.cmpImportCsv,
                            icon: Icons.upload_file_outlined,
                            outlined: true,
                            onPressed: import,
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    LumoraSpacing.md,
                    LumoraSpacing.sm,
                    LumoraSpacing.md,
                    LumoraSpacing.md,
                  ),
                  children: [
                    LumoraSearchBar(
                      label: c.cmpSearchProducts,
                      controller: search,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: LumoraSpacing.xs),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final o in _Order.values)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: LumoraSpacing.xs,
                              ),
                              child: ChoiceChip(
                                label: Text(switch (o) {
                                  _Order.added => c.cmpSortAdded,
                                  _Order.name => c.cmpSortName,
                                  _Order.price => c.cmpSortPrice,
                                }),
                                selected: order == o,
                                onSelected: (_) => setState(() => order = o),
                              ),
                            ),
                          if (categories.isNotEmpty) ...[
                            const SizedBox(width: LumoraSpacing.sm),
                            DropdownButton<String?>(
                              value: category,
                              hint: Text(c.cmpAllCategories),
                              items: [
                                DropdownMenuItem(
                                  child: Text(c.cmpAllCategories),
                                ),
                                for (final x in categories)
                                  DropdownMenuItem(value: x, child: Text(x)),
                              ],
                              onChanged: (v) => setState(() => category = v),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: LumoraSpacing.xs),
                    if (list.isEmpty) Text(c.cmpNoMatch),
                    for (final p in list)
                      _ProductTile(
                        product: p,
                        session: s,
                        price: p.salePrice ?? p.price,
                        currency: currency,
                        language: language,
                        selected: picked.contains(p.id),
                        selecting: picked.isNotEmpty,
                        onTap: () => picked.isNotEmpty
                            ? setState(
                                () => picked.contains(p.id)
                                    ? picked.remove(p.id)
                                    : picked.add(p.id),
                              )
                            : edit(p),
                        onLongPress: () => setState(() => picked.add(p.id)),
                        onDuplicate: full ? null : () => duplicate(p),
                      ),
                    if (full)
                      Padding(
                        padding: const EdgeInsets.all(LumoraSpacing.sm),
                        child: Text(c.cmpCatalogFull(CampaignLimits.products)),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.session,
    required this.price,
    required this.currency,
    required this.language,
    required this.selected,
    required this.selecting,
    required this.onTap,
    required this.onLongPress,
    required this.onDuplicate,
  });
  final CampaignProduct product;
  final CampaignSession session;
  final int? price;
  final CampaignCurrency currency;
  final String language;
  final bool selected, selecting;
  final VoidCallback onTap, onLongPress;
  final VoidCallback? onDuplicate;

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final image = product.image;
    final preview = image == null ? null : _thumbFile(session, image);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.xs),
      selected: selected,
      onTap: onTap,
      onLongPress: onLongPress,
      leading: SizedBox(
        width: 56,
        height: 56,
        child: selecting
            ? Icon(selected ? Icons.check_circle : Icons.circle_outlined)
            : ClipRRect(
                borderRadius: BorderRadius.circular(LumoraRadius.small),
                child: preview == null
                    ? ColoredBox(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          semanticLabel: c.cmpNoPhoto,
                        ),
                      )
                    : Image.file(
                        preview,
                        fit: BoxFit.cover,
                        cacheWidth: 168,
                        semanticLabel: product.name,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                      ),
              ),
      ),
      title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.sku.isNotEmpty) Text(product.sku),
          // A price never breaks across lines or loses digits: at very large
          // text sizes in a narrow list it is drawn smaller instead.
          if (price != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(currency.format(price!, language), maxLines: 1),
            ),
          if (product.image == null) Text(c.cmpNoPhoto),
        ],
      ),
      trailing: onDuplicate == null || selecting
          ? null
          : IconButton(
              tooltip: c.cmpDuplicateAction,
              icon: const Icon(Icons.copy_outlined),
              onPressed: onDuplicate,
            ),
    );
  }
}

/// The preview when one exists (large originals), else the original.
File _thumbFile(CampaignSession s, String ref) {
  final preview = s.vault.previewFile(ref);
  return preview.existsSync() ? preview : s.vault.file(ref);
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, required this.session, this.product});
  final CampaignSession session;
  final CampaignProduct? product;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  late final p = widget.product;
  late final currency = widget.session.campaign.brief.currency;
  late final name = TextEditingController(text: p?.name);
  late final sku = TextEditingController(text: p?.sku);
  late final category = TextEditingController(text: p?.category);
  late final description = TextEditingController(text: p?.description);
  late final price = TextEditingController(text: _plain(p?.price));
  late final sale = TextEditingController(text: _plain(p?.salePrice));
  late final availability = TextEditingController(text: p?.availability);
  late final promo = TextEditingController(text: p?.promo);
  late final cta = TextEditingController(text: p?.cta);
  late String? image = p?.image;
  String? priceError, saleError, error;
  bool picking = false;

  String _plain(int? v) {
    if (v == null) return '';
    if (currency.decimals == 0) return '$v';
    return (v / 100).toStringAsFixed(2);
  }

  @override
  void dispose() {
    for (final x in [
      name,
      sku,
      category,
      description,
      price,
      sale,
      availability,
      promo,
      cta,
    ]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> pickImage() async {
    setState(() => picking = true);
    final ref = await pickLayerImage(context, widget.session.vault);
    if (!mounted) return;
    setState(() {
      picking = false;
      if (ref != null) image = ref;
    });
  }

  void save() {
    final c = AppLocalizations.of(context)!;
    int? regular, promoPrice;
    priceError = saleError = error = null;
    try {
      regular = parsePrice(price.text, currency);
    } on FormatException {
      priceError = c.cmpPriceInvalid;
    }
    try {
      promoPrice = parsePrice(sale.text, currency);
    } on FormatException {
      saleError = c.cmpPriceInvalid;
    }
    if (regular != null && promoPrice != null && promoPrice > regular) {
      saleError = c.cmpSaleAbovePrice;
    }
    if (priceError != null || saleError != null) {
      setState(() {});
      return;
    }
    try {
      Navigator.pop(
        context,
        CampaignProduct(
          id: p?.id ?? newProductId(),
          name: name.text,
          sku: sku.text,
          category: category.text,
          description: description.text,
          price: regular,
          salePrice: promoPrice,
          image: image,
          extraImages: p?.extraImages ?? const [],
          availability: availability.text,
          promo: promo.text,
          cta: cta.text,
        ),
      );
    } on FormatException {
      setState(
        () => error = name.text.trim().isEmpty
            ? c.cmpNameRequired
            : c.cmpTextTooLong,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    Widget field(
      TextEditingController ctl,
      String label,
      int max, {
      int lines = 1,
      String? errorText,
      String? help,
      TextInputType? keyboard,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: LumoraSpacing.sm),
      child: TextField(
        controller: ctl,
        maxLength: max,
        minLines: 1,
        maxLines: lines,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          helperText: help,
          helperMaxLines: 3,
        ),
      ),
    );
    final discount = () {
      try {
        final r = parsePrice(price.text, currency),
            s = parsePrice(sale.text, currency);
        if (r == null || s == null || s > r) return null;
        return CampaignProduct(
          id: '0' * 32,
          name: 'x',
          price: r,
          salePrice: s,
        ).discountPercent;
      } on FormatException {
        return null;
      }
    }();
    final preview = image == null ? null : _thumbFile(widget.session, image!);
    return Scaffold(
      appBar: AppBar(
        title: Text(p == null ? c.cmpAddProduct : c.cmpEditProduct),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(LumoraRadius.medium),
                      child: preview == null
                          ? ColoredBox(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              child: const Icon(
                                Icons.add_photo_alternate_outlined,
                              ),
                            )
                          : Image.file(
                              preview,
                              fit: BoxFit.contain,
                              cacheWidth: 288,
                              semanticLabel: c.cmpProductPhoto,
                            ),
                    ),
                  ),
                  const SizedBox(width: LumoraSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.cmpPhotoNote,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: LumoraSpacing.xs),
                        LumoraButton(
                          label: image == null
                              ? c.cmpChoosePhoto
                              : c.cmpReplacePhoto,
                          icon: Icons.photo_library_outlined,
                          outlined: true,
                          onPressed: picking ? null : pickImage,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LumoraSpacing.md),
              field(name, c.cmpProductNameLabel, 80),
              field(sku, c.cmpSkuLabel, 40),
              field(category, c.cmpCategoryLabel, 40),
              field(description, c.cmpDescriptionLabel, 300, lines: 4),
              field(
                price,
                c.cmpPriceLabel(currency.code),
                20,
                errorText: priceError,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
              field(
                sale,
                c.cmpSalePriceLabel(currency.code),
                20,
                errorText: saleError,
                help: discount == null
                    ? c.cmpDiscountNone
                    : c.cmpDiscountDerived(discount),
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
              field(promo, c.cmpPromoLabel, 60, help: c.cmpPromoHelp),
              field(cta, c.cmpCtaLabel, 40, help: c.cmpProductCtaHelp),
              field(availability, c.cmpAvailabilityLabel, 30),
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
              LumoraButton(
                label: c.cmpSaveAction,
                onPressed: picking ? null : save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CsvImportScreen extends StatefulWidget {
  const CsvImportScreen({super.key, required this.session});
  final CampaignSession session;
  @override
  State<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends State<CsvImportScreen> {
  final text = TextEditingController();
  CsvImport? result;
  String? error;
  bool replaceExisting = false;

  AppLocalizations get c => AppLocalizations.of(context)!;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  String _code(String code) => switch (code) {
    'missingName' => c.cmpCsvMissingName,
    'price' => c.cmpCsvPrice,
    'salePrice' => c.cmpCsvSalePrice,
    'saleAbovePrice' => c.cmpSaleAbovePrice,
    'currency' => c.cmpCsvCurrency(widget.session.campaign.brief.currency.code),
    'tooLong' => c.cmpTextTooLong,
    'duplicateSku' => c.cmpCsvDuplicate,
    _ => code,
  };

  String _fileError(CsvError e) => switch (e.code) {
    'tooLarge' => c.cmpCsvTooLarge,
    'tooManyRows' => c.cmpCsvTooManyRows(CsvLimits.rows),
    'quote' => c.cmpCsvQuote(e.line ?? 0),
    'noName' => c.cmpCsvNoName,
    'columns' => c.cmpCsvColumns,
    _ => c.cmpCsvEmpty,
  };

  Future<void> paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      text.text = data!.text!;
      check();
    }
  }

  void check() {
    final campaign = widget.session.campaign;
    setState(() {
      error = null;
      result = null;
      try {
        result = readProductCsv(
          text.text,
          currency: campaign.brief.currency,
          existingSkus: {
            for (final p in campaign.products)
              if (p.sku.isNotEmpty) p.sku,
          },
          newId: newProductId,
        );
      } on CsvError catch (e) {
        error = _fileError(e);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    final campaign = widget.session.campaign;
    final valid = r?.valid ?? const <CampaignProduct>[];
    final existing =
        r?.rows.where((x) => x.existing && x.errors.isEmpty).length ?? 0;
    final incoming = [
      for (final row in r?.rows ?? const <CsvRow>[])
        if (row.errors.isEmpty && (replaceExisting || !row.existing))
          row.product!,
    ];
    final newCount =
        r?.rows.where((x) => x.errors.isEmpty && !x.existing).length ?? 0;
    final room = CampaignLimits.products - campaign.products.length;
    final fits = newCount <= room;
    return Scaffold(
      appBar: AppBar(title: Text(c.cmpImportCsv)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(LumoraSpacing.md),
            children: [
              Text(c.cmpCsvIntro(csvColumns.join(', '))),
              const SizedBox(height: LumoraSpacing.sm),
              Wrap(
                spacing: LumoraSpacing.xs,
                runSpacing: LumoraSpacing.xs,
                children: [
                  LumoraButton(
                    label: c.cmpPasteCsv,
                    icon: Icons.content_paste,
                    onPressed: paste,
                  ),
                  LumoraButton(
                    label: c.cmpCopyExample,
                    icon: Icons.copy_outlined,
                    outlined: true,
                    onPressed: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: campaignCsvExample),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(c.cmpExampleCopied)),
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: LumoraSpacing.sm),
              TextField(
                controller: text,
                minLines: 4,
                maxLines: 10,
                decoration: InputDecoration(
                  labelText: c.cmpCsvTextLabel,
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => check(),
              ),
              const SizedBox(height: LumoraSpacing.xs),
              Text(
                c.cmpCsvSafety,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (error != null) ...[
                const SizedBox(height: LumoraSpacing.sm),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (r != null) ...[
                const SizedBox(height: LumoraSpacing.md),
                Text(
                  c.cmpCsvSummary(valid.length, r.invalid),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (r.ignoredColumns.isNotEmpty)
                  Text(c.cmpCsvIgnored(r.ignoredColumns.join(', '))),
                if (existing > 0)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: replaceExisting,
                    onChanged: (v) => setState(() => replaceExisting = v),
                    title: Text(c.cmpCsvUpdateExisting(existing)),
                    subtitle: Text(c.cmpCsvUpdateNote),
                  ),
                if (!fits) Text(c.cmpCatalogFull(CampaignLimits.products)),
                for (final row in r.rows.take(200))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      row.errors.isNotEmpty
                          ? Icons.error_outline
                          : row.existing
                          ? Icons.sync
                          : Icons.check_circle_outline,
                      color: row.errors.isNotEmpty
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                    title: Text(
                      row.product?.name ?? c.cmpCsvRow(row.line),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      row.errors.isEmpty
                          ? (row.existing
                                ? c.cmpCsvExisting(row.line)
                                : c.cmpCsvRow(row.line))
                          : '${c.cmpCsvRow(row.line)}: ${row.errors.map(_code).join(', ')}',
                    ),
                  ),
                const SizedBox(height: LumoraSpacing.md),
                LumoraButton(
                  label: c.cmpCsvAdd(incoming.length),
                  onPressed: incoming.isEmpty || !fits
                      ? null
                      : () => Navigator.pop(context, incoming),
                ),
                const SizedBox(height: LumoraSpacing.xs),
                Text(
                  c.cmpCsvPhotosLater,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
