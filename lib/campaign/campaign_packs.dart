/// Original campaign packs: a style (palette, motif, typography) applied to
/// four layout families chosen by aspect ratio, so a story is composed for a
/// tall canvas instead of stretching a square one.
///
/// Every layer is an ordinary design layer built with [TemplatePage]. Data
/// slots are named layers; nothing here is executed from data.
library;

import 'dart:math' as math;
import 'dart:ui' show Size;

import '../design/design_document.dart';
import '../design/design_templates.dart' show TemplatePage, logoSlot;
import 'campaign_model.dart';

/// Named layers that carry campaign data.
enum CampaignSlot {
  brand,
  logo,
  period,
  image,
  badge,
  name,
  description,
  price,
  was,
  cta,
  contact,
  terms,
  sku;

  static CampaignSlot? of(String name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

/// Data a pack cannot do without.
enum CampaignField { image, price, discount }

enum CampaignMotif { circle, band, frame, split, diagonal, minimal }

enum LayoutFamily {
  square,
  portrait,
  story,
  wide;

  static LayoutFamily of(Size size) {
    final r = size.width / size.height;
    if (r >= 1.3) return wide;
    if (r >= .9) return square;
    if (r >= .62) return portrait;
    return story;
  }
}

/// Text and images resolved for one design; null slots are left out.
class CampaignCopy {
  const CampaignCopy(this.texts, {required this.image, this.logo});
  final Map<CampaignSlot, String> texts;
  final String image;
  final String? logo;
}

class PackStyle {
  const PackStyle({
    required this.background,
    required this.surface,
    required this.ink,
    required this.primary,
    required this.accent,
    required this.onAccent,
    this.uppercaseName = false,
    this.italicName = false,
  });
  final int background, surface, ink, primary, accent, onAccent;
  final bool uppercaseName, italicName;
}

class CampaignPack {
  const CampaignPack({
    required this.id,
    required this.en,
    required this.idName,
    required this.style,
    required this.motif,
    this.badge,
    this.required = const {CampaignField.image},
    this.showPrice = true,
    this.fit = LayerFit.contain,
  });

  static const version = 1;

  final String id, en, idName;
  final PackStyle style;
  final CampaignMotif motif;

  /// Default badge (English, Indonesian). Never a price claim.
  final (String, String)? badge;
  final Set<CampaignField> required;
  final bool showPrice;

  /// Contain keeps product cutouts whole; cover suits photo-led packs.
  final LayerFit fit;

  String name(String language) => language == 'id' ? idName : en;

  /// Required data [product] lacks for this pack.
  Set<CampaignField> missing(CampaignProduct product) => {
    if (product.image == null) CampaignField.image,
    if (required.contains(CampaignField.price) &&
        product.price == null &&
        product.salePrice == null)
      CampaignField.price,
    if (required.contains(CampaignField.discount) &&
        product.discountPercent == null &&
        product.promo.isEmpty)
      CampaignField.discount,
  };

  /// The page for [copy] at [size], before brand colors are applied.
  DesignDocument layout(CampaignFormat format, CampaignCopy copy) {
    final size = format.size;
    final family = LayoutFamily.of(size);
    final p = TemplatePage(format.format, false)..back(style.background);
    final u = size.shortestSide / 1080;
    final rects = _rects[family]!;
    final image = rects[CampaignSlot.image]!;
    _decorate(p, family, image, size);
    p.photo(
      image.$1,
      image.$2,
      image.$3,
      image.$4,
      name: CampaignSlot.image.name,
      fit: fit,
      shape: fit == LayerFit.cover ? ShapeKind.rounded : ShapeKind.rectangle,
      corner: fit == LayerFit.cover ? .04 : 0,
    );
    final layers = p.layers;
    final photo = layers.removeLast();
    layers.add(photo.copyWith(kind: LayerKind.asset, asset: copy.image));
    for (final MapEntry(key: slot, value: r) in rects.entries) {
      if (slot == CampaignSlot.image) continue;
      if (slot == CampaignSlot.logo) {
        if (copy.logo == null) continue;
        p.logo(r.$1, r.$2, r.$3, r.$4, style.accent);
        continue;
      }
      final text = copy.texts[slot];
      if (text == null || text.isEmpty) continue;
      final size =
          (_sizes[slot]! * u * (family == LayoutFamily.story ? 1.1 : 1)).clamp(
            8.0,
            600.0,
          );
      switch (slot) {
        case CampaignSlot.badge:
          p.box(
            r.$1,
            r.$2,
            r.$3,
            r.$4,
            style.primary,
            role: DesignRole.primary,
            shape: ShapeKind.rounded,
            corner: .5,
          );
          p.text(
            text,
            text,
            r.$1,
            r.$2,
            r.$3,
            r.$4,
            size,
            style.background,
            role: DesignRole.background,
            align: TextAlignment.center,
            name: slot.name,
          );
        case CampaignSlot.cta:
          p.box(
            r.$1,
            r.$2,
            r.$3,
            r.$4,
            style.accent,
            role: DesignRole.accent,
            shape: ShapeKind.rounded,
            corner: .5,
          );
          p.text(
            text,
            text,
            r.$1,
            r.$2,
            r.$3,
            r.$4,
            size,
            style.onAccent,
            role: DesignRole.background,
            align: TextAlignment.center,
            name: slot.name,
          );
        default:
          final name = slot == CampaignSlot.name;
          p.text(
            name && style.uppercaseName ? text.toUpperCase() : text,
            text,
            r.$1,
            r.$2,
            r.$3,
            r.$4,
            size,
            slot == CampaignSlot.price ? style.primary : style.ink,
            role: slot == CampaignSlot.price
                ? DesignRole.primary
                : DesignRole.text,
            bold: const {
              CampaignSlot.name,
              CampaignSlot.price,
              CampaignSlot.brand,
            }.contains(slot),
            italic: name && style.italicName,
            spacing: name && style.uppercaseName ? 2 : 0,
            align: slot == CampaignSlot.period
                ? TextAlignment.right
                : family == LayoutFamily.story &&
                      slot != CampaignSlot.contact &&
                      slot != CampaignSlot.terms
                ? TextAlignment.center
                : TextAlignment.left,
            name: slot.name,
          );
          if (slot == CampaignSlot.was) {
            layers.add(layers.removeLast().copyWith(opacity: .72));
          }
      }
    }
    return DesignDocument(
      format: format.format,
      customSize: format.format == DesignFormat.custom ? size : null,
      background: p.bg,
      gradient: p.gradient,
      gradientAngle: p.gradientAngle,
      layers: layers,
      template: 'campaign/$id@$version',
    );
  }

  void _decorate(
    TemplatePage p,
    LayoutFamily family,
    (double, double, double, double) image,
    Size size,
  ) {
    final (l, t, w, h) = image;
    final s = style;
    switch (motif) {
      case CampaignMotif.circle:
        // A circle in page pixels: the shorter side of the photo area.
        final edge = math.min(w * size.width, h * size.height) * 1.04;
        final cw = edge / size.width, ch = edge / size.height;
        p.box(
          l + (w - cw) / 2,
          t + (h - ch) / 2,
          cw,
          ch,
          s.surface,
          role: DesignRole.secondary,
          shape: ShapeKind.ellipse,
        );
      case CampaignMotif.band:
        final top = family == LayoutFamily.wide ? 0.0 : t + h * .55;
        final left = family == LayoutFamily.wide ? l + w * .55 : 0.0;
        p.box(
          left,
          top,
          1 - left,
          1 - top,
          s.surface,
          role: DesignRole.secondary,
          opacity: .55,
        );
      case CampaignMotif.frame:
        p.box(
          .025,
          .025 * size.width / size.height,
          .95,
          1 - .05 * size.width / size.height,
          s.primary,
          role: DesignRole.primary,
          stroke: 4 * size.shortestSide / 1080,
        );
      case CampaignMotif.split:
        if (family == LayoutFamily.wide) {
          p.box(0, 0, l + w + .02, 1, s.surface, role: DesignRole.secondary);
        } else {
          p.box(0, 0, 1, t + h * .7, s.surface, role: DesignRole.secondary);
        }
      case CampaignMotif.diagonal:
        p.box(
          .52,
          -.06,
          .8,
          .22,
          s.surface,
          role: DesignRole.secondary,
          angle: .38,
          opacity: .9,
        );
        p.box(
          -.3,
          .9,
          .8,
          .16,
          s.surface,
          role: DesignRole.secondary,
          angle: .38,
          opacity: .5,
        );
      case CampaignMotif.minimal:
        if (family == LayoutFamily.wide) {
          p.box(
            l + w + .025,
            t,
            .004,
            h,
            s.ink,
            role: DesignRole.text,
            opacity: .25,
          );
        } else {
          p.box(
            l,
            t + h + .01,
            w,
            .003,
            s.ink,
            role: DesignRole.text,
            opacity: .25,
          );
        }
    }
  }
}

typedef _Rect = (double, double, double, double);

/// Left, top, width, height as fractions of the page, per family. Story keeps
/// text away from the top and bottom, where apps place their own controls.
const _rects = <LayoutFamily, Map<CampaignSlot, _Rect>>{
  LayoutFamily.square: {
    CampaignSlot.image: (.06, .085, .88, .47),
    CampaignSlot.brand: (.06, .022, .5, .05),
    CampaignSlot.logo: (.06, .015, .16, .062),
    CampaignSlot.period: (.44, .022, .5, .05),
    CampaignSlot.badge: (.09, .11, .32, .065),
    CampaignSlot.name: (.06, .57, .88, .105),
    CampaignSlot.description: (.06, .675, .88, .08),
    CampaignSlot.sku: (.06, .755, .5, .03),
    CampaignSlot.price: (.06, .785, .5, .07),
    CampaignSlot.was: (.06, .855, .5, .04),
    CampaignSlot.cta: (.6, .79, .34, .075),
    CampaignSlot.contact: (.06, .91, .88, .04),
    CampaignSlot.terms: (.06, .952, .88, .032),
  },
  LayoutFamily.portrait: {
    CampaignSlot.image: (.06, .08, .88, .5),
    CampaignSlot.brand: (.06, .022, .5, .045),
    CampaignSlot.logo: (.06, .015, .16, .055),
    CampaignSlot.period: (.44, .022, .5, .045),
    CampaignSlot.badge: (.09, .1, .34, .055),
    CampaignSlot.name: (.06, .6, .88, .1),
    CampaignSlot.description: (.06, .7, .88, .075),
    CampaignSlot.sku: (.06, .775, .5, .025),
    CampaignSlot.price: (.06, .8, .5, .06),
    CampaignSlot.was: (.06, .86, .5, .035),
    CampaignSlot.cta: (.58, .8, .36, .06),
    CampaignSlot.contact: (.06, .912, .88, .035),
    CampaignSlot.terms: (.06, .952, .88, .03),
  },
  LayoutFamily.story: {
    CampaignSlot.brand: (.08, .08, .5, .035),
    CampaignSlot.logo: (.08, .075, .2, .045),
    CampaignSlot.period: (.42, .08, .5, .035),
    CampaignSlot.image: (.08, .13, .84, .42),
    CampaignSlot.badge: (.11, .15, .36, .045),
    CampaignSlot.name: (.08, .57, .84, .09),
    CampaignSlot.description: (.08, .66, .84, .06),
    CampaignSlot.sku: (.08, .72, .84, .02),
    CampaignSlot.price: (.08, .74, .84, .05),
    CampaignSlot.was: (.08, .79, .84, .03),
    CampaignSlot.cta: (.12, .83, .76, .05),
    CampaignSlot.contact: (.08, .886, .84, .028),
    CampaignSlot.terms: (.08, .914, .84, .024),
  },
  LayoutFamily.wide: {
    CampaignSlot.image: (.04, .08, .46, .84),
    CampaignSlot.badge: (.06, .11, .17, .085),
    CampaignSlot.brand: (.54, .07, .25, .07),
    CampaignSlot.logo: (.54, .06, .12, .1),
    CampaignSlot.period: (.74, .07, .22, .07),
    CampaignSlot.name: (.54, .17, .42, .19),
    CampaignSlot.description: (.54, .36, .42, .15),
    CampaignSlot.sku: (.54, .51, .42, .04),
    CampaignSlot.price: (.54, .55, .42, .1),
    CampaignSlot.was: (.54, .65, .42, .055),
    CampaignSlot.cta: (.54, .73, .27, .1),
    CampaignSlot.contact: (.54, .86, .42, .055),
    CampaignSlot.terms: (.54, .92, .42, .045),
  },
};

/// Font size per slot at a 1080 px short side.
const _sizes = <CampaignSlot, double>{
  CampaignSlot.brand: 28,
  CampaignSlot.period: 24,
  CampaignSlot.badge: 28,
  CampaignSlot.name: 60,
  CampaignSlot.description: 28,
  CampaignSlot.sku: 20,
  CampaignSlot.price: 52,
  CampaignSlot.was: 24,
  CampaignSlot.cta: 30,
  CampaignSlot.contact: 24,
  CampaignSlot.terms: 16,
};

const _navy = 0xff0a1f44,
    _ocean = 0xff0d3e7c,
    _glacier = 0xff1579e6,
    _sky = 0xff5baff9,
    _ice = 0xffb9deff,
    _frost = 0xffeaf6ff,
    _white = 0xffffffff,
    _ink = 0xff171a20,
    _cream = 0xfff6f1e7,
    _sand = 0xffe4d6bd,
    _forest = 0xff1f4d3a,
    _tomato = 0xffc23b22,
    _sun = 0xfff2b632,
    _plum = 0xff4a2045,
    _blush = 0xfff3d5d0,
    _coal = 0xff23262d;

const campaignPacks = <CampaignPack>[
  CampaignPack(
    id: 'launch',
    en: 'Product launch',
    idName: 'Peluncuran produk',
    style: PackStyle(
      background: _frost,
      surface: _ice,
      ink: _navy,
      primary: _glacier,
      accent: _navy,
      onAccent: _white,
    ),
    motif: CampaignMotif.circle,
    badge: ('Just launched', 'Baru diluncurkan'),
  ),
  CampaignPack(
    id: 'flash-sale',
    en: 'Flash sale',
    idName: 'Flash sale',
    style: PackStyle(
      background: 0xfffff4e0,
      surface: _sun,
      ink: 0xff2a1a12,
      primary: _tomato,
      accent: _tomato,
      onAccent: _white,
      uppercaseName: true,
    ),
    motif: CampaignMotif.diagonal,
    required: {CampaignField.image, CampaignField.discount},
  ),
  CampaignPack(
    id: 'beauty',
    en: 'Premium beauty',
    idName: 'Kecantikan premium',
    style: PackStyle(
      background: _blush,
      surface: 0xffe9b9b0,
      ink: _plum,
      primary: _plum,
      accent: _plum,
      onAccent: _blush,
      italicName: true,
    ),
    motif: CampaignMotif.circle,
  ),
  CampaignPack(
    id: 'food',
    en: 'Food and beverage',
    idName: 'Makanan dan minuman',
    style: PackStyle(
      background: _cream,
      surface: _sand,
      ink: 0xff2b1d14,
      primary: _tomato,
      accent: _forest,
      onAccent: _cream,
    ),
    motif: CampaignMotif.band,
    fit: LayerFit.cover,
  ),
  CampaignPack(
    id: 'fashion',
    en: 'Fashion collection',
    idName: 'Koleksi fesyen',
    style: PackStyle(
      background: 0xfff4f1ec,
      surface: _sand,
      ink: _ink,
      primary: _ink,
      accent: _ink,
      onAccent: _white,
      uppercaseName: true,
    ),
    motif: CampaignMotif.split,
    badge: ('New collection', 'Koleksi baru'),
  ),
  CampaignPack(
    id: 'electronics',
    en: 'Electronics',
    idName: 'Elektronik',
    style: PackStyle(
      background: _coal,
      surface: 0xff2f3a4a,
      ink: _white,
      primary: _sky,
      accent: _glacier,
      onAccent: _white,
    ),
    motif: CampaignMotif.frame,
  ),
  CampaignPack(
    id: 'local',
    en: 'Local business',
    idName: 'Usaha lokal',
    style: PackStyle(
      background: 0xfffaf6ee,
      surface: 0xffdce8df,
      ink: _forest,
      primary: _forest,
      accent: _forest,
      onAccent: _white,
    ),
    motif: CampaignMotif.band,
  ),
  CampaignPack(
    id: 'service',
    en: 'Service promotion',
    idName: 'Promosi layanan',
    style: PackStyle(
      background: _white,
      surface: _frost,
      ink: _navy,
      primary: _ocean,
      accent: _glacier,
      onAccent: _white,
    ),
    motif: CampaignMotif.minimal,
    fit: LayerFit.cover,
  ),
  CampaignPack(
    id: 'seasonal',
    en: 'Seasonal campaign',
    idName: 'Kampanye musiman',
    style: PackStyle(
      background: _forest,
      surface: 0xff2e6b52,
      ink: _white,
      primary: _sun,
      accent: _sun,
      onAccent: _forest,
    ),
    motif: CampaignMotif.diagonal,
    badge: ('Season special', 'Spesial musim ini'),
  ),
  CampaignPack(
    id: 'catalog',
    en: 'Minimal product catalog',
    idName: 'Katalog produk minimal',
    style: PackStyle(
      background: _white,
      surface: 0xfff1f3f6,
      ink: _ink,
      primary: _ink,
      accent: _navy,
      onAccent: _white,
    ),
    motif: CampaignMotif.minimal,
    required: {CampaignField.image, CampaignField.price},
  ),
  CampaignPack(
    id: 'new-arrival',
    en: 'New arrival',
    idName: 'Produk baru',
    style: PackStyle(
      background: _cream,
      surface: _sand,
      ink: _forest,
      primary: _forest,
      accent: _forest,
      onAccent: _cream,
    ),
    motif: CampaignMotif.frame,
    badge: ('New arrival', 'Produk baru'),
  ),
  CampaignPack(
    id: 'awareness',
    en: 'Brand awareness',
    idName: 'Kenalkan brand',
    style: PackStyle(
      background: _glacier,
      surface: _ocean,
      ink: _white,
      primary: _ice,
      accent: _navy,
      onAccent: _white,
    ),
    motif: CampaignMotif.circle,
    showPrice: false,
  ),
];

CampaignPack? campaignPackById(String id) {
  for (final p in campaignPacks) {
    if (p.id == id) return p;
  }
  return null;
}

/// Ensures [logoSlot] and [CampaignSlot.logo] stay the same name.
const campaignLogoSlot = logoSlot;
