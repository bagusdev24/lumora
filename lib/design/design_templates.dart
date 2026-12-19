/// Original executable templates built from ordinary design layers. The
/// composed document is the snapshot a project keeps, so changing a definition
/// never alters saved work.
library;

import 'design_document.dart';

enum TemplateCategory { business, food, creator, lifestyle, branding }

/// Layer name a Brand Kit logo replaces.
const logoSlot = 'logo';

class DesignTemplate {
  const DesignTemplate(
    this.id,
    this.category,
    this.format,
    this.en,
    this.idName,
    this._build,
  );
  final String id;
  static const version = 1;
  final TemplateCategory category;
  final DesignFormat format;
  final String en, idName;
  final void Function(TemplatePage) _build;

  String name(String language) => language == 'id' ? idName : en;

  /// A template with a photo slot shows the project's own photo there.
  bool get usesPhoto =>
      build('en').layers.any((l) => l.kind == LayerKind.photo);

  DesignDocument build(String language) {
    final page = TemplatePage(format, language == 'id');
    _build(page);
    return DesignDocument(
      format: format,
      background: page.bg,
      gradient: page.gradient,
      gradientAngle: page.gradientAngle,
      layers: page.layers,
      template: '$id@$version',
    );
  }
}

/// Positions are left, top, width and height as fractions of the page.
/// A layer name marks a slot that Campaign Studio fills with data.
class TemplatePage {
  TemplatePage(this.format, this.indonesian);
  final DesignFormat format;
  final bool indonesian;
  final layers = <DesignLayer>[];
  int bg = 0xffffffff;
  int? gradient;
  double gradientAngle = 90;

  void back(int color, [int? to, double angle = 90]) {
    bg = color;
    gradient = to;
    gradientAngle = angle;
  }

  void photo(
    double l,
    double t,
    double w,
    double h, {
    ShapeKind shape = ShapeKind.rectangle,
    double corner = 0,
    String name = '',
    LayerFit? fit,
  }) => layers.add(
    DesignLayer(
      kind: LayerKind.photo,
      name: name,
      fit: fit,
      x: l + w / 2,
      y: t + h / 2,
      width: w,
      height: h,
      shape: shape,
      corner: corner,
    ),
  );

  void box(
    double l,
    double t,
    double w,
    double h,
    int color, {
    DesignRole role = DesignRole.primary,
    ShapeKind shape = ShapeKind.rectangle,
    double opacity = 1,
    double angle = 0,
    double corner = 0,
    double stroke = 0,
    String name = '',
  }) => layers.add(
    DesignLayer(
      kind: LayerKind.shape,
      name: name,
      x: l + w / 2,
      y: t + h / 2,
      width: w,
      height: h,
      color: color,
      role: role,
      shape: shape,
      opacity: opacity,
      angle: angle,
      corner: corner,
      filled: stroke == 0,
      stroke: color,
      strokeWidth: stroke,
    ),
  );

  void logo(double l, double t, double w, double h, int color) => layers.add(
    DesignLayer(
      kind: LayerKind.shape,
      name: logoSlot,
      x: l + w / 2,
      y: t + h / 2,
      width: w,
      height: h,
      color: color,
      role: DesignRole.accent,
      shape: ShapeKind.ellipse,
    ),
  );

  void text(
    String en,
    String id,
    double l,
    double t,
    double w,
    double h,
    double size,
    int color, {
    DesignRole role = DesignRole.text,
    bool bold = true,
    TextAlignment align = TextAlignment.left,
    double spacing = 0,
    double lineHeight = 1.15,
    bool italic = false,
    bool shadow = false,
    String name = '',
    TextAnchor anchor = TextAnchor.middle,
  }) => layers.add(
    DesignLayer(
      kind: LayerKind.text,
      name: name,
      text: indonesian ? id : en,
      x: l + w / 2,
      y: t + h / 2,
      width: w,
      height: h,
      color: color,
      role: role,
      bold: bold,
      style: TextSpec(
        size: size,
        align: align,
        spacing: spacing,
        lineHeight: lineHeight,
        italic: italic,
        shadow: shadow,
        anchor: anchor,
      ),
    ),
  );

  /// A call to action: filled pill with centered label.
  void cta(
    String en,
    String id,
    double l,
    double t,
    double w,
    double h,
    int fill,
    int ink, {
    double size = 36,
  }) {
    box(
      l,
      t,
      w,
      h,
      fill,
      role: DesignRole.accent,
      shape: ShapeKind.rounded,
      corner: .5,
    );
    text(
      en,
      id,
      l,
      t,
      w,
      h,
      size,
      ink,
      role: DesignRole.background,
      align: TextAlignment.center,
    );
  }
}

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

const _center = TextAlignment.center;

final designTemplates = <DesignTemplate>[
  DesignTemplate(
    'product-promo',
    TemplateCategory.business,
    DesignFormat.post,
    'Product promotion',
    'Promosi produk',
    (p) {
      p.back(_frost);
      p.photo(.08, .08, .84, .56, corner: .04);
      p.text(
        'Made for every day',
        'Untuk setiap hari',
        .08,
        .67,
        .84,
        .11,
        74,
        _navy,
      );
      p.text(
        'Describe what makes it useful.',
        'Jelaskan manfaat utamanya.',
        .08,
        .78,
        .6,
        .07,
        32,
        _ocean,
        bold: false,
      );
      p.text(
        'Rp99.000',
        'Rp99.000',
        .08,
        .86,
        .42,
        .08,
        56,
        _glacier,
        role: DesignRole.primary,
      );
      p.cta(
        'Order now',
        'Pesan sekarang',
        .62,
        .865,
        .3,
        .075,
        _navy,
        _white,
        size: 30,
      );
    },
  ),
  DesignTemplate(
    'new-arrival',
    TemplateCategory.business,
    DesignFormat.portrait,
    'New arrival',
    'Produk baru',
    (p) {
      p.back(_cream);
      p.text(
        'NEW ARRIVAL',
        'PRODUK BARU',
        .08,
        .06,
        .84,
        .05,
        34,
        _forest,
        role: DesignRole.primary,
        spacing: 8,
        align: _center,
      );
      p.text(
        'The season\nedit',
        'Pilihan\nmusim ini',
        .08,
        .12,
        .84,
        .17,
        92,
        _ink,
        align: _center,
        lineHeight: 1.05,
      );
      p.photo(.14, .32, .72, .52, shape: ShapeKind.rounded, corner: .5);
      p.box(.3, .875, .4, .012, _forest, shape: ShapeKind.divider);
      p.text(
        'Available from Friday',
        'Tersedia mulai Jumat',
        .1,
        .9,
        .8,
        .05,
        34,
        _ink,
        bold: false,
        align: _center,
      );
    },
  ),
  DesignTemplate(
    'flash-sale',
    TemplateCategory.business,
    DesignFormat.story,
    'Flash sale',
    'Flash sale',
    (p) {
      p.back(_navy, _glacier);
      p.text(
        'FLASH SALE',
        'FLASH SALE',
        .08,
        .1,
        .84,
        .06,
        52,
        _ice,
        role: DesignRole.accent,
        spacing: 10,
        align: _center,
      );
      p.text('50%', '50%', .05, .17, .9, .17, 320, _white, align: _center);
      p.text(
        'Today only',
        'Hari ini saja',
        .1,
        .35,
        .8,
        .05,
        54,
        _white,
        align: _center,
      );
      p.photo(.1, .43, .8, .34, corner: .06);
      p.cta(
        'Shop before midnight',
        'Belanja sebelum tengah malam',
        .14,
        .81,
        .72,
        .065,
        _white,
        _navy,
        size: 38,
      );
      p.text(
        'While stock lasts',
        'Selama persediaan ada',
        .1,
        .9,
        .8,
        .035,
        30,
        _ice,
        bold: false,
        align: _center,
      );
    },
  ),
  DesignTemplate(
    'price-list',
    TemplateCategory.business,
    DesignFormat.portrait,
    'Price list',
    'Daftar harga',
    (p) {
      p.back(_white);
      p.box(0, 0, 1, .22, _navy);
      p.text(
        'Price list',
        'Daftar harga',
        .08,
        .05,
        .84,
        .09,
        84,
        _white,
        role: DesignRole.background,
      );
      p.text(
        'Studio services',
        'Layanan studio',
        .08,
        .14,
        .84,
        .05,
        34,
        _ice,
        role: DesignRole.background,
        bold: false,
      );
      const items = [
        ('Basic session', 'Sesi dasar', 'Rp150.000'),
        ('Product shoot', 'Foto produk', 'Rp300.000'),
        ('Full package', 'Paket lengkap', 'Rp550.000'),
        ('Extra revision', 'Revisi tambahan', 'Rp50.000'),
      ];
      for (final (i, (en, id, price)) in items.indexed) {
        final y = .28 + i * .14;
        p.text(en, id, .08, y, .5, .07, 44, _ink);
        p.text(
          price,
          price,
          .58,
          y,
          .34,
          .07,
          44,
          _glacier,
          role: DesignRole.primary,
          align: TextAlignment.right,
        );
        p.box(.08, y + .09, .84, .003, _ice, role: DesignRole.neutral);
      }
      p.text(
        'Prices may change.',
        'Harga dapat berubah.',
        .08,
        .9,
        .84,
        .05,
        30,
        _coal,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'service-promo',
    TemplateCategory.business,
    DesignFormat.landscape,
    'Service promotion',
    'Promosi jasa',
    (p) {
      p.back(_frost);
      p.photo(.52, 0, .48, 1);
      p.box(
        .46,
        -.1,
        .12,
        1.2,
        _frost,
        role: DesignRole.background,
        angle: .12,
      );
      p.logo(.06, .08, .07, .124, _glacier);
      p.text(
        'Repairs done\nat your door',
        'Servis datang\nke rumah',
        .06,
        .26,
        .46,
        .34,
        108,
        _navy,
        lineHeight: 1.05,
      );
      p.text(
        'Book a visit, get a clear price first.',
        'Pesan jadwal, harga jelas di awal.',
        .06,
        .63,
        .42,
        .1,
        36,
        _ocean,
        bold: false,
      );
      p.cta('Book a visit', 'Pesan jadwal', .06, .78, .22, .1, _navy, _white);
    },
  ),
  DesignTemplate(
    'announcement',
    TemplateCategory.business,
    DesignFormat.post,
    'Business announcement',
    'Pengumuman bisnis',
    (p) {
      p.back(_sand);
      p.box(.06, .06, .88, .88, _ink, role: DesignRole.neutral, stroke: 4);
      p.logo(.43, .13, .14, .14, _ink);
      p.text(
        'ANNOUNCEMENT',
        'PENGUMUMAN',
        .12,
        .32,
        .76,
        .05,
        32,
        _ink,
        spacing: 10,
        align: _center,
      );
      p.text(
        'We are moving\nto a new space',
        'Kami pindah\nke tempat baru',
        .1,
        .4,
        .8,
        .26,
        80,
        _ink,
        align: _center,
      );
      p.text(
        'From 1 March\nJalan Melati 12',
        'Mulai 1 Maret\nJalan Melati 12',
        .14,
        .7,
        .72,
        .14,
        36,
        _coal,
        bold: false,
        align: _center,
        lineHeight: 1.4,
      );
    },
  ),
  DesignTemplate(
    'menu-promo',
    TemplateCategory.food,
    DesignFormat.portrait,
    'Menu promotion',
    'Promosi menu',
    (p) {
      p.back(_coal);
      p.photo(0, 0, 1, .55);
      p.text("Today's menu", 'Menu hari ini', .08, .59, .84, .08, 72, _cream);
      const items = [
        ('Grilled chicken rice', 'Nasi ayam bakar', '28K'),
        ('Fried noodles', 'Mie goreng', '22K'),
        ('Iced lemon tea', 'Es teh lemon', '10K'),
      ];
      for (final (i, (en, id, price)) in items.indexed) {
        final y = .7 + i * .075;
        p.text(en, id, .08, y, .62, .055, 38, _cream, bold: false);
        p.text(
          price,
          price,
          .72,
          y,
          .2,
          .055,
          38,
          _sun,
          role: DesignRole.accent,
          align: TextAlignment.right,
        );
      }
    },
  ),
  DesignTemplate(
    'food-delivery',
    TemplateCategory.food,
    DesignFormat.post,
    'Food delivery',
    'Pesan antar',
    (p) {
      p.back(_tomato);
      p.box(
        .42,
        -.18,
        .76,
        .76,
        _sun,
        role: DesignRole.accent,
        shape: ShapeKind.ellipse,
      );
      p.photo(.48, .09, .46, .46, shape: ShapeKind.ellipse);
      p.text(
        'Hot food,\nat your door',
        'Masih hangat,\nsampai rumah',
        .07,
        .6,
        .86,
        .22,
        86,
        _white,
        lineHeight: 1.05,
      );
      p.cta(
        'Order by chat',
        'Pesan lewat chat',
        .07,
        .855,
        .4,
        .085,
        _white,
        _tomato,
      );
      p.text(
        'Free within 3 km',
        'Gratis hingga 3 km',
        .52,
        .87,
        .42,
        .06,
        30,
        _white,
        bold: false,
        align: TextAlignment.right,
      );
    },
  ),
  DesignTemplate(
    'special-offer',
    TemplateCategory.food,
    DesignFormat.story,
    'Special offer',
    'Penawaran spesial',
    (p) {
      p.back(_cream);
      p.photo(0, .3, 1, .45);
      p.text(
        'Buy 2\nget 1',
        'Beli 2\ngratis 1',
        .08,
        .08,
        .84,
        .19,
        170,
        _forest,
        role: DesignRole.primary,
        lineHeight: 1,
      );
      p.box(
        .66,
        .24,
        .28,
        .16,
        _sun,
        role: DesignRole.accent,
        shape: ShapeKind.badge,
        angle: .2,
      );
      p.text(
        'This\nweek',
        'Minggu\nini',
        .66,
        .24,
        .28,
        .16,
        46,
        _ink,
        align: _center,
      );
      p.text(
        'All iced drinks, dine in or takeaway.',
        'Semua minuman dingin, makan di tempat atau bawa pulang.',
        .08,
        .79,
        .84,
        .1,
        44,
        _ink,
        bold: false,
      );
      p.text(
        'Show this story at the counter',
        'Tunjukkan story ini di kasir',
        .08,
        .91,
        .84,
        .04,
        34,
        _forest,
        role: DesignRole.primary,
      );
    },
  ),
  DesignTemplate(
    'restaurant',
    TemplateCategory.food,
    DesignFormat.landscape,
    'Restaurant announcement',
    'Pengumuman restoran',
    (p) {
      p.back(_forest);
      p.photo(.05, .08, .4, .84, shape: ShapeKind.rounded, corner: .5);
      p.text(
        'OPENING SOON',
        'SEGERA BUKA',
        .52,
        .18,
        .42,
        .08,
        40,
        _sun,
        role: DesignRole.accent,
        spacing: 8,
      );
      p.text(
        'Kitchen on\nthe corner',
        'Dapur di\nsudut jalan',
        .52,
        .3,
        .43,
        .36,
        112,
        _cream,
        lineHeight: 1.05,
      );
      p.box(.52, .72, .18, .012, _sun, role: DesignRole.accent);
      p.text(
        'Daily 10.00 to 22.00',
        'Setiap hari 10.00 sampai 22.00',
        .52,
        .77,
        .43,
        .08,
        38,
        _cream,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'educational',
    TemplateCategory.creator,
    DesignFormat.portrait,
    'Educational post',
    'Konten edukasi',
    (p) {
      p.back(_white);
      p.box(.08, .06, .16, .06, _glacier, shape: ShapeKind.rounded, corner: .5);
      p.text(
        'TIPS',
        'TIPS',
        .08,
        .06,
        .16,
        .06,
        34,
        _white,
        role: DesignRole.background,
        align: _center,
      );
      p.text(
        '3 habits for\nbetter photos',
        '3 kebiasaan agar\nfoto lebih baik',
        .08,
        .16,
        .84,
        .17,
        78,
        _navy,
      );
      const steps = [
        ('Face the window.', 'Hadapkan ke jendela.'),
        ('Clear the background.', 'Rapikan latar belakang.'),
        ('Hold still, then shoot.', 'Tahan sebentar, lalu jepret.'),
      ];
      for (final (i, (en, id)) in steps.indexed) {
        final y = .4 + i * .15;
        p.box(
          .08,
          y,
          .1,
          .08,
          _ice,
          role: DesignRole.secondary,
          shape: ShapeKind.ellipse,
        );
        p.text(
          '${i + 1}',
          '${i + 1}',
          .08,
          y,
          .1,
          .08,
          44,
          _navy,
          align: _center,
        );
        p.text(en, id, .23, y, .69, .08, 40, _ink, bold: false);
      }
      p.text(
        'Save this for later',
        'Simpan untuk nanti',
        .08,
        .9,
        .84,
        .05,
        32,
        _glacier,
        role: DesignRole.primary,
      );
    },
  ),
  DesignTemplate(
    'quote',
    TemplateCategory.creator,
    DesignFormat.post,
    'Quote',
    'Kutipan',
    (p) {
      p.back(_plum, _ocean, 45);
      p.text('“', '“', .08, .08, .3, .2, 280, _blush, role: DesignRole.accent);
      p.text(
        'Start small.\nKeep showing up.',
        'Mulai dari kecil.\nTerus hadir.',
        .1,
        .32,
        .8,
        .34,
        82,
        _white,
        lineHeight: 1.25,
      );
      p.box(.1, .74, .12, .008, _blush, role: DesignRole.accent);
      p.text(
        'Your name',
        'Nama kamu',
        .1,
        .78,
        .8,
        .06,
        36,
        _blush,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'tutorial-cover',
    TemplateCategory.creator,
    DesignFormat.story,
    'Tutorial cover',
    'Sampul tutorial',
    (p) {
      p.photo(0, 0, 1, 1);
      p.box(0, .55, 1, .45, _navy, opacity: .86);
      p.text(
        'TUTORIAL',
        'TUTORIAL',
        .08,
        .6,
        .84,
        .04,
        36,
        _sky,
        role: DesignRole.accent,
        spacing: 10,
      );
      p.text(
        'How I edit\nfood photos',
        'Cara saya edit\nfoto makanan',
        .08,
        .65,
        .84,
        .17,
        100,
        _white,
        role: DesignRole.background,
        lineHeight: 1.05,
      );
      p.text(
        'Five steps, no extra app.',
        'Lima langkah, tanpa aplikasi tambahan.',
        .08,
        .84,
        .84,
        .06,
        40,
        _ice,
        role: DesignRole.background,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'video-thumbnail',
    TemplateCategory.creator,
    DesignFormat.thumbnail,
    'Video thumbnail',
    'Thumbnail video',
    (p) {
      p.back(_ink);
      p.photo(.45, 0, .55, 1);
      p.box(-.08, -.1, .62, 1.2, _sun, role: DesignRole.accent, angle: .08);
      p.text(
        'I TRIED IT\nFOR 7 DAYS',
        'SAYA COBA\nSELAMA 7 HARI',
        .05,
        .2,
        .46,
        .5,
        70,
        _ink,
        lineHeight: 1.05,
      );
      p.cta(
        'Honest result',
        'Hasil jujur',
        .05,
        .76,
        .3,
        .13,
        _ink,
        _white,
        size: 34,
      );
    },
  ),
  DesignTemplate(
    'content-soon',
    TemplateCategory.creator,
    DesignFormat.post,
    'Content announcement',
    'Pengumuman konten',
    (p) {
      p.back(_glacier);
      p.box(
        .1,
        .1,
        .8,
        .8,
        _white,
        role: DesignRole.background,
        shape: ShapeKind.rounded,
        corner: .08,
      );
      p.photo(.16, .16, .68, .4, corner: .06);
      p.text(
        'New episode',
        'Episode baru',
        .16,
        .6,
        .68,
        .09,
        70,
        _navy,
        align: _center,
      );
      p.text(
        'Friday, 19.00',
        'Jumat, 19.00',
        .16,
        .7,
        .68,
        .06,
        38,
        _ocean,
        bold: false,
        align: _center,
      );
      p.cta(
        'Set a reminder',
        'Pasang pengingat',
        .28,
        .79,
        .44,
        .07,
        _navy,
        _white,
        size: 30,
      );
    },
  ),
  DesignTemplate(
    'fashion',
    TemplateCategory.lifestyle,
    DesignFormat.portrait,
    'Fashion promotion',
    'Promosi fashion',
    (p) {
      p.photo(0, 0, 1, 1);
      p.box(.06, .05, .88, .9, _white, role: DesignRole.neutral, stroke: 3);
      p.text(
        'LINEN\nCOLLECTION',
        'KOLEKSI\nLINEN',
        .1,
        .68,
        .8,
        .18,
        100,
        _white,
        spacing: 4,
        lineHeight: 1,
        shadow: true,
      );
      p.text(
        'Light layers for warm days',
        'Ringan untuk hari yang hangat',
        .1,
        .87,
        .8,
        .05,
        34,
        _white,
        bold: false,
        shadow: true,
      );
    },
  ),
  DesignTemplate(
    'beauty',
    TemplateCategory.lifestyle,
    DesignFormat.post,
    'Beauty promotion',
    'Promosi kecantikan',
    (p) {
      p.back(_blush);
      p.photo(.5, .1, .42, .7, shape: ShapeKind.ellipse);
      p.text(
        'Soft glow\nroutine',
        'Rutinitas\nkulit sehat',
        .07,
        .2,
        .46,
        .28,
        76,
        _plum,
        role: DesignRole.primary,
        italic: true,
        lineHeight: 1.1,
      );
      p.text(
        'Gentle care in three steps.',
        'Perawatan lembut tiga langkah.',
        .07,
        .52,
        .38,
        .14,
        34,
        _ink,
        bold: false,
      );
      p.cta(
        'Book a slot',
        'Pesan jadwal',
        .07,
        .72,
        .34,
        .08,
        _plum,
        _white,
        size: 30,
      );
      p.box(.1, .9, .8, .02, _plum, shape: ShapeKind.divider);
    },
  ),
  DesignTemplate(
    'travel',
    TemplateCategory.lifestyle,
    DesignFormat.story,
    'Travel story',
    'Cerita perjalanan',
    (p) {
      p.back(_frost);
      p.photo(.07, .06, .86, .7, corner: .08);
      p.box(
        .62,
        .68,
        .28,
        .16,
        _sun,
        role: DesignRole.accent,
        shape: ShapeKind.ellipse,
      );
      p.text(
        'DAY\n01',
        'HARI\n01',
        .62,
        .68,
        .28,
        .16,
        54,
        _ink,
        align: _center,
      );
      p.text(
        'Slow morning\nby the bay',
        'Pagi santai\ndi tepi teluk',
        .07,
        .79,
        .7,
        .12,
        76,
        _navy,
      );
      p.text(
        'Add the place and date',
        'Tulis tempat dan tanggal',
        .07,
        .92,
        .86,
        .035,
        34,
        _ocean,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'event',
    TemplateCategory.lifestyle,
    DesignFormat.poster,
    'Event announcement',
    'Pengumuman acara',
    (p) {
      p.back(_navy, _plum);
      p.box(.58, .04, .5, .35, _glacier, shape: ShapeKind.ellipse, opacity: .7);
      p.text(
        'COMMUNITY',
        'KOMUNITAS',
        .08,
        .08,
        .7,
        .04,
        44,
        _ice,
        role: DesignRole.accent,
        spacing: 12,
      );
      p.text(
        'Night\nMarket',
        'Pasar\nMalam',
        .08,
        .14,
        .84,
        .25,
        230,
        _white,
        lineHeight: 1,
      );
      p.photo(.08, .43, .84, .32, corner: .05);
      p.text(
        'Saturday, 12 April · 17.00',
        'Sabtu, 12 April · 17.00',
        .08,
        .8,
        .84,
        .05,
        56,
        _white,
      );
      p.text(
        'City park, free entry',
        'Taman kota, masuk gratis',
        .08,
        .86,
        .84,
        .04,
        44,
        _ice,
        role: DesignRole.accent,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'brand-intro',
    TemplateCategory.branding,
    DesignFormat.post,
    'Brand introduction',
    'Perkenalan brand',
    (p) {
      p.back(_frost);
      p.logo(.39, .15, .22, .22, _glacier);
      p.text(
        'Hello,\nwe are Aurora',
        'Halo,\nkami Aurora',
        .08,
        .46,
        .84,
        .22,
        84,
        _navy,
        align: _center,
      );
      p.text(
        'Small-batch goods for calm homes.',
        'Produk rumahan dalam jumlah terbatas.',
        .12,
        .72,
        .76,
        .1,
        36,
        _ocean,
        bold: false,
        align: _center,
      );
      p.box(0, .92, 1, .08, _navy);
    },
  ),
  DesignTemplate(
    'company-profile',
    TemplateCategory.branding,
    DesignFormat.landscape,
    'Company profile',
    'Profil perusahaan',
    (p) {
      p.back(_white);
      p.box(0, 0, .42, 1, _navy);
      p.logo(.05, .09, .08, .142, _sky);
      p.text(
        'Company\nprofile',
        'Profil\nperusahaan',
        .05,
        .56,
        .34,
        .32,
        92,
        _white,
        role: DesignRole.background,
        lineHeight: 1.05,
      );
      p.photo(.47, .09, .48, .5, corner: .03);
      p.text('What we do', 'Yang kami kerjakan', .47, .65, .48, .08, 46, _navy);
      p.text(
        'Describe your work in two short sentences.',
        'Jelaskan pekerjaanmu dalam dua kalimat singkat.',
        .47,
        .75,
        .48,
        .16,
        34,
        _coal,
        bold: false,
        lineHeight: 1.4,
      );
    },
  ),
  DesignTemplate(
    'testimonial',
    TemplateCategory.branding,
    DesignFormat.portrait,
    'Testimonial',
    'Testimoni',
    (p) {
      p.back(_cream);
      p.photo(.36, .07, .28, .224, shape: ShapeKind.ellipse);
      p.text(
        '★★★★★',
        '★★★★★',
        .1,
        .33,
        .8,
        .06,
        48,
        _sun,
        role: DesignRole.accent,
        align: _center,
      );
      p.text(
        '"Replace this with a real customer\'s words, shared with permission."',
        '"Ganti dengan ucapan pelanggan asli, dengan izin mereka."',
        .1,
        .42,
        .8,
        .3,
        56,
        _ink,
        align: _center,
        lineHeight: 1.35,
      );
      p.text(
        'Customer name',
        'Nama pelanggan',
        .1,
        .77,
        .8,
        .05,
        36,
        _forest,
        role: DesignRole.primary,
        align: _center,
      );
      p.logo(.45, .86, .1, .08, _forest);
    },
  ),
  DesignTemplate(
    'contact',
    TemplateCategory.branding,
    DesignFormat.story,
    'Contact information',
    'Informasi kontak',
    (p) {
      p.back(_navy);
      p.logo(.08, .09, .18, .101, _sky);
      p.text(
        "Let's\ntalk",
        'Mari\nngobrol',
        .08,
        .25,
        .84,
        .2,
        190,
        _white,
        lineHeight: 1,
      );
      const rows = [
        ('WhatsApp\n0800 0000 0000', 'WhatsApp\n0800 0000 0000'),
        ('Visit\nJalan Melati 12', 'Alamat\nJalan Melati 12'),
        ('Open\nMon to Sat, 09.00–17.00', 'Buka\nSenin–Sabtu, 09.00–17.00'),
      ];
      for (final (i, (en, id)) in rows.indexed) {
        final y = .52 + i * .13;
        p.box(.08, y - .015, .84, .002, _sky, role: DesignRole.secondary);
        p.text(
          en,
          id,
          .08,
          y,
          .84,
          .09,
          46,
          _ice,
          role: DesignRole.background,
          bold: false,
          lineHeight: 1.4,
        );
      }
    },
  ),
  DesignTemplate(
    'minimal-editorial',
    TemplateCategory.branding,
    DesignFormat.portrait,
    'Minimal editorial',
    'Editorial minimalis',
    (p) {
      p.back(_white);
      p.text('No. 04', 'No. 04', .08, .05, .4, .04, 30, _coal, bold: false);
      p.text(
        'JOURNAL',
        'JURNAL',
        .52,
        .05,
        .4,
        .04,
        30,
        _coal,
        spacing: 8,
        align: TextAlignment.right,
      );
      p.box(.08, .1, .84, .002, _ink, role: DesignRole.neutral);
      p.photo(.08, .14, .84, .6);
      p.text(
        'Quiet objects',
        'Benda yang tenang',
        .08,
        .78,
        .84,
        .08,
        76,
        _ink,
        italic: true,
        bold: false,
      );
      p.text(
        'Notes on things made to last.',
        'Catatan tentang barang yang awet.',
        .08,
        .88,
        .84,
        .05,
        32,
        _coal,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'portfolio',
    TemplateCategory.branding,
    DesignFormat.post,
    'Portfolio showcase',
    'Pamer portofolio',
    (p) {
      p.back(_coal);
      p.photo(.05, .05, .9, .72);
      p.box(.05, .8, .012, .14, _sky, role: DesignRole.accent);
      p.text('Selected work', 'Karya pilihan', .09, .8, .8, .08, 60, _white);
      p.text(
        'Photography · 2026',
        'Fotografi · 2026',
        .09,
        .88,
        .8,
        .05,
        32,
        _ice,
        role: DesignRole.accent,
        bold: false,
      );
    },
  ),
  DesignTemplate(
    'catalog-cover',
    TemplateCategory.branding,
    DesignFormat.marketplace,
    'Product catalog cover',
    'Sampul katalog',
    (p) {
      p.back(_sand);
      p.photo(.1, .3, .8, .6, corner: .02);
      p.logo(.1, .07, .1, .1, _ink);
      p.text('Catalog', 'Katalog', .24, .07, .66, .1, 160, _ink);
      p.text(
        'Home collection · Volume 1',
        'Koleksi rumah · Volume 1',
        .1,
        .2,
        .8,
        .05,
        60,
        _coal,
        bold: false,
      );
      p.box(.1, .93, .8, .006, _ink, role: DesignRole.neutral);
    },
  ),
  DesignTemplate(
    'marketplace-item',
    TemplateCategory.business,
    DesignFormat.marketplace,
    'Marketplace listing',
    'Foto marketplace',
    (p) {
      p.back(_white);
      p.photo(.1, .08, .8, .72);
      p.box(0, .84, 1, .16, _navy);
      p.text(
        'Product name',
        'Nama produk',
        .06,
        .855,
        .6,
        .07,
        90,
        _white,
        role: DesignRole.background,
      );
      p.text(
        'Size · Color',
        'Ukuran · Warna',
        .06,
        .925,
        .6,
        .05,
        56,
        _ice,
        role: DesignRole.background,
        bold: false,
      );
      p.cta(
        'Ready stock',
        'Stok tersedia',
        .68,
        .885,
        .27,
        .07,
        _white,
        _navy,
        size: 52,
      );
    },
  ),
];

DesignTemplate? templateById(String id) =>
    designTemplates.where((t) => t.id == id).firstOrNull;
