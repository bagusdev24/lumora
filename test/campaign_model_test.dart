import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/design/design_document.dart';

const _pid = '0123456789abcdef0123456789abcdef';
const _cid = 'fedcba9876543210fedcba9876543210';

CampaignProduct _product({int? price = 150000, int? sale = 99000}) =>
    CampaignProduct(
      id: _pid,
      name: 'Kopi Susu Aren',
      sku: 'KSA-01',
      category: 'Minuman',
      description: 'Espresso, susu segar,\ngula aren.',
      price: price,
      salePrice: sale,
    );

Campaign _campaign() => Campaign(
  id: _cid,
  createdAt: DateTime.utc(2026, 12, 19),
  updatedAt: DateTime.utc(2026, 12, 19),
  brief: CampaignBrief(
    name: 'Promo Akhir Tahun',
    objective: CampaignObjective.flashSale,
    currency: CampaignCurrency.idr,
    cta: 'Pesan sekarang',
    contact: 'WA 0812-0000-0000',
    business: 'Kopi Senja',
    start: DateTime.utc(2026, 12, 20),
    end: DateTime.utc(2026, 12, 31),
  ),
  products: [_product()],
  packs: const ['flash-sale'],
  formats: [
    const CampaignFormat(DesignFormat.post),
    const CampaignFormat(DesignFormat.story),
    CampaignFormat.custom(1200, 628),
  ],
);

void main() {
  group('prices', () {
    test('discount is derived from entered prices and rounded down', () {
      expect(_product(price: 150000, sale: 99000).discountPercent, 34);
      expect(_product(price: 3, sale: 2).discountPercent, 33);
    });

    test('no discount without both prices or without a reduction', () {
      expect(_product(price: null, sale: 99000).discountPercent, isNull);
      expect(_product(price: 150000, sale: null).discountPercent, isNull);
      expect(_product(price: 1000, sale: 1000).discountPercent, isNull);
      // Under one percent is never shown as a discount.
      expect(_product(price: 100000, sale: 99999).discountPercent, isNull);
    });

    test('a promotional price above the regular price is rejected', () {
      expect(() => _product(price: 1000, sale: 1200), throwsFormatException);
      expect(() => _product(price: -1, sale: null), throwsFormatException);
    });

    test('currency formatting follows minor units', () {
      expect(CampaignCurrency.idr.format(1250000, 'id'), 'Rp1.250.000');
      expect(CampaignCurrency.usd.format(1999, 'en'), r'$19.99');
    });
  });

  group('validation', () {
    test('rejects bad ids, empty names and long text', () {
      expect(() => CampaignProduct(id: 'x', name: 'A'), throwsFormatException);
      expect(
        () => CampaignProduct(id: _pid, name: '  '),
        throwsFormatException,
      );
      expect(
        () => CampaignProduct(id: _pid, name: 'A' * 81),
        throwsFormatException,
      );
      expect(
        () => CampaignProduct(id: _pid, name: 'A', image: '../x.png'),
        throwsFormatException,
      );
    });

    test('end date cannot precede start date', () {
      expect(
        () => CampaignBrief(
          name: 'A',
          start: DateTime.utc(2026, 12, 2),
          end: DateTime.utc(2026, 12, 1),
        ),
        throwsFormatException,
      );
    });

    test('unsafe control characters are removed from text', () {
      final p = CampaignProduct(id: _pid, name: 'Kopi\u202e\u0000 Aren');
      expect(p.name, 'Kopi Aren');
    });

    test('custom output sizes must be a valid canvas', () {
      expect(() => CampaignFormat.custom(100, 100), throwsFormatException);
      expect(CampaignFormat.custom(1200, 628).size.width, 1200);
    });
  });

  group('serialization', () {
    test('round trips through JSON', () {
      final c = _campaign();
      final back = Campaign.fromJson(jsonDecode(jsonEncode(c.toJson())));
      expect(jsonEncode(back.toJson()), jsonEncode(c.toJson()));
      expect(
        back.products.single.description,
        'Espresso, susu segar,\ngula aren.',
      );
      expect(back.formats.last.key, 'custom-1200x628');
    });

    test('a newer campaign schema is refused, not misread', () {
      final json = _campaign().toJson()
        ..['version'] = campaignSchemaVersion + 1;
      expect(() => Campaign.fromJson(json), throwsA(isA<CampaignTooNew>()));
    });

    test('malformed manifests are rejected', () {
      final json = _campaign().toJson()..['products'] = 'nope';
      expect(() => Campaign.fromJson(json), throwsFormatException);
    });
  });

  group('job items', () {
    test('item ids are stable for the same product, pack and format', () {
      final a = CampaignItem.plan(
        _pid,
        'flash-sale',
        const CampaignFormat(DesignFormat.post),
      );
      final b = CampaignItem.plan(
        _pid,
        'flash-sale',
        const CampaignFormat(DesignFormat.post),
      );
      expect(a.id, b.id);
      expect(a.state, ItemState.queued);
    });

    test('reopening turns running work into interrupted work', () {
      final item = CampaignItem.plan(
        _pid,
        'flash-sale',
        const CampaignFormat(DesignFormat.post),
      ).copyWith(state: ItemState.running, project: _cid);
      final c = _campaign().copyWith(items: [item], job: JobState.running);
      final back = Campaign.fromJson(jsonDecode(jsonEncode(c.toJson())))
          .reconciled();
      expect(back.job, JobState.interrupted);
      expect(back.items.single.state, ItemState.queued);
      // The reserved project id is kept so a retry can find published work.
      expect(back.items.single.project, _cid);
    });

    test('counts by state', () {
      final items = [
        for (final f in [DesignFormat.post, DesignFormat.story])
          CampaignItem.plan(_pid, 'flash-sale', CampaignFormat(f)),
      ];
      final c = _campaign().copyWith(
        items: [
          items[0].copyWith(state: ItemState.done),
          items[1],
        ],
      );
      expect(c.count(ItemState.done), 1);
      expect(c.count(ItemState.queued), 1);
    });
  });
}
