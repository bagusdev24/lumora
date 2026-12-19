/// Local CSV import for the product catalog. Values are data only: nothing
/// is evaluated, no URL is fetched and no path is opened. Product images are
/// assigned afterwards through the photo picker.
library;

import 'dart:convert';

import 'campaign_model.dart';

abstract final class CsvLimits {
  /// Characters of text (about the same in bytes for typical catalogs).
  static const bytes = 512 * 1024;

  /// Data rows, excluding the header.
  static const rows = 500;
}

class CsvError implements Exception {
  const CsvError(this.code, {this.line});

  /// `tooLarge`, `tooManyRows`, `quote`, `noName`, `columns` or `empty`.
  final String code;
  final int? line;
  @override
  String toString() => 'CsvError($code, line $line)';
}

/// The columns Lumora reads. Others are reported and ignored.
const csvColumns = [
  'sku',
  'name',
  'category',
  'description',
  'price',
  'sale_price',
  'currency',
  'cta',
  'availability',
  'promo',
];

/// Written by the app for people to copy; header plus two example rows.
const campaignCsvExample =
    'sku,name,category,description,price,sale_price,currency,cta\n'
    'KS-01,Kopi Susu Aren,Minuman,"Espresso, susu segar, gula aren",25000,19000,IDR,Pesan sekarang\n'
    'RB-02,Roti Bakar Cokelat,Makanan,"Roti tebal, selai cokelat",18000,,IDR,\n';

/// RFC 4180 fields: commas, CRLF or LF, double quotes with `""` escapes and
/// line breaks inside quotes. A UTF-8 byte order mark is dropped and blank
/// lines are skipped.
List<List<String>> parseCsv(String text) => [
  for (final (_, row) in parseCsvLines(text)) row,
];

/// Like [parseCsv], with the file line each record starts on.
List<(int, List<String>)> parseCsvLines(String text) {
  if (text.length > CsvLimits.bytes) throw const CsvError('tooLarge');
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  final rows = <(int, List<String>)>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false, wasQuoted = false;
  var line = 1, rowLine = 1;

  void endField() {
    row.add(field.toString());
    field.clear();
    wasQuoted = false;
  }

  void endRow() {
    endField();
    if (!(row.length == 1 && row.single.isEmpty)) {
      if (rows.length > CsvLimits.rows) {
        throw CsvError('tooManyRows', line: rowLine);
      }
      rows.add((rowLine, row));
    }
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
          wasQuoted = true;
        }
      } else {
        if (c == '\n') line++;
        field.write(c);
      }
      continue;
    }
    switch (c) {
      case '"':
        if (wasQuoted) throw CsvError('quote', line: line);
        // A quote inside an unquoted field is an ordinary character, as
        // spreadsheet apps write it.
        if (field.isNotEmpty) {
          field.write('"');
        } else {
          quoted = true;
        }
      case ',':
        endField();
      case '\r':
        if (i + 1 < text.length && text[i + 1] == '\n') i++;
        endRow();
        rowLine = ++line;
      case '\n':
        endRow();
        rowLine = ++line;
      default:
        if (wasQuoted) throw CsvError('quote', line: line);
        field.write(c);
    }
  }
  if (quoted) throw CsvError('quote', line: rowLine);
  if (field.isNotEmpty || row.isNotEmpty || wasQuoted) endRow();
  return rows;
}

/// Parses decimal input; plain text, typed in this phase as UTF-8.
String decodeCsvBytes(List<int> bytes) {
  if (bytes.length > CsvLimits.bytes * 4) throw const CsvError('tooLarge');
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const CsvError('encoding');
  }
}

/// Minor units of [currency] for a typed amount, or null when empty. Digit
/// grouping with dots or commas is accepted; signs, symbols, exponents and
/// formulas are not.
int? parsePrice(String text, CampaignCurrency currency) {
  final t = text.trim();
  if (t.isEmpty) return null;
  int whole(String digits) {
    final v = int.parse(digits);
    if (v > maxPrice) throw const FormatException('Price too large');
    return v;
  }

  if (currency.decimals == 0) {
    if (RegExp(r'^\d{1,13}$').hasMatch(t)) return whole(t);
    if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t) ||
        RegExp(r'^\d{1,3}(,\d{3})+$').hasMatch(t)) {
      return whole(t.replaceAll(RegExp(r'[.,]'), ''));
    }
    throw const FormatException('Invalid price');
  }
  String? units, cents;
  if (RegExp(r'^\d{1,11}$').hasMatch(t)) {
    units = t;
  } else if (RegExp(r'^\d{1,11}[.,]\d{1,2}$').hasMatch(t)) {
    final parts = t.split(RegExp(r'[.,]'));
    units = parts[0];
    cents = parts[1];
  } else if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d{1,2})?$').hasMatch(t)) {
    final parts = t.replaceAll(',', '').split('.');
    units = parts[0];
    cents = parts.length > 1 ? parts[1] : null;
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(t)) {
    final parts = t.replaceAll('.', '').split(',');
    units = parts[0];
    cents = parts.length > 1 ? parts[1] : null;
  } else {
    throw const FormatException('Invalid price');
  }
  final c = (cents ?? '').padRight(2, '0');
  final value = int.parse(units) * 100 + int.parse(c);
  if (value > maxPrice) throw const FormatException('Price too large');
  return value;
}

class CsvRow {
  CsvRow(this.line, this.product, this.errors, {this.existing = false});

  /// Line in the file where the row starts (the header is line 1).
  final int line;
  final CampaignProduct? product;

  /// Stable codes: `missingName`, `price`, `salePrice`, `saleAbovePrice`,
  /// `currency`, `tooLong`, `duplicateSku`.
  final List<String> errors;

  /// The SKU is already in the catalog.
  final bool existing;
}

class CsvImport {
  CsvImport(this.rows, this.ignoredColumns);
  final List<CsvRow> rows;
  final List<String> ignoredColumns;

  List<CampaignProduct> get valid => [
    for (final r in rows)
      if (r.errors.isEmpty) r.product!,
  ];

  int get invalid => rows.where((r) => r.errors.isNotEmpty).length;
}

/// Reads products from [text] for a catalog in [currency]. Each row is
/// checked on its own; nothing is added until the person confirms.
CsvImport readProductCsv(
  String text, {
  required CampaignCurrency currency,
  required Set<String> existingSkus,
  required String Function() newId,
}) {
  final table = parseCsvLines(text);
  if (table.isEmpty) throw const CsvError('empty');
  final header = [for (final h in table.first.$2) h.trim().toLowerCase()];
  if (header.toSet().length != header.length) {
    throw const CsvError('columns', line: 1);
  }
  final index = {for (var i = 0; i < header.length; i++) header[i]: i};
  if (!index.containsKey('name')) throw const CsvError('noName', line: 1);
  final ignored = [
    for (final h in header)
      if (!csvColumns.contains(h) && h.isNotEmpty) h,
  ];

  final rows = <CsvRow>[];
  final seen = <String>{};
  for (var r = 1; r < table.length; r++) {
    final (line, cells) = table[r];
    String cell(String column) {
      final i = index[column];
      return i == null || i >= cells.length ? '' : cells[i].trim();
    }

    final errors = <String>[];
    int? price, sale;
    try {
      price = parsePrice(cell('price'), currency);
    } on FormatException {
      errors.add('price');
    }
    try {
      sale = parsePrice(cell('sale_price'), currency);
    } on FormatException {
      errors.add('salePrice');
    }
    final code = cell('currency').toUpperCase();
    if (code.isNotEmpty && code != currency.code) errors.add('currency');
    if (cell('name').isEmpty) errors.add('missingName');
    if (price != null && sale != null && sale > price) {
      errors.add('saleAbovePrice');
    }
    final sku = cell('sku');
    if (sku.isNotEmpty && !seen.add(sku.toLowerCase())) {
      errors.add('duplicateSku');
    }
    CampaignProduct? product;
    if (errors.isEmpty) {
      try {
        product = CampaignProduct(
          id: newId(),
          name: cell('name'),
          sku: sku,
          category: cell('category'),
          description: cell('description'),
          price: price,
          salePrice: sale,
          availability: cell('availability'),
          promo: cell('promo'),
          cta: cell('cta'),
        );
      } on FormatException {
        errors.add('tooLong');
      }
    }
    rows.add(
      CsvRow(
        line,
        product,
        errors,
        existing:
            sku.isNotEmpty &&
            existingSkus
                .map((s) => s.toLowerCase())
                .contains(sku.toLowerCase()),
      ),
    );
  }
  return CsvImport(rows, ignored);
}
