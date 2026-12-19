import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/main.dart';
import 'package:lumora/preferences.dart';
import 'package:material_ui/material_ui.dart';

class _DeviceStorage {
  _DeviceStorage([this.data]);
  String? data;
  bool canWrite = true;
  int writes = 0;

  PreferenceStore open() => PreferenceStore(
    read: () async => data,
    write: (value) async {
      if (!canWrite) throw StateError('Storage unavailable');
      writes++;
      data = value;
    },
  );
}

Future<void> _tap(WidgetTester tester, String text) async {
  final control = find.text(text).first;
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Future<void> _launch(WidgetTester tester, _DeviceStorage storage) async {
  await tester.pumpWidget(LumoraApp(key: UniqueKey(), store: storage.open()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Initialization only waits for the local preference read', (
    tester,
  ) async {
    final read = Completer<String?>();
    final store = PreferenceStore(read: () => read.future, write: (_) async {});
    await tester.pumpWidget(LumoraApp(store: store));
    expect(find.text('Opening your workspace…'), findsOneWidget);
    read.complete('{"version":1,"onboardingComplete":true}');
    await tester.pumpAndSettle();
    expect(find.text('Find your next look.'), findsOneWidget);
    expect(find.text('Opening your workspace…'), findsNothing);
  });

  testWidgets('Onboarding skip opens the workspace and survives relaunch', (
    tester,
  ) async {
    final storage = _DeviceStorage();
    await _launch(tester, storage);
    expect(find.text('Choose your language'), findsOneWidget);
    await _tap(tester, 'Continue');
    expect(find.text('Your creativity. Your rules.'), findsOneWidget);
    await _tap(tester, 'Start creating');
    await _tap(tester, 'Skip');
    expect(find.text('Find your next look.'), findsOneWidget);

    await _launch(tester, storage);
    expect(find.text('Find your next look.'), findsOneWidget);
    expect(find.text('Choose your language'), findsNothing);
  });

  testWidgets('Indonesian system language, swipe, Back, and completion', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('id', 'ID')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final storage = _DeviceStorage();
    await _launch(tester, storage);
    expect(find.text('Pilih bahasa'), findsOneWidget);
    await _tap(tester, 'Lanjut');
    expect(find.text('Kreativitasmu. Caramu.'), findsOneWidget);
    await _tap(tester, 'Mulai berkarya');
    expect(find.text('Temukan titik awalmu'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-620, 0));
    await tester.pumpAndSettle();
    expect(find.text('Dari impor hingga ekspor'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Temukan titik awalmu'), findsOneWidget);
    await _tap(tester, 'Lanjut');
    await _tap(tester, 'Lanjut');
    expect(find.text('Akses media'), findsOneWidget);
    await _tap(tester, 'Mulai berkarya');
    await _tap(tester, 'Jelajahi studio');
    expect(find.text('Studio Foto'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'otomotif');
    await tester.pumpAndSettle();
    expect(find.text('Studio Otomotif'), findsOneWidget);
    expect(find.text('Dalam pengembangan'), findsWidgets);
    expect(find.text('Studio Foto'), findsNothing);
  });

  testWidgets('Theme and language survive recreation and onboarding replay', (
    tester,
  ) async {
    final storage = _DeviceStorage('{"onboardingComplete":true}');
    await _launch(tester, storage);
    await _tap(tester, 'Profile');
    expect(find.text('Guest profile'), findsOneWidget);
    await _tap(tester, 'Dark');
    await _tap(tester, 'Bahasa Indonesia');
    expect(find.text('Profil tamu'), findsOneWidget);
    final writesBeforeReplay = storage.writes;
    await _tap(tester, 'Ulangi panduan awal');
    await _tap(tester, 'Lanjut');
    await _tap(tester, 'Lanjut');
    await _tap(tester, 'Tutup');
    expect(find.text('Profil tamu'), findsOneWidget);
    expect(storage.writes, writesBeforeReplay);

    await _launch(tester, storage);
    final workspace = find.text('Temukan gaya berikutnya.');
    expect(workspace, findsOneWidget);
    expect(Theme.of(tester.element(workspace)).brightness, Brightness.dark);
    await _tap(tester, 'Profil');
    await _tap(tester, 'English');
    expect(find.text('Guest profile'), findsOneWidget);
  });

  testWidgets(
    'Invalid preference fields recover with system and locale defaults',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('ja', 'JP')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final storage = _DeviceStorage(
        '{"version":1,"language":"fr","theme":"violet","onboardingComplete":true}',
      );
      await _launch(tester, storage);
      expect(find.text('Find your next look.'), findsOneWidget);
      await _tap(tester, 'Profile');
      expect(find.text('Match device'), findsOneWidget);
      expect(
        tester
            .widget<RadioGroup<ThemeMode>>(find.byType(RadioGroup<ThemeMode>))
            .groupValue,
        ThemeMode.system,
      );
    },
  );

  testWidgets('Corrupted storage offers Retry or a non-writing guest session', (
    tester,
  ) async {
    final storage = _DeviceStorage('{bad JSON');
    await _launch(tester, storage);
    expect(find.text('Your preferences couldn’t be loaded'), findsOneWidget);
    await _tap(tester, 'Try again');
    expect(find.text('Your preferences couldn’t be loaded'), findsOneWidget);
    await _tap(tester, 'Continue for this session');
    expect(find.text('Find your next look.'), findsOneWidget);
    await _tap(tester, 'Profile');
    await _tap(tester, 'Dark');
    expect(
      find.text('Changes in this session won’t be saved.'),
      findsOneWidget,
    );
    expect(storage.data, '{bad JSON');
    expect(storage.writes, 0);
  });

  testWidgets('Retry reloads preferences after a read error', (tester) async {
    final storage = _DeviceStorage('[]');
    await _launch(tester, storage);
    storage.data = '{"version":1,"onboardingComplete":true,"language":"id"}';
    await _tap(tester, 'Try again');
    expect(find.text('Temukan gaya berikutnya.'), findsOneWidget);
  });

  testWidgets(
    'A failed save is shown and onboarding completion can be retried',
    (tester) async {
      final storage = _DeviceStorage();
      await _launch(tester, storage);
      await _tap(tester, 'Continue');
      await _tap(tester, 'Start creating');
      storage.canWrite = false;
      await _tap(tester, 'Skip');
      expect(
        find.text('Couldn’t save your changes. Try the action again.'),
        findsOneWidget,
      );
      expect(find.text('Find your next look.'), findsNothing);
      storage.canWrite = true;
      await _tap(tester, 'Skip');
      expect(find.text('Find your next look.'), findsOneWidget);
    },
  );

  testWidgets(
    'A guest can still enter when onboarding preferences cannot be saved',
    (tester) async {
      final storage = _DeviceStorage()..canWrite = false;
      await _launch(tester, storage);
      await _tap(tester, 'Continue');
      expect(
        find.text('Couldn’t save your changes. Try the action again.'),
        findsOneWidget,
      );
      await _tap(tester, 'Continue for this session');
      expect(find.text('Find your next look.'), findsOneWidget);
      expect(storage.data, isNull);
    },
  );

  testWidgets('A future schema is preserved during safe recovery', (
    tester,
  ) async {
    const unknown = '{"version":2,"language":"id","futureField":true}';
    final storage = _DeviceStorage(unknown);
    await _launch(tester, storage);
    await _tap(tester, 'Continue for this session');
    expect(storage.data, unknown);
    expect(storage.writes, 0);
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
    for (final (code, next, start, step, workspace) in [
      (
        'en',
        'Continue',
        'Start creating',
        'Step 2 of 3',
        'Find your next look.',
      ),
      (
        'id',
        'Lanjut',
        'Mulai berkarya',
        'Langkah 2 dari 3',
        'Temukan gaya berikutnya.',
      ),
    ]) {
      testWidgets(
        '${size.width} dp $code onboarding at 200% text and reduced motion',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
          tester.platformDispatcher.localesTestValue = [Locale(code)];
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(() async {
            await tester.binding.setSurfaceSize(null);
            tester.view.resetDevicePixelRatio();
            tester.view.resetPadding();
            tester.platformDispatcher.clearAllTestValues();
          });
          await _launch(tester, _DeviceStorage());
          await _tap(tester, next);
          await _tap(tester, start);
          await _tap(tester, next);
          expect(find.text(step), findsOneWidget);
          await _tap(tester, next);
          await _tap(tester, start);
          expect(find.text(workspace), findsOneWidget);
        },
      );
    }
  }

  for (final (locale, brightness, next, start, settings) in [
    (
      const Locale('en'),
      Brightness.light,
      'Continue',
      'Start creating',
      'Profile',
    ),
    (const Locale('id'), Brightness.dark, 'Lanjut', 'Mulai berkarya', 'Profil'),
  ]) {
    testWidgets(
      '${locale.languageCode} ${brightness.name} entry controls meet accessibility guidelines',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        tester.platformDispatcher.localesTestValue = [locale];
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearAllTestValues();
        });
        final semantics = tester.ensureSemantics();
        try {
          await _launch(tester, _DeviceStorage());
          await _assertAccessible(tester);
          await _tap(tester, next);
          await _assertAccessible(tester);
          await _tap(tester, start);
          await _assertAccessible(tester);
          await _tap(tester, next);
          await _assertAccessible(tester);
          await _tap(tester, next);
          await _assertAccessible(tester);
          await _tap(tester, start);
          await _tap(tester, settings);
          await _assertAccessible(tester);
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}

Future<void> _assertAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}
