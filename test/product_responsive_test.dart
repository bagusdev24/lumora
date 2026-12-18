import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/l10n/generated/app_localizations.dart';
import 'package:lumora/main.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/product/product_canvas.dart';
import 'package:lumora/product/product_panels.dart';
import 'package:lumora/product/product_session.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixture_picker.dart';
import 'support/project_env.dart';

PreferenceStore _store(String language, String theme) {
  String? data =
      '{"version":1,"language":"$language","theme":"$theme",'
      '"onboardingComplete":true}';
  return PreferenceStore(
    read: () async => data,
    write: (value) async => data = value,
  );
}

Future<void> _frames(WidgetTester tester, [int milliseconds = 600]) async {
  for (var t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _settle(WidgetTester tester, Finder until) async {
  final clock = Stopwatch()..start();
  while (clock.elapsed < const Duration(seconds: 30)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 30));
    final busy = find
        .byWidgetPredicate(
          (w) => w is LinearProgressIndicator || w is CircularProgressIndicator,
        )
        .evaluate()
        .isNotEmpty;
    if (until.evaluate().isNotEmpty && !busy) break;
  }
  await _frames(tester, 300);
  expect(until, findsWidgets);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
  }
  await tester.ensureVisible(finder.first);
  await _frames(tester);
  await tester.tap(finder.first);
  await _frames(tester);
}

void main() {
  test('Indonesian distinguishes tonal shadows from product shadow', () {
    final copy = lookupAppLocalizations(const Locale('id'));
    expect(copy.adjShadows, 'Area gelap');
    expect(copy.productToolShadow, 'Bayangan produk');
  });
  const cases = [
    (Size(320, 520), 'id', 'light'),
    (Size(320, 640), 'en', 'light'),
    (Size(360, 740), 'en', 'light'),
    (Size(393, 852), 'id', 'dark'),
    (Size(412, 915), 'en', 'dark'),
    (Size(480, 960), 'id', 'light'),
    (Size(600, 960), 'en', 'light'),
    (Size(840, 1180), 'id', 'dark'),
    (Size(1180, 820), 'en', 'light'),
    (Size(740, 360), 'en', 'dark'),
  ];
  for (final (size, language, theme) in cases) {
    testWidgets(
      'Product workspace at ${size.width.toInt()}x${size.height.toInt()} '
      '$language $theme with 200% text has no overflow',
      (tester) async {
        tester.view
          ..physicalSize = size * 3
          ..devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final copy = lookupAppLocalizations(Locale(language));
        await tester.pumpWidget(
          LumoraApp(
            store: _store(language, theme),
            mediaPicker: FixturePicker('product_alpha.png'),
            projectEnvironment: TempProjects().environment,
            exportPlatform: const HostExportPlatform(),
          ),
        );
        await _settle(tester, find.text(copy.productShortcut));
        await _tap(tester, find.text(copy.productShortcut));
        await _tap(tester, find.text(copy.importGallery));
        await _settle(tester, find.text(copy.openWorkspace));
        await _tap(tester, find.text(copy.openWorkspace));
        await _settle(tester, find.byType(ProductMaskCanvas));
        final canvas = tester.getRect(find.byType(ProductMaskCanvas));
        expect(canvas.height, greaterThan(0));
        for (final icon in [
          Icons.compare,
          Icons.zoom_in,
          Icons.zoom_out,
          Icons.fit_screen,
        ]) {
          expect(
            canvas.overlaps(tester.getRect(find.byIcon(icon).first)),
            isFalse,
          );
        }
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        for (final tool in ProductTool.values.skip(1)) {
          await _tap(
            tester,
            find.bySemanticsLabel(productToolName(tool, copy)),
          );
          await _settle(tester, find.byType(Scaffold));
          expect(tester.takeException(), isNull, reason: tool.name);
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      },
    );
  }
}
