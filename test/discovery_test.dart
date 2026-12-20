import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/import_screens.dart';
import 'package:lumora/main.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/studios/studio_registry.dart';
import 'package:material_ui/material_ui.dart';

import 'support/discovery_viewport.dart';
import 'support/guest_store.dart';
import 'support/project_env.dart';

Future<void> _tap(WidgetTester tester, String text) async {
  final matches = find.text(text);
  if (matches.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      matches,
      280,
      scrollable: discoveryViewport(),
    );
  }
  final finder = matches.first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String value) async {
  await tester.enterText(find.byType(TextField).first, value);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  // Phase 06: the empty state now offers New project instead of pointing to
  // Studios, because projects can be created.
  testWidgets('Projects opens an honest empty state from the home shell', (
    tester,
  ) async {
    final projects = TempProjects();
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        projectEnvironment: projects.environment,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New video'), findsOneWidget);
    await _tap(tester, 'Projects');
    await settleIO(tester, find.text('No projects yet'));
    expect(find.text('New project'), findsWidgets);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Home starts work first and keeps presets last', (tester) async {
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        projectEnvironment: TempProjects().environment,
      ),
    );
    await settleIO(tester, find.text('Recent Projects'));
    final tops = [
      for (final label in [
        'New video',
        'Product',
        'Recent Projects',
        'Curated Collections',
      ])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(
      find.text('Your projects appear here. Start with a video or a photo.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Profile'), findsNothing);

    await _tap(tester, 'New video');
    expect(find.text('Choose a video'), findsOneWidget);
    await _back(tester);
    await _tap(tester, 'Photo');
    expect(
      tester.widget<MediaImportScreen>(find.byType(MediaImportScreen)).studio,
      StudioId.photo,
    );
    await _back(tester);
    await _tap(tester, 'Presets');
    expect(find.text('Glacial Light'), findsOneWidget);
  });

  testWidgets(
    'Quick Create opens studio information and Back retains directory filters',
    (tester) async {
      await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
      await tester.pumpAndSettle();
      // Photo and Product open the import flow; other shortcuts remain
      // informational.
      await _tap(tester, 'Product');
      expect(find.byType(MediaImportScreen), findsOneWidget);
      expect(find.text('Product Studio'), findsOneWidget);
      await _back(tester);
      await _tap(tester, 'Studios');
      await _tap(tester, 'Business');
      expect(find.text('Product Studio'), findsOneWidget);
      expect(find.text('Photo Studio'), findsNothing);
      await _search(tester, '  PRODUCT ');
      await _tap(tester, 'Product Studio');
      expect(find.text('Planned media and output'), findsOneWidget);
      await _back(tester);
      expect(find.text('  PRODUCT '), findsOneWidget);
      expect(find.text('Photo Studio'), findsNothing);
      await _tap(tester, 'Home');
      await _tap(tester, 'Studios');
      expect(find.text('  PRODUCT '), findsOneWidget);
    },
  );

  testWidgets(
    'Global search opens English studio, preset, and collection results',
    (tester) async {
      await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Global search'));
      await tester.pumpAndSettle();
      expect(
        find.text('Find a studio, a preset, or an entire collection.'),
        findsOneWidget,
      );
      await _search(tester, '  CLEAN   imagery  ');
      await _tap(tester, 'Product Studio');
      await _back(tester);
      expect(find.text('  CLEAN   imagery  '), findsOneWidget);
      await _search(tester, '  glacial  Light ');
      await _tap(tester, 'Glacial Light');
      expect(find.text('Illustrative preview'), findsOneWidget);
      // Image-engine presets are executable in Photo Studio.
      await tester.scrollUntilVisible(
        find.text('Use in Photo Studio'),
        250,
        scrollable: discoveryViewport(),
      );
      expect(find.text('Apply preset'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Use in Photo Studio'),
            )
            .onPressed,
        isNotNull,
      );
      await _back(tester);
      // Presets for studios without a verified engine stay honest.
      await _search(tester, 'neon rain');
      await _tap(tester, 'Neon Rain');
      await tester.scrollUntilVisible(
        find.text('Apply preset'),
        250,
        scrollable: discoveryViewport(),
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Apply preset'),
            )
            .onPressed,
        isNull,
      );
      await _back(tester);
      await _search(tester, 'golden   hour');
      await _tap(tester, 'Golden Hour');
      await tester.scrollUntilVisible(
        find.text('Amber Terrace'),
        230,
        scrollable: discoveryViewport(),
      );
      expect(find.text('Amber Terrace'), findsOneWidget);
      await _back(tester);
      await _search(tester, 'does not exist');
      expect(find.text('No matches found'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(
        find.text('Find a studio, a preset, or an entire collection.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Indonesian search and a preset category route show localized copy',
    (tester) async {
      await tester.pumpWidget(
        LumoraApp(
          store: PreferenceStore(
            read: () async => '{"language":"id","onboardingComplete":true}',
            write: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Video baru'), findsOneWidget);
      await tester.tap(find.byTooltip('Pencarian global'));
      await tester.pumpAndSettle();
      await _search(tester, '  ESTETIKA    korea ');
      final category = find.widgetWithText(ListTile, 'Estetika Korea');
      await tester.scrollUntilVisible(
        find.text('Kategori preset'),
        180,
        scrollable: discoveryViewport(),
      );
      await tester.ensureVisible(category.last);
      await tester.pumpAndSettle();
      await tester.tap(category.last);
      await tester.pumpAndSettle();
      expect(find.text('Linen Light'), findsOneWidget);
      expect(find.text('Dalam pengembangan'), findsWidgets);
    },
  );

  testWidgets(
    'Favorites synchronize across views, persist across a new app, and can be removed',
    (tester) async {
      final store = returningGuestStore();
      await tester.pumpWidget(LumoraApp(store: store));
      await tester.pumpAndSettle();
      await _tap(tester, 'Glacier Collection');
      await _tap(tester, 'Glacial Light');
      await tester.tap(find.byTooltip('Save to favorites').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
      await _back(tester);
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
      await tester.tap(find.byTooltip('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Glacial Light'), findsOneWidget);

      await tester.pumpWidget(
        LumoraApp(key: const ValueKey('fresh-app'), store: store),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Glacial Light'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove from favorites'));
      await tester.pumpAndSettle();
      expect(find.text('No favorites yet'), findsOneWidget);
      expect((await store.load()).favoritePresetIds, isEmpty);
    },
  );

  testWidgets('Preset filters, empty results, and reset remain usable', (
    tester,
  ) async {
    await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
    await tester.pumpAndSettle();
    await _tap(tester, 'Browse presets');
    await _tap(tester, 'Cinematic');
    expect(find.text('City Frame'), findsOneWidget);
    expect(find.text('Glacial Light'), findsNothing);
    await _search(tester, 'no match');
    expect(find.text('No presets found'), findsOneWidget);
    await _tap(tester, 'Reset search');
    expect(find.text('Glacial Light'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 640),
    const Size(360, 720),
    const Size(393, 852),
    const Size(412, 850),
    const Size(480, 800),
    const Size(600, 900),
    const Size(840, 900),
    const Size(740, 360),
  ]) {
    testWidgets('${size.width} dp discovery at 200% text and reduced motion', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        tester.platformDispatcher.clearAllTestValues();
      });
      await tester.pumpWidget(
        LumoraApp(
          store: PreferenceStore(
            read: () async => '{"language":"id","onboardingComplete":true}',
            write: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'Glacier Collection');
      await _tap(tester, 'Glacial Light');
      expect(find.text('Pratinjau ilustratif'), findsOneWidget);
      await _back(tester);
      await _back(tester);
      await _tap(tester, 'Studio');
      expect(find.text('Studio kreatif'), findsOneWidget);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      '${brightness.name} discovery controls are labeled, sized, and readable',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearAllTestValues();
        });
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(LumoraApp(store: returningGuestStore()));
          await tester.pumpAndSettle();
          await _checkAccessibility(tester);
          await _tap(tester, 'Glacier Collection');
          await _checkAccessibility(tester);
          await _tap(tester, 'Glacial Light');
          await _checkAccessibility(tester);
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}

Future<void> _checkAccessibility(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}
