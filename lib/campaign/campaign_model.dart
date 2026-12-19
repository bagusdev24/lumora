/// Campaign Studio domain: a brief, a product catalog, a brand snapshot and
/// the planned outputs, persisted as campaign schema 1.
///
/// Images are never stored here: products and the brand name files in the
/// campaign's own asset folder. Generated designs are ordinary Social
/// projects that the items point to.
library;

import 'dart:ui' show Size;

import 'package:intl/intl.dart';

import '../design/design_asset.dart' show isAssetRef;
import '../design/design_document.dart';
import '../projects/project_model.dart' show isProjectId;
import '../text_cleaning.dart';

const campaignSchemaVersion = 1;

/// Catalog and planning limits. Generation runs one design at a time; the
/// totals bound disk use and the time a person waits.
abstract final class CampaignLimits {
  static const products = 200;
  static const packs = 12;
  static const formats = 8;

  /// Outputs kept per campaign.
  static const items = 240;

  /// A plan above this many new designs asks for confirmation first.
  static const confirmAbove = 24;

  /// Extra images per product besides the main one.
  static const extraImages = 4;
}

class CampaignTooNew implements Exception {
  const CampaignTooNew();
}

enum CampaignObjective {
  launch,
  flashSale,
  seasonal,
  newArrival,
  awareness,
  catalog,
  service,
  event,
}

enum CampaignCurrency {
  idr('IDR', 'Rp', 0),
  usd('USD', r'$', 2),
  sgd('SGD', r'S$', 2),
  myr('MYR', 'RM', 2),
  eur('EUR', '€', 2);

  const CampaignCurrency(this.code, this.symbol, this.decimals);
  final String code, symbol;

  /// Digits after the decimal point; amounts are stored in minor units.
  final int decimals;

  String format(int minor, String language) {
    final unit = decimals == 0 ? 1 : (decimals == 2 ? 100 : 1000);
    return NumberFormat.currency(
      locale: language == 'id' ? 'id' : 'en',
      symbol: symbol,
      decimalDigits: decimals,
    ).format(minor / unit);
  }
}

/// Largest amount in minor units (a trillion rupiah).
const maxPrice = 1000000000000;

String _clean(
  String value,
  int max, {
  bool lines = false,
  bool required = false,
}) {
  final out = (lines ? stripUnsafeText(value) : stripUnsafeCharacters(value))
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();
  if (out.length > max || (required && out.isEmpty)) {
    throw const FormatException('Invalid campaign text');
  }
  return out;
}

T _named<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw const FormatException('Unknown campaign value');
}

Map<String, Object?> _map(Object? json) {
  if (json is Map<String, Object?>) return json;
  if (json is Map) return json.cast<String, Object?>();
  throw const FormatException('Invalid campaign data');
}

T? _opt<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is T) return value as T;
  throw const FormatException('Invalid campaign value');
}

String _str(Map<String, Object?> json, String key) =>
    _opt<String>(json, key) ?? '';

List<Object?> _list(Map<String, Object?> json, String key) =>
    _opt<List>(json, key)?.cast<Object?>() ?? const [];

String _date(DateTime d) => d.toUtc().toIso8601String().substring(0, 10);

DateTime? _readDate(String? value) {
  if (value == null) return null;
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid campaign date');
  }
  return DateTime.parse('${value}T00:00:00Z');
}

DateTime _readTime(Object? value) {
  final t = value is String ? DateTime.tryParse(value) : null;
  if (t == null) throw const FormatException('Invalid campaign time');
  return t.toUtc();
}

void _price(int? value) {
  if (value != null && (value < 0 || value > maxPrice)) {
    throw const FormatException('Invalid price');
  }
}

class CampaignBrief {
  CampaignBrief({
    required String name,
    this.objective = CampaignObjective.launch,
    String description = '',
    this.currency = CampaignCurrency.idr,
    String cta = '',
    String contact = '',
    String business = '',
    String terms = '',
    String promo = '',
    DateTime? start,
    DateTime? end,
  }) : name = _clean(name, 80, required: true),
       description = _clean(description, 300, lines: true),
       cta = _clean(cta, 40),
       contact = _clean(contact, 80),
       business = _clean(business, 60),
       terms = _clean(terms, 200, lines: true),
       promo = _clean(promo, 60),
       start = start == null
           ? null
           : DateTime.utc(start.year, start.month, start.day),
       end = end == null ? null : DateTime.utc(end.year, end.month, end.day) {
    if (this.start != null &&
        this.end != null &&
        this.end!.isBefore(this.start!)) {
      throw const FormatException('Campaign ends before it starts');
    }
  }

  final String name, description, cta, contact, business, terms;

  /// Custom promotional text, shown as written.
  final String promo;
  final CampaignObjective objective;
  final CampaignCurrency currency;
  final DateTime? start, end;

  CampaignBrief copyWith({String? name}) => CampaignBrief(
    name: name ?? this.name,
    objective: objective,
    description: description,
    currency: currency,
    cta: cta,
    contact: contact,
    business: business,
    terms: terms,
    promo: promo,
    start: start,
    end: end,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'objective': objective.name,
    'currency': currency.name,
    if (description.isNotEmpty) 'description': description,
    if (cta.isNotEmpty) 'cta': cta,
    if (contact.isNotEmpty) 'contact': contact,
    if (business.isNotEmpty) 'business': business,
    if (terms.isNotEmpty) 'terms': terms,
    if (promo.isNotEmpty) 'promo': promo,
    if (start != null) 'start': _date(start!),
    if (end != null) 'end': _date(end!),
  };

  factory CampaignBrief.fromJson(Object? data) {
    final json = _map(data);
    return CampaignBrief(
      name: _str(json, 'name'),
      objective: _named(CampaignObjective.values, json['objective']),
      currency: _named(CampaignCurrency.values, json['currency']),
      description: _str(json, 'description'),
      cta: _str(json, 'cta'),
      contact: _str(json, 'contact'),
      business: _str(json, 'business'),
      terms: _str(json, 'terms'),
      promo: _str(json, 'promo'),
      start: _readDate(_opt(json, 'start')),
      end: _readDate(_opt(json, 'end')),
    );
  }
}

class CampaignProduct {
  CampaignProduct({
    required this.id,
    required String name,
    String sku = '',
    String category = '',
    String description = '',
    this.price,
    this.salePrice,
    this.image,
    List<String> extraImages = const [],
    String availability = '',
    String promo = '',
    String cta = '',
  }) : name = _clean(name, 80, required: true),
       cta = _clean(cta, 40),
       sku = _clean(sku, 40),
       category = _clean(category, 40),
       description = _clean(description, 300, lines: true),
       availability = _clean(availability, 30),
       promo = _clean(promo, 60),
       extraImages = List.unmodifiable(extraImages) {
    _price(price);
    _price(salePrice);
    if (!isProjectId(id) ||
        (price != null && salePrice != null && salePrice! > price!) ||
        (image != null && !isAssetRef(image!)) ||
        extraImages.length > CampaignLimits.extraImages ||
        !extraImages.every(isAssetRef)) {
      throw const FormatException('Invalid product');
    }
  }

  final String id, name, sku, category, description, availability, promo;

  /// Overrides the brief's call to action for this product.
  final String cta;

  /// Minor units of the campaign currency.
  final int? price, salePrice;

  /// Asset files in the campaign folder.
  final String? image;
  final List<String> extraImages;

  /// Whole percent off, rounded down so a claim is never larger than the
  /// prices support. Null without a real reduction of at least 1%.
  int? get discountPercent {
    final p = price, s = salePrice;
    if (p == null || s == null || p <= 0 || s >= p) return null;
    final percent = (p - s) * 100 ~/ p;
    return percent >= 1 ? percent : null;
  }

  Iterable<String> get images => [?image, ...extraImages];

  CampaignProduct copyWith({
    String? id,
    String? name,
    String? sku,
    String? category,
    String? description,
    Object? price = _keep,
    Object? salePrice = _keep,
    Object? image = _keep,
    List<String>? extraImages,
    String? availability,
    String? promo,
    String? cta,
  }) => CampaignProduct(
    id: id ?? this.id,
    name: name ?? this.name,
    sku: sku ?? this.sku,
    category: category ?? this.category,
    description: description ?? this.description,
    price: identical(price, _keep) ? this.price : price as int?,
    salePrice: identical(salePrice, _keep) ? this.salePrice : salePrice as int?,
    image: identical(image, _keep) ? this.image : image as String?,
    extraImages: extraImages ?? this.extraImages,
    availability: availability ?? this.availability,
    promo: promo ?? this.promo,
    cta: cta ?? this.cta,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (sku.isNotEmpty) 'sku': sku,
    if (category.isNotEmpty) 'category': category,
    if (description.isNotEmpty) 'description': description,
    'price': ?price,
    'salePrice': ?salePrice,
    'image': ?image,
    if (extraImages.isNotEmpty) 'extraImages': extraImages,
    if (availability.isNotEmpty) 'availability': availability,
    if (promo.isNotEmpty) 'promo': promo,
    if (cta.isNotEmpty) 'cta': cta,
  };

  factory CampaignProduct.fromJson(Object? data) {
    final json = _map(data);
    final extra = _list(json, 'extraImages');
    if (!extra.every((e) => e is String)) {
      throw const FormatException('Invalid product images');
    }
    return CampaignProduct(
      id: _str(json, 'id'),
      name: _str(json, 'name'),
      sku: _str(json, 'sku'),
      category: _str(json, 'category'),
      description: _str(json, 'description'),
      price: _opt<int>(json, 'price'),
      salePrice: _opt<int>(json, 'salePrice'),
      image: _opt<String>(json, 'image'),
      extraImages: extra.cast<String>(),
      availability: _str(json, 'availability'),
      promo: _str(json, 'promo'),
      cta: _str(json, 'cta'),
    );
  }
}

const _keep = Object();

/// The brand as it was when chosen. Editing or deleting the Brand Kit later
/// leaves the campaign unchanged. The logo is a file in the campaign folder.
class BrandSnapshot {
  BrandSnapshot({
    required String name,
    required List<int> palette,
    Map<DesignRole, int> roles = const {},
    this.bold = true,
    this.logo,
  }) : name = _clean(name, 60, required: true),
       palette = List.unmodifiable(palette),
       roles = Map.unmodifiable(roles) {
    if (palette.length < 2 ||
        palette.length > 8 ||
        !palette.every(validColor) ||
        !roles.values.every(validColor) ||
        roles.containsKey(DesignRole.custom) ||
        (logo != null && !isAssetRef(logo!))) {
      throw const FormatException('Invalid brand snapshot');
    }
  }

  final String name;
  final List<int> palette;
  final Map<DesignRole, int> roles;
  final bool bold;
  final String? logo;

  Map<String, Object?> toJson() => {
    'name': name,
    'palette': palette,
    if (roles.isNotEmpty)
      'roles': {for (final e in roles.entries) e.key.name: e.value},
    'bold': bold,
    'logo': ?logo,
  };

  factory BrandSnapshot.fromJson(Object? data) {
    final json = _map(data);
    final palette = _list(json, 'palette');
    final roles = _map(json['roles'] ?? const <String, Object?>{});
    if (!palette.every((c) => c is int) ||
        !roles.values.every((c) => c is int)) {
      throw const FormatException('Invalid brand snapshot');
    }
    return BrandSnapshot(
      name: _str(json, 'name'),
      palette: palette.cast<int>(),
      roles: {
        for (final e in roles.entries)
          _named(DesignRole.values, e.key): e.value! as int,
      },
      bold: _opt<bool>(json, 'bold') ?? true,
      logo: _opt<String>(json, 'logo'),
    );
  }
}

/// An output size: a Social format or a custom canvas.
class CampaignFormat {
  const CampaignFormat(this.format) : width = null, height = null;

  CampaignFormat.custom(int this.width, int this.height)
    : format = DesignFormat.custom {
    if (!DesignDocument.validCanvas(width!, height!)) {
      throw const FormatException('Invalid output size');
    }
  }

  final DesignFormat format;
  final int? width, height;

  Size get size => format == DesignFormat.custom
      ? Size(width!.toDouble(), height!.toDouble())
      : format.size;

  /// Stable name used in item ids and export folders.
  String get key =>
      format == DesignFormat.custom ? 'custom-${width}x$height' : format.name;

  static CampaignFormat parse(Object? value) {
    if (value is! String) throw const FormatException('Invalid output');
    final custom = RegExp(r'^custom-(\d{3,4})x(\d{3,4})$').firstMatch(value);
    if (custom != null) {
      return CampaignFormat.custom(
        int.parse(custom[1]!),
        int.parse(custom[2]!),
      );
    }
    final format = _named(DesignFormat.values, value);
    if (format == DesignFormat.custom) {
      throw const FormatException('Invalid output');
    }
    return CampaignFormat(format);
  }

  @override
  bool operator ==(Object other) => other is CampaignFormat && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

enum ItemState { queued, running, done, failed, skipped }

enum JobState { idle, running, paused, completed, cancelled, interrupted }

final _packPattern = RegExp(r'^[a-z0-9-]{1,40}$');

/// One output: a product in one pack layout at one size.
class CampaignItem {
  CampaignItem({
    required this.product,
    required this.pack,
    required this.format,
    this.state = ItemState.queued,
    this.project,
    this.fingerprint,
    this.error,
    this.overflow = false,
  }) {
    if (!isProjectId(product) ||
        !_packPattern.hasMatch(pack) ||
        (project != null && !isProjectId(project!)) ||
        (fingerprint != null &&
            !RegExp(r'^[0-9a-f]{16}$').hasMatch(fingerprint!)) ||
        (error != null && !RegExp(r'^[a-zA-Z]{1,40}$').hasMatch(error!))) {
      throw const FormatException('Invalid campaign item');
    }
  }

  factory CampaignItem.plan(
    String product,
    String pack,
    CampaignFormat format,
  ) => CampaignItem(product: product, pack: pack, format: format);

  final String product, pack;
  final CampaignFormat format;
  final ItemState state;

  /// The Social project, reserved before generation starts so a retry after
  /// an interruption finds published work instead of creating a copy.
  final String? project;

  /// Of the page as generated; a different page in the project means edited.
  final String? fingerprint;

  /// Stable failure code for the last attempt.
  final String? error;

  /// True when text was reduced to fit or may still not fit.
  final bool overflow;

  String get id => '$product.$pack.${format.key}';

  CampaignItem copyWith({
    ItemState? state,
    Object? project = _keep,
    Object? fingerprint = _keep,
    Object? error = _keep,
    bool? overflow,
  }) => CampaignItem(
    product: product,
    pack: pack,
    format: format,
    state: state ?? this.state,
    project: identical(project, _keep) ? this.project : project as String?,
    fingerprint: identical(fingerprint, _keep)
        ? this.fingerprint
        : fingerprint as String?,
    error: identical(error, _keep) ? this.error : error as String?,
    overflow: overflow ?? this.overflow,
  );

  Map<String, Object?> toJson() => {
    'product': product,
    'pack': pack,
    'format': format.key,
    'state': state.name,
    'project': ?project,
    'fingerprint': ?fingerprint,
    'error': ?error,
    if (overflow) 'overflow': true,
  };

  factory CampaignItem.fromJson(Object? data) {
    final json = _map(data);
    return CampaignItem(
      product: _str(json, 'product'),
      pack: _str(json, 'pack'),
      format: CampaignFormat.parse(json['format']),
      state: _named(ItemState.values, json['state']),
      project: _opt<String>(json, 'project'),
      fingerprint: _opt<String>(json, 'fingerprint'),
      error: _opt<String>(json, 'error'),
      overflow: _opt<bool>(json, 'overflow') ?? false,
    );
  }
}

class CampaignExportRecord {
  CampaignExportRecord({
    required this.at,
    required this.format,
    required this.saved,
    required this.failed,
    required this.bytes,
    this.archive = false,
  }) {
    if (saved < 0 ||
        failed < 0 ||
        bytes < 0 ||
        !RegExp(r'^(png|jpeg)$').hasMatch(format)) {
      throw const FormatException('Invalid export record');
    }
  }

  final DateTime at;
  final String format;
  final int saved, failed, bytes;
  final bool archive;

  Map<String, Object?> toJson() => {
    'at': at.toUtc().toIso8601String(),
    'format': format,
    'saved': saved,
    'failed': failed,
    'bytes': bytes,
    if (archive) 'archive': true,
  };

  factory CampaignExportRecord.fromJson(Object? data) {
    final json = _map(data);
    return CampaignExportRecord(
      at: _readTime(json['at']),
      format: _str(json, 'format'),
      saved: _opt<int>(json, 'saved') ?? -1,
      failed: _opt<int>(json, 'failed') ?? -1,
      bytes: _opt<int>(json, 'bytes') ?? -1,
      archive: _opt<bool>(json, 'archive') ?? false,
    );
  }
}

class Campaign {
  Campaign({
    required this.id,
    required this.brief,
    required this.createdAt,
    required this.updatedAt,
    List<CampaignProduct> products = const [],
    this.brand,
    List<String> packs = const [],
    List<CampaignFormat> formats = const [],
    List<CampaignItem> items = const [],
    this.job = JobState.idle,
    List<CampaignExportRecord> exports = const [],
  }) : products = List.unmodifiable(products),
       packs = List.unmodifiable(packs),
       formats = List.unmodifiable(formats),
       items = List.unmodifiable(items),
       exports = List.unmodifiable(
         exports.length > 50 ? exports.sublist(exports.length - 50) : exports,
       ) {
    final productIds = {for (final p in products) p.id};
    final itemIds = {for (final i in items) i.id};
    if (!isProjectId(id) ||
        products.length > CampaignLimits.products ||
        productIds.length != products.length ||
        packs.length > CampaignLimits.packs ||
        packs.toSet().length != packs.length ||
        !packs.every(_packPattern.hasMatch) ||
        formats.length > CampaignLimits.formats ||
        formats.toSet().length != formats.length ||
        items.length > CampaignLimits.items ||
        itemIds.length != items.length ||
        !items.every((i) => productIds.contains(i.product))) {
      throw const FormatException('Invalid campaign');
    }
  }

  final String id;
  final CampaignBrief brief;
  final DateTime createdAt, updatedAt;
  final List<CampaignProduct> products;
  final BrandSnapshot? brand;
  final List<String> packs;
  final List<CampaignFormat> formats;
  final List<CampaignItem> items;
  final JobState job;
  final List<CampaignExportRecord> exports;

  String get name => brief.name;

  CampaignProduct? product(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  int count(ItemState state) => items.where((i) => i.state == state).length;

  /// Every asset file the campaign names.
  Set<String> get assetRefs => {
    for (final p in products) ...p.images,
    ?brand?.logo,
  };

  Campaign copyWith({
    CampaignBrief? brief,
    DateTime? updatedAt,
    List<CampaignProduct>? products,
    Object? brand = _keep,
    List<String>? packs,
    List<CampaignFormat>? formats,
    List<CampaignItem>? items,
    JobState? job,
    List<CampaignExportRecord>? exports,
  }) => Campaign(
    id: id,
    brief: brief ?? this.brief,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    products: products ?? this.products,
    brand: identical(brand, _keep) ? this.brand : brand as BrandSnapshot?,
    packs: packs ?? this.packs,
    formats: formats ?? this.formats,
    items: items ?? this.items,
    job: job ?? this.job,
    exports: exports ?? this.exports,
  );

  /// State after the app stopped: work that was running did not finish. The
  /// item goes back to the queue with its reserved project, and the job waits
  /// for the person instead of resuming on its own.
  Campaign reconciled() {
    final running =
        job == JobState.running ||
        items.any((i) => i.state == ItemState.running);
    if (!running) return this;
    return copyWith(
      job: JobState.interrupted,
      items: [
        for (final i in items)
          i.state == ItemState.running
              ? i.copyWith(state: ItemState.queued)
              : i,
      ],
    );
  }

  Map<String, Object?> toJson() => {
    'version': campaignSchemaVersion,
    'id': id,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'brief': brief.toJson(),
    'products': [for (final p in products) p.toJson()],
    if (brand != null) 'brand': brand!.toJson(),
    'packs': packs,
    'formats': [for (final f in formats) f.key],
    'items': [for (final i in items) i.toJson()],
    'job': job.name,
    'exports': [for (final e in exports) e.toJson()],
  };

  factory Campaign.fromJson(Object? data) {
    final json = _map(data);
    final version = json['version'];
    if (version is! int || version < 1) {
      throw const FormatException('Invalid campaign version');
    }
    if (version > campaignSchemaVersion) throw const CampaignTooNew();
    final packs = _list(json, 'packs');
    if (!packs.every((p) => p is String)) {
      throw const FormatException('Invalid packs');
    }
    return Campaign(
      id: _str(json, 'id'),
      createdAt: _readTime(json['createdAt']),
      updatedAt: _readTime(json['updatedAt']),
      brief: CampaignBrief.fromJson(json['brief']),
      products: [
        for (final p in _list(json, 'products')) CampaignProduct.fromJson(p),
      ],
      brand: json['brand'] == null
          ? null
          : BrandSnapshot.fromJson(json['brand']),
      packs: packs.cast<String>(),
      formats: [
        for (final f in _list(json, 'formats')) CampaignFormat.parse(f),
      ],
      items: [for (final i in _list(json, 'items')) CampaignItem.fromJson(i)],
      job: _named(JobState.values, json['job']),
      exports: [
        for (final e in _list(json, 'exports'))
          CampaignExportRecord.fromJson(e),
      ],
    );
  }
}
