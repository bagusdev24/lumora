/// Deterministic data binding: a pack, a size, a product, the brief and the
/// brand snapshot make exactly one page. Values are plain text placed into
/// named slots; there are no expressions to evaluate.
library;

import 'dart:convert';

import '../design/brand_kit.dart';
import '../design/design_document.dart';
import '../design/design_renderer.dart';
import 'campaign_model.dart';
import 'campaign_packs.dart';

class CampaignMissing implements Exception {
  const CampaignMissing(this.fields);
  final Set<CampaignField> fields;
  @override
  String toString() => 'CampaignMissing($fields)';
}

class CampaignRender {
  const CampaignRender(this.page, {required this.overflow});
  final DesignDocument page;

  /// Text that still does not fit its box at the smallest allowed size.
  final bool overflow;

  String get fingerprint => designFingerprint(page);
}

/// 64-bit FNV-1a of the page JSON, as 16 hex digits.
String designFingerprint(DesignDocument page) {
  var hash = 0xcbf29ce484222325;
  for (final byte in utf8.encode(jsonEncode(page.toJson()))) {
    hash ^= byte;
    hash *= 0x100000001b3; // Wraps at 64 bits.
  }
  String half(int v) => v.toRadixString(16).padLeft(8, '0');
  return half(hash >>> 32) + half(hash & 0xffffffff);
}

const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsId = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// "20–31 Des 2026", "28 Nov – 3 Des 2026", or a single date.
String? campaignPeriod(DateTime? start, DateTime? end, String language) {
  final months = language == 'id' ? _monthsId : _monthsEn;
  String day(DateTime d, {bool month = true, bool year = true}) => [
    '${d.day}',
    if (month) months[d.month - 1],
    if (year) '${d.year}',
  ].join(' ');
  if (start == null && end == null) return null;
  if (start == null || end == null || start == end) {
    final only = start ?? end!;
    final prefix = start == null
        ? (language == 'id' ? 'Sampai ' : 'Until ')
        : end == null
        ? (language == 'id' ? 'Mulai ' : 'From ')
        : '';
    return '$prefix${day(only)}';
  }
  if (start.year == end.year && start.month == end.month) {
    return '${start.day}–${day(end)}';
  }
  if (start.year == end.year) {
    return '${day(start, year: false)} – ${day(end)}';
  }
  return '${day(start)} – ${day(end)}';
}

/// Text for every slot the data supports. Missing optional values are null.
Map<CampaignSlot, String> campaignTexts(
  CampaignPack pack,
  CampaignProduct product,
  CampaignBrief brief, {
  BrandSnapshot? brand,
  required String language,
}) {
  final id = language == 'id';
  final currency = brief.currency;
  final discount = product.discountPercent;
  final sale = product.salePrice, regular = product.price;
  final reduced = sale != null && regular != null && sale < regular;
  String? price;
  if (pack.showPrice) {
    final shown = sale ?? regular;
    if (shown != null) price = currency.format(shown, language);
  }
  final promo = product.promo.isNotEmpty ? product.promo : brief.promo;
  final badge = promo.isNotEmpty
      ? promo
      : pack.showPrice && discount != null
      ? (id ? 'Hemat $discount%' : 'Save $discount%')
      : pack.badge == null
      ? null
      : (id ? pack.badge!.$2 : pack.badge!.$1);
  final brandName =
      brand?.name ?? (brief.business.isEmpty ? null : brief.business);
  return {
    CampaignSlot.name: product.name,
    if (product.description.isNotEmpty)
      CampaignSlot.description: product.description,
    CampaignSlot.price: ?price,
    if (price != null && reduced)
      CampaignSlot.was:
          '${id ? 'Normal' : 'Was'} ${currency.format(regular, language)}',
    CampaignSlot.badge: ?badge,
    CampaignSlot.cta: product.cta.isNotEmpty
        ? product.cta
        : brief.cta.isNotEmpty
        ? brief.cta
        : (id ? 'Pesan sekarang' : 'Order now'),
    if (brief.contact.isNotEmpty) CampaignSlot.contact: brief.contact,
    if (brief.terms.isNotEmpty) CampaignSlot.terms: brief.terms,
    CampaignSlot.period: ?campaignPeriod(brief.start, brief.end, language),
    if (brand?.logo == null && brandName != null) CampaignSlot.brand: brandName,
    if (pack.id == 'catalog' && product.sku.isNotEmpty)
      CampaignSlot.sku: 'SKU ${product.sku}',
  };
}

/// Smallest share of the designed size text may shrink to.
const _minimumScale = .7;

/// The page for [product] in [pack] at [format]. Throws [CampaignMissing]
/// when required data is absent. Asset names refer to the campaign folder.
CampaignRender bindCampaignDesign(
  CampaignPack pack,
  CampaignFormat format,
  CampaignProduct product,
  CampaignBrief brief, {
  BrandSnapshot? brand,
  required String language,
}) {
  final missing = pack.missing(product);
  if (missing.isNotEmpty) throw CampaignMissing(missing);
  var page = pack.layout(
    format,
    CampaignCopy(
      campaignTexts(pack, product, brief, brand: brand, language: language),
      image: product.image!,
      logo: brand?.logo,
    ),
  );
  if (brand != null) {
    page = BrandKit(
      name: brand.name,
      palette: brand.palette,
      roles: brand.roles,
      bold: brand.bold,
    ).apply(page, logo: brand.logo);
  }
  var overflow = false;
  final size = page.size;
  final layers = [
    for (final l in page.layers)
      if (l.kind != LayerKind.text || l.style == null)
        l
      else
        () {
          var fitted = l;
          final box = size.height * l.height;
          final floor = l.style!.size * _minimumScale;
          while ((DesignRenderer.textHeight(fitted, size) ?? 0) > box) {
            final next = fitted.style!.size * .94;
            if (next < floor) {
              overflow = true;
              break;
            }
            fitted = fitted.copyWith(style: fitted.style!.copyWith(size: next));
          }
          return fitted;
        }(),
  ];
  return CampaignRender(page.copyWith(layers: layers), overflow: overflow);
}
