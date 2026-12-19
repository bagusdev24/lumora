import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/main.dart';

import 'support/discovery_viewport.dart';
import 'support/guest_store.dart';

void main() {
  testWidgets('Guests can browse studio availability and change appearance', (
    tester,
  ) async {
    await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
    await tester.pumpAndSettle();
    expect(find.text('Explore studios'), findsOneWidget);
    await tester.ensureVisible(find.text('Explore studios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore studios'));
    await tester.pumpAndSettle();
    expect(find.text('Photo Studio'), findsOneWidget);
    expect(find.text('Early access'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'automotive');
    await tester.pumpAndSettle();
    expect(find.text('Automotive Studio'), findsOneWidget);
    expect(find.text('In development'), findsWidgets);
    expect(find.text('Photo Studio'), findsNothing);
    await tester.tap(find.text('Profile').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Dark'))).brightness,
      Brightness.dark,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Explore studios'), findsOneWidget);
  });

  for (final viewport in [
    const Size(320, 640),
    const Size(360, 720),
    const Size(393, 852),
    const Size(412, 850),
    const Size(480, 800),
    const Size(600, 900),
    const Size(840, 900),
    const Size(740, 360),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets('${viewport.width} dp shell, ${brightness.name}, 200% text', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(viewport);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearAllTestValues();
        });
        await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
        await tester.pumpAndSettle();
        expect(
          find.byType(NavigationRail),
          viewport.width >= 600 && viewport.height >= 400
              ? findsOneWidget
              : findsNothing,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Studios'));
        await tester.pumpAndSettle();
        expect(find.text('Creative studios'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'nothing matches');
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Reset search'),
          200,
          scrollable: discoveryViewport(),
        );
        expect(find.text('No studios found'), findsOneWidget);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset search'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Photo Studio'),
          180,
          scrollable: discoveryViewport(),
        );
        expect(find.text('Photo Studio'), findsOneWidget);
        await tester.tap(find.text('Profile').first);
        await tester.pumpAndSettle();
        expect(find.text('Appearance'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Search remains visible with keyboard and system insets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studios'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.enterText(field, 'portrait');
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(field).dy, lessThan(320));
    expect(find.text('Portrait Studio'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Photo Studio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      '${brightness.name} shell meets Android accessibility guidelines',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.text('Studios'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(find.text('Profile').first);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      },
    );
  }
}
