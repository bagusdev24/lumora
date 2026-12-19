import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_packs.dart';
import 'package:lumora/campaign/campaign_plan.dart';
import 'package:lumora/design/design_document.dart';

String _id(int n) => n.toRadixString(16).padLeft(32, '0');
String _ref(int n) => '${_id(n)}-800x800.png';

Campaign _campaign({
  int products = 2,
  List<String> packs = const ['launch', 'flash-sale'],
  List<DesignFormat> formats = const [DesignFormat.post, DesignFormat.story],
}) => Campaign(
  id: _id(999),
  brief: CampaignBrief(name: 'Plan'),
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  products: [
    for (var i = 1; i <= products; i++)
      CampaignProduct(
        id: _id(i),
        name: 'P$i',
        image: _ref(i),
        price: 1000,
        // Only the first product has a sale price.
        salePrice: i == 1 ? 800 : null,
      ),
  ],
  packs: packs,
  formats: [for (final f in formats) CampaignFormat(f)],
);

void main() {
  test('counts only compatible product, pack and format combinations', () {
    final plan = planCampaign(_campaign(), assetBytes: const {});
    // launch: 2 products x 2 formats; flash-sale: only product 1 x 2.
    expect(plan.add, hasLength(6));
    expect(plan.blocked, hasLength(1));
    expect(plan.blocked.single.product.name, 'P2');
    expect(plan.blocked.single.pack.id, 'flash-sale');
    expect(plan.blocked.single.missing, {CampaignField.discount});
  });

  test('products without a photo are reported, not generated', () {
    final c = _campaign(products: 1, packs: ['launch']);
    final noPhoto = c.copyWith(
      products: [c.products.single.copyWith(image: null)],
    );
    final plan = planCampaign(noPhoto, assetBytes: const {});
    expect(plan.add, isEmpty);
    expect(plan.blocked.single.missing, {CampaignField.image});
  });

  test('existing outputs are kept and not planned again', () {
    final c = _campaign(packs: ['launch']);
    final existing = CampaignItem.plan(
      _id(1),
      'launch',
      const CampaignFormat(DesignFormat.post),
    ).copyWith(state: ItemState.done);
    final plan = planCampaign(
      c.copyWith(items: [existing]),
      assetBytes: const {},
    );
    expect(plan.add, hasLength(3));
    expect(plan.existing, 1);
    final applied = plan.apply(c.copyWith(items: [existing]));
    expect(applied.items, hasLength(4));
    expect(applied.items.first.state, ItemState.done);
    expect(applied.count(ItemState.queued), 3);
  });

  test('large batches ask first and the hard limit is enforced', () {
    final small = planCampaign(_campaign(), assetBytes: const {});
    expect(small.needsConfirmation, isFalse);
    final big = planCampaign(
      _campaign(
        products: 13,
        packs: ['launch'],
        formats: [DesignFormat.post, DesignFormat.story],
      ),
      assetBytes: const {},
    );
    expect(big.add, hasLength(26));
    expect(big.needsConfirmation, isTrue);
    expect(big.overLimit, isFalse);
    final huge = planCampaign(
      _campaign(
        products: 50,
        packs: ['launch', 'food'],
        formats: [DesignFormat.post, DesignFormat.story, DesignFormat.portrait],
      ),
      assetBytes: const {},
    );
    expect(huge.add.length, greaterThan(CampaignLimits.items));
    expect(huge.overLimit, isTrue);
    expect(() => huge.apply(_campaign()), throwsStateError);
  });

  test('storage estimate counts copied images per design', () {
    final c = _campaign(products: 1, packs: ['launch']);
    final plan = planCampaign(c, assetBytes: {_ref(1): 1000000});
    // Two designs, each with its own copy plus fixed overhead.
    expect(plan.estimatedBytes, 2 * (1000000 + designOverheadBytes));
  });
}
