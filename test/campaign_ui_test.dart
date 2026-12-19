import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_catalog.dart';
import 'package:lumora/campaign/campaign_choices.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_results.dart';
import 'package:lumora/campaign/campaign_screens.dart';
import 'package:lumora/campaign/campaign_session.dart';
import 'package:lumora/campaign/campaign_store.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design_system/lumora_theme.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/l10n/generated/app_localizations.dart';
import 'package:lumora/main.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_services.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:material_ui/material_ui.dart';

import 'design_gate_test.dart' show stripes;
import 'support/guest_store.dart';
import 'support/project_env.dart';

const _pid = '0123456789abcdef0123456789abcdef';

/// Lets real file IO and the generation queue run, then settles.
Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 1500 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
  expect(finder, findsWidgets);
}

class _Harness {
  _Harness(this.projects, this.library, this.store);
  final TempProjects projects;
  final ProjectLibrary library;
  final CampaignStore store;
}

/// A campaign with one product photo, the launch pack and three sizes.
Future<(_Harness, Campaign)> _ready(
  WidgetTester tester, {
  Directory? exportsDir,
}) async {
  final projects = TempProjects();
  late _Harness h;
  late Campaign campaign;
  await tester.runAsync(() async {
    projects.root.createSync(recursive: true);
    final library = ProjectLibrary.withStore(
      ProjectStore(projects.projectsRoot),
      exportsDir: exportsDir ?? projects.exportsDir,
    );
    await library.load();
    final store = CampaignStore(Directory('${projects.root.path}/campaigns'));
    h = _Harness(projects, library, store);
    var c = await store.create(CampaignBrief(name: 'Promo Akhir Tahun'));
    final image = await store
        .vault(c.id)
        .adoptBytes(base64Decode(await stripes(600, 800)));
    campaign = await store.save(
      c.copyWith(
        products: [
          CampaignProduct(
            id: _pid,
            name: 'Kopi Susu Aren',
            price: 25000,
            image: image,
          ),
        ],
        packs: ['launch'],
        formats: const [
          CampaignFormat(DesignFormat.post),
          CampaignFormat(DesignFormat.story),
          CampaignFormat(DesignFormat.landscape),
        ],
      ),
    );
  });
  return (h, campaign);
}

Widget _app(_Harness h, Widget home, {Locale? locale, ThemeData? theme}) =>
    ProjectServices(
      library: h.library,
      platform: const HostExportPlatform(),
      projectsRequests: ValueNotifier(0),
      child: MaterialApp(
        theme: theme ?? LumoraTheme.light,
        locale: locale ?? const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void main() {
  testWidgets('Campaign Studio opens from Studios and creates a campaign', (
    tester,
  ) async {
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        projectEnvironment: TempProjects().environment,
        exportPlatform: const HostExportPlatform(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studios'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'campaign');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Campaign Studio'));
    await tester.pumpAndSettle();
    final open = find.text('Open campaigns');
    await tester.scrollUntilVisible(
      open,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(open);
    await _until(tester, find.text('No campaigns yet'));

    await tester.tap(find.widgetWithText(FilledButton, 'New campaign').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Ramadan Sale  ');
    await tester.tap(find.text('Create'));
    await _until(tester, find.text('Campaign brief'));
    expect(find.text('Ramadan Sale'), findsOneWidget);
    final note = find.text(
      'Add a product with a photo, a layout pack and a size first.',
    );
    await tester.scrollUntilVisible(
      note,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(note, findsOneWidget);
    final review = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Review designs'),
    );
    expect(review.onPressed, isNull);

    await tester.pageBack();
    await _until(tester, find.textContaining('0 products'));
    expect(find.text('Ramadan Sale'), findsOneWidget);
  });

  testWidgets('one product becomes three designs that export as files', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final (h, campaign) = await _ready(tester);
    await tester.pumpWidget(
      _app(h, CampaignScreen(store: h.store, campaign: campaign)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Review designs'));
    await _until(tester, find.text('Review before generating'));
    await tester.tap(find.text('Generate 3 designs'));
    await _until(tester, find.text('See results'));
    expect(find.text('3 designs are ready to review'), findsOneWidget);
    expect(h.projects.projectIds, hasLength(3));

    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();
    expect(find.text('Results (3)'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Kopi Susu Aren, .*, Generated$')),
      findsNWidgets(3),
    );

    await tester.tap(find.text('Export all 3 designs'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Export 3 designs'));
    await _until(tester, find.text('3 of 3 exported'));
    final files = await tester.runAsync(
      () => h.projects.exportsDir
          .list(recursive: true)
          .where((e) => e is File && e.path.endsWith('.png'))
          .toList(),
    );
    expect(files, hasLength(3));
    semantics.dispose();
  });

  testWidgets('an export folder that cannot be made does not trap the user', (
    tester,
  ) async {
    final (h, campaign) = await _ready(tester);
    await tester.pumpWidget(
      _app(h, CampaignScreen(store: h.store, campaign: campaign)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review designs'));
    await _until(tester, find.text('Review before generating'));
    await tester.tap(find.text('Generate 3 designs'));
    await _until(tester, find.text('See results'));
    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();
    // A file where the exports folder should be: the folder can't be made.
    await tester.runAsync(() async {
      final dir = h.projects.exportsDir;
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      File(dir.path).writeAsStringSync('x');
    });
    await tester.tap(find.text('Export all 3 designs'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Export 3 designs'));
    await _until(tester, find.text('Export summary'));
    expect(find.text('The file couldn’t be written'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Export all 3 designs'), findsOneWidget);
  });

  for (final (size, locale, dark) in [
    (const Size(320, 640), const Locale('id'), false),
    (const Size(640, 360), const Locale('en'), true),
    (const Size(1024, 768), const Locale('id'), true),
  ]) {
    testWidgets('setup fits $size ${locale.languageCode} '
        '${dark ? 'dark' : 'light'} at 200% text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      final (h, campaign) = await _ready(tester);
      await tester.pumpWidget(
        _app(
          h,
          CampaignScreen(store: h.store, campaign: campaign),
          locale: locale,
          theme: dark ? LumoraTheme.dark : LumoraTheme.light,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          locale.languageCode == 'id' ? 'Brief kampanye' : 'Campaign brief',
        ),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }

  for (final (size, locale) in [
    (const Size(320, 640), const Locale('id')),
    (const Size(1024, 768), const Locale('en')),
  ]) {
    testWidgets('every setup screen fits $size ${locale.languageCode} '
        'at 200% text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, campaign) = await _ready(tester);
      final session = CampaignSession(
        store: h.store,
        library: h.library,
        platform: const HostExportPlatform(),
        campaign: campaign,
        language: locale.languageCode,
      );
      addTearDown(session.dispose);
      for (final screen in <Widget>[
        BriefScreen(session: session),
        CatalogScreen(session: session),
        ProductForm(session: session, product: campaign.products.single),
        CsvImportScreen(session: session),
        PacksScreen(session: session),
        FormatsScreen(session: session),
      ]) {
        await tester.pumpWidget(_app(h, screen, locale: locale));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('results, preview and progress fit 320 dp id at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final (h, campaign) = await _ready(tester);
    final session = CampaignSession(
      store: h.store,
      library: h.library,
      platform: const HostExportPlatform(),
      campaign: campaign,
      language: 'id',
    );
    addTearDown(session.dispose);
    await tester.runAsync(() async {
      final plan = await session.plan();
      await session.update(plan.apply);
      await session.runner.start();
    });
    expect(session.campaign.count(ItemState.done), 3);
    const id = Locale('id');
    for (final screen in <Widget>[
      CampaignScreen(store: h.store, campaign: session.campaign),
      DesignPreviewScreen(session: session, item: session.campaign.items.first),
      ProgressScreen(session: session),
    ]) {
      await tester.pumpWidget(_app(h, screen, locale: id));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
