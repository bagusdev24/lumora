import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_csv.dart';
import 'package:lumora/campaign/campaign_model.dart';

var _n = 0;
String _id() => (++_n).toRadixString(16).padLeft(32, '0');

CsvImport _read(
  String text, {
  CampaignCurrency currency = CampaignCurrency.idr,
  Set<String> existing = const {},
}) => readProductCsv(
  text,
  currency: currency,
  existingSkus: existing,
  newId: _id,
);

void main() {
  group('parser', () {
    test('quotes, commas, escaped quotes and multiline fields', () {
      final rows = parseCsv(
        'a,b,c\r\n"x, y","say ""hi""","line 1\nline 2"\n1,,3',
      );
      expect(rows, [
        ['a', 'b', 'c'],
        ['x, y', 'say "hi"', 'line 1\nline 2'],
        ['1', '', '3'],
      ]);
    });

    test('a UTF-8 byte order mark is removed', () {
      expect(parseCsv('\uFEFFname\nKopi').first, ['name']);
    });

    test('blank lines are skipped and a final newline is fine', () {
      expect(parseCsv('name\n\nKopi\n\n'), [
        ['name'],
        ['Kopi'],
      ]);
    });

    test('an unclosed quote is reported with its line', () {
      expect(
        () => parseCsv('name\n"Kopi\nTeh'),
        throwsA(isA<CsvError>().having((e) => e.line, 'line', 2)),
      );
      expect(() => parseCsv('name\n"Kopi"x'), throwsA(isA<CsvError>()));
    });

    test('size and row limits are enforced', () {
      expect(
        () => parseCsv('a\n${'x\n' * (CsvLimits.rows + 1)}'),
        throwsA(isA<CsvError>().having((e) => e.code, 'code', 'tooManyRows')),
      );
      expect(
        () => parseCsv('a' * (CsvLimits.bytes + 1)),
        throwsA(isA<CsvError>().having((e) => e.code, 'code', 'tooLarge')),
      );
    });
  });

  group('prices', () {
    test('rupiah accepts grouped and plain whole amounts', () {
      for (final (text, value) in [
        ('125000', 125000),
        ('125.000', 125000),
        ('1.250.000', 1250000),
        ('1,250,000', 1250000),
        (' 99000 ', 99000),
      ]) {
        expect(parsePrice(text, CampaignCurrency.idr), value, reason: text);
      }
    });

    test('rupiah rejects fractions, signs, symbols and formulas', () {
      for (final text in ['12.5', '-100', 'Rp100', '=1+1', '1e5', '12.34.5']) {
        expect(
          () => parsePrice(text, CampaignCurrency.idr),
          throwsFormatException,
          reason: text,
        );
      }
    });

    test('two-decimal currencies store cents', () {
      expect(parsePrice('19.99', CampaignCurrency.usd), 1999);
      expect(parsePrice('19,9', CampaignCurrency.usd), 1990);
      expect(parsePrice('1,234.50', CampaignCurrency.usd), 123450);
      expect(parsePrice('1.234,50', CampaignCurrency.eur), 123450);
      expect(parsePrice('20', CampaignCurrency.usd), 2000);
      expect(parsePrice('', CampaignCurrency.usd), isNull);
    });
  });

  group('products', () {
    const header =
        'sku,name,category,description,price,sale_price,currency,cta';

    test('maps columns by name, in any order and case', () {
      final r = _read('Name,PRICE,sku\nKopi Susu,"25.000",KS-1\nTeh,8000,TH-1');
      expect(r.valid.map((p) => p.name), ['Kopi Susu', 'Teh']);
      expect(r.valid.first.price, 25000);
      expect(r.valid.first.sku, 'KS-1');
      expect(r.rows.every((row) => row.errors.isEmpty), isTrue);
    });

    test('reports errors by row and keeps valid rows', () {
      final r = _read(
        '$header\n'
        'A1,Kopi,,,25000,19000,IDR,\n'
        'A2,,,,1000,,,\n'
        'A3,Teh,,,1000,1500,,\n'
        'A4,Susu,,,abc,,,\n'
        'A5,Roti,,,1000,,USD,\n',
      );
      expect(r.valid.map((p) => p.sku), ['A1']);
      expect(
        {for (final row in r.rows) row.line: row.errors},
        {
          2: <String>[],
          3: ['missingName'],
          4: ['saleAbovePrice'],
          5: ['price'],
          6: ['currency'],
        },
      );
    });

    test('errors name the file line, after multiline descriptions', () {
      final r = _read('name,description,price\nA,"one\ntwo\nthree",1\nB,,x');
      expect(r.rows.map((row) => row.line), [2, 5]);
      expect(r.rows.last.errors, ['price']);
    });

    test('formulas stay text and are never evaluated', () {
      final r = _read('name,description\n=HYPERLINK("x"),@SUM(A1)');
      expect(r.valid.single.name, '=HYPERLINK("x")');
      expect(r.valid.single.description, '@SUM(A1)');
    });

    test('image URLs and paths are not fetched or opened', () {
      final r = _read('name,image\nKopi,https://example.com/a.png');
      expect(r.valid.single.image, isNull);
      expect(r.ignoredColumns, ['image']);
    });

    test('duplicate SKUs in the file and in the catalog are flagged', () {
      final r = _read(
        'sku,name\nK1,Kopi\nK1,Kopi lagi\nT1,Teh\n,Tanpa SKU\n,Tanpa SKU 2',
        existing: {'T1'},
      );
      expect(r.rows[1].errors, ['duplicateSku']);
      expect(r.rows[2].existing, isTrue);
      expect(r.rows[2].errors, isEmpty);
      expect(r.valid.map((p) => p.name), [
        'Kopi',
        'Teh',
        'Tanpa SKU',
        'Tanpa SKU 2',
      ]);
    });

    test('text longer than the catalog allows is an error, not cut', () {
      final r = _read('name\n${'K' * 81}');
      expect(r.rows.single.errors, ['tooLong']);
    });

    test('a file without a name column is refused', () {
      expect(
        () => _read('sku,price\nA,1'),
        throwsA(isA<CsvError>().having((e) => e.code, 'code', 'noName')),
      );
      expect(
        () => _read('name,name\nA,B'),
        throwsA(isA<CsvError>().having((e) => e.code, 'code', 'columns')),
      );
    });

    test('a per-product call to action is kept', () {
      final r = _read('name,cta\nKopi,Chat kami');
      expect(r.valid.single.cta, 'Chat kami');
    });

    test('the example parses cleanly', () {
      final r = _read(campaignCsvExample);
      expect(r.valid, hasLength(2));
      expect(r.rows.every((row) => row.errors.isEmpty), isTrue);
    });
  });
}
