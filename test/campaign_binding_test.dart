import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_binding.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_packs.dart';
import 'package:lumora/design/design_document.dart';

const _pid = '0123456789abcdef0123456789abcdef';
const _image = '0123456789abcdef0123456789abcdef-1200x1600.png';
const _logo = 'abcdef0123456789abcdef0123456789-400x400.png';

CampaignProduct _product({
  String name = 'Kopi Susu Aren',
  String description = 'Espresso dan gula aren.',
  int? price = 25000,
  int? sale = 19000,
  String? image = _image,
}) => CampaignProduct(
  id: _pid,
  name: name,
  description: description,
  price: price,
  salePrice: sale,
  image: image,
);

CampaignBrief _brief({String contact = 'WA 0812-0000-0000'}) => CampaignBrief(
  name: 'Promo Desember',
  cta: 'Pesan sekarang',
  contact: contact,
  business: 'Kopi Senja',
  start: DateTime.utc(2026, 12, 20),
  end: DateTime.utc(2026, 12, 31),
);

CampaignRender _bind(
  String pack,
  CampaignFormat format, {
  CampaignProduct? product,
  CampaignBrief? brief,
  BrandSnapshot? brand,
  String language = 'id',
}) => bindCampaignDesign(
  campaignPackById(pack)!,
  format,
  product ?? _product(),
  brief ?? _brief(),
  brand: brand,
  language: language,
);

DesignLayer _slot(DesignDocument page, CampaignSlot slot) =>
    page.layers.singleWhere((l) => l.name == slot.name);

bool _has(DesignDocument page, CampaignSlot slot) =>
    page.layers.any((l) => l.name == slot.name);

const _post = CampaignFormat(DesignFormat.post);
const _story = CampaignFormat(DesignFormat.story);
const _landscape = CampaignFormat(DesignFormat.landscape);

void main() {
  test('there are twelve original packs with unique ids', () {
    expect(campaignPacks, hasLength(12));
    expect({for (final p in campaignPacks) p.id}, hasLength(12));
  });

  test('binds real product data into typed slots', () {
    final page = _bind('launch', _post).page;
    expect(_slot(page, CampaignSlot.name).text, 'Kopi Susu Aren');
    expect(_slot(page, CampaignSlot.price).text, 'Rp19.000');
    expect(_slot(page, CampaignSlot.was).text, 'Normal Rp25.000');
    expect(_slot(page, CampaignSlot.cta).text, 'Pesan sekarang');
    expect(_slot(page, CampaignSlot.contact).text, 'WA 0812-0000-0000');
    expect(_slot(page, CampaignSlot.period).text, '20–31 Des 2026');
    final image = _slot(page, CampaignSlot.image);
    expect(image.kind, LayerKind.asset);
    expect(image.asset, _image);
    // Cutouts keep their aspect ratio.
    expect(image.fit, LayerFit.contain);
    expect(page.template, 'campaign/launch@1');
  });

  test('the discount badge is derived from the entered prices', () {
    final page = _bind('flash-sale', _post, language: 'en').page;
    expect(_slot(page, CampaignSlot.badge).text, 'Save 24%');
  });

  test('explicit promotional text wins over a derived discount', () {
    final product = CampaignProduct(
      id: _pid,
      name: 'Kopi',
      price: 25000,
      salePrice: 19000,
      image: _image,
      promo: 'Beli 2 gratis 1',
    );
    final page = _bind('flash-sale', _post, product: product).page;
    expect(_slot(page, CampaignSlot.badge).text, 'Beli 2 gratis 1');
  });

  test('missing optional fields are left out, not shown empty', () {
    final page = _bind(
      'launch',
      _post,
      product: _product(description: '', sale: null),
      brief: _brief(contact: ''),
    ).page;
    expect(_has(page, CampaignSlot.description), isFalse);
    expect(_has(page, CampaignSlot.contact), isFalse);
    expect(_has(page, CampaignSlot.was), isFalse);
    expect(_slot(page, CampaignSlot.price).text, 'Rp25.000');
  });

  test('required fields are reported and block generation', () {
    final flash = campaignPackById('flash-sale')!;
    final noSale = _product(sale: null);
    expect(flash.missing(noSale), {CampaignField.discount});
    expect(
      () => _bind('flash-sale', _post, product: noSale),
      throwsA(isA<CampaignMissing>()),
    );
    final noImage = _product(image: null);
    expect(campaignPackById('launch')!.missing(noImage), {CampaignField.image});
  });

  test('each format gets its own layout and exact canvas size', () {
    final post = _bind('launch', _post).page;
    final story = _bind('launch', _story).page;
    final wide = _bind('launch', _landscape).page;
    final custom = _bind('launch', CampaignFormat.custom(1200, 628)).page;
    expect(post.size.width, 1080);
    expect(story.size.height, 1920);
    expect(wide.size.width, 1920);
    expect(custom.size.width, 1200);
    expect(custom.size.height, 628);
    final imageWide = _slot(wide, CampaignSlot.image);
    final imageStory = _slot(story, CampaignSlot.image);
    // Wide places the product beside the text; story stacks them.
    expect(imageWide.width, lessThan(.6));
    expect(imageStory.width, greaterThan(.8));
    expect(
      _slot(wide, CampaignSlot.name).x,
      greaterThan(imageWide.x + imageWide.width / 2),
    );
  });

  test('story keeps essential text inside the safe zone', () {
    final story = _bind('launch', _story).page;
    for (final l in story.layers.where((l) => l.kind == LayerKind.text)) {
      expect(l.y - l.height / 2, greaterThanOrEqualTo(.07), reason: l.name);
      expect(l.y + l.height / 2, lessThanOrEqualTo(.94), reason: l.name);
    }
  });

  test('binding is deterministic', () {
    final a = _bind('food', _post), b = _bind('food', _post);
    expect(a.fingerprint, b.fingerprint);
    expect(a.fingerprint, matches(RegExp(r'^[0-9a-f]{16}$')));
    final c = _bind('food', _post, product: _product(name: 'Teh Melati'));
    expect(c.fingerprint, isNot(a.fingerprint));
  });

  testWidgets('long text shrinks to fit and is never truncated', (t) async {
    final long = 'Kopi susu aren dengan espresso pilihan ' * 2;
    final r = _bind('launch', _post, product: _product(name: long.trim()));
    final name = _slot(r.page, CampaignSlot.name);
    expect(name.text, long.trim());
    final original = _slot(_bind('launch', _post).page, CampaignSlot.name);
    expect(name.style!.size, lessThan(original.style!.size));

    final huge = _product(name: 'W' * 80, description: 'W ' * 150);
    final over = _bind('launch', _post, product: huge);
    expect(
      _slot(over.page, CampaignSlot.description).text,
      ('W ' * 150).trim(),
    );
    expect(over.overflow, isTrue);
  });

  test('a brand snapshot recolors by role and fills the logo slot', () {
    final brand = BrandSnapshot(
      name: 'Kopi Senja',
      palette: const [0xfffaf3e6, 0xff2b1d14, 0xffb5472b, 0xff6b8f71],
      logo: _logo,
    );
    final page = _bind('launch', _post, brand: brand).page;
    expect(page.background, 0xfffaf3e6);
    final logo = _slot(page, CampaignSlot.logo);
    expect(logo.kind, LayerKind.asset);
    expect(logo.asset, _logo);
    expect(_slot(page, CampaignSlot.name).color, 0xff2b1d14);
    expect(_has(page, CampaignSlot.brand), isFalse);
  });

  test('without a logo the business name is shown instead', () {
    final page = _bind('launch', _post).page;
    expect(_has(page, CampaignSlot.logo), isFalse);
    expect(_slot(page, CampaignSlot.brand).text, 'Kopi Senja');
  });

  test('every pack builds every format for a complete product', () {
    final formats = [
      for (final f in DesignFormat.values)
        if (f != DesignFormat.custom) CampaignFormat(f),
      CampaignFormat.custom(1200, 628),
      CampaignFormat.custom(800, 2000),
    ];
    for (final pack in campaignPacks) {
      for (final f in formats) {
        final page = _bind(pack.id, f).page;
        expect(page.size, f.size, reason: '${pack.id} ${f.key}');
        expect(_has(page, CampaignSlot.image), isTrue);
        expect(page.layers.length, lessThanOrEqualTo(DesignDocument.limit));
      }
    }
  });

  test('awareness leaves prices out', () {
    final page = _bind('awareness', _post).page;
    expect(_has(page, CampaignSlot.price), isFalse);
    expect(_has(page, CampaignSlot.badge), isFalse);
  });
}
