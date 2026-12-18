import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design/brand_kit.dart';
import 'package:lumora/design/design_canvas.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/design/design_editor.dart';
import 'package:lumora/design/design_renderer.dart';
import 'package:lumora/design/design_templates.dart';
import 'package:lumora/design/design_tools.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/l10n/generated/app_localizations.dart';
import 'package:lumora/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixture_picker.dart';
import 'support/guest_store.dart';
import 'support/project_env.dart';

/// Incompressible pixels, so the PNG is close to width × height × 4 bytes.
Future<String> noise(int edge, int seed) async {
  final random = Random(seed);
  final pixels = Uint8List(edge * edge * 4);
  for (var i = 0; i < pixels.length; i++) {
    // Varying alpha keeps the fourth channel in the PNG.
    pixels[i] = i % 4 == 3 ? 254 + random.nextInt(2) : random.nextInt(256);
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: edge,
    height: edge,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return base64Encode(data!.buffer.asUint8List());
}

Widget host(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a brand with every image slot full still loads', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final images = [for (var i = 0; i < 7; i++) await noise(358, i)];
    final store = BrandStore(dir);
    await store.save(
      BrandKit(
        name: 'Full',
        palette: [0xff000000, 0xffffffff],
        primary: images[0],
        secondary: images[1],
        mark: images[2],
        assets: images.sublist(3),
      ),
    );
    expect(File(dir.listSync().single.path).lengthSync(), greaterThan(4300000));
    expect((await store.load()).single.images, hasLength(7));
  });

  test(
    'a second brand replaces the first logo but not a chosen image',
    () async {
      final first = await noise(16, 1), second = await noise(16, 2);
      BrandKit kit(String logo) =>
          BrandKit(name: 'B', palette: [0xff000000, 0xffffffff], primary: logo);
      DesignLayer slot(DesignDocument d) =>
          d.layers.singleWhere((l) => l.name == logoSlot);
      final once = kit(first).apply(templateById('brand-intro')!.build('en'));
      expect(slot(kit(second).apply(once)).asset, second);
      final chosen = once.copyWith(
        layers: [
          for (final l in once.layers)
            l.name == logoSlot ? l.copyWith(role: DesignRole.custom) : l,
        ],
      );
      expect(slot(kit(second).apply(chosen)).asset, first);
    },
  );

  test('an update past the image limit is refused, not thrown', () async {
    final asset = await noise(16, 3);
    final editor = DesignEditor(
      DesignDocument(
        format: DesignFormat.post,
        background: 0xffffffff,
        layers: [
          for (var i = 0; i < DesignDocument.assetLimit; i++)
            DesignLayer(kind: LayerKind.asset, asset: asset),
          DesignLayer(kind: LayerKind.photo),
        ],
      ),
    );
    final photo = editor.page.layers.last;
    expect(
      editor.update(
        photo.id,
        (l) => l.copyWith(kind: LayerKind.asset, asset: asset),
      ),
      isFalse,
    );
    expect(editor.page.layers.last.kind, LayerKind.photo);
  });

  test('a layer name is cleaned instead of rejected', () {
    final editor = DesignEditor(DesignDocument.post());
    editor.rename(editor.page.layers.single.id, ' a\u200db\tc ');
    expect(editor.page.layers.single.name, 'abc');
  });

  testWidgets('typing a width keeps the ratio the layer had', (tester) async {
    DesignLayer? result;
    final line = DesignLayer(
      kind: LayerKind.shape,
      shape: ShapeKind.line,
      width: .6,
      height: .012,
    );
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await editTransform(
              context,
              line,
              const Size(1000, 1000),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final width = find.widgetWithText(TextFormField, 'Width (px)');
    for (final typed in ['6', '60', '600']) {
      await tester.enterText(width, typed);
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result!.width, closeTo(.6, 1e-9));
    expect(result!.height, closeTo(.012, 1e-9));
  });

  testWidgets('lines offer no unused border color', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => editAppearance(
              context,
              DesignLayer(kind: LayerKind.shape, shape: ShapeKind.line),
              replaceImage: () async => null,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Border width'), findsOneWidget);
    expect(find.text('Border color'), findsNothing);
  });

  testWidgets('lifting one finger of a pinch does not jump the layer', (
    tester,
  ) async {
    var page = DesignDocument(
      format: DesignFormat.post,
      background: 0xffffffff,
      layers: [DesignLayer(kind: LayerKind.shape, width: .3, height: .3)],
    );
    DesignDocument? draft;
    final view = TransformationController();
    addTearDown(view.dispose);
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, refresh) => DesignCanvas(
            renderer: DesignRenderer(draft ?? page, null, const {}),
            selection: {page.layers.single.id},
            pan: false,
            snapping: false,
            view: view,
            onSelect: (_, {required more}) {},
            onDraft: (next) => refresh(() => draft = next),
            onEnd: () => refresh(() {
              page = draft ?? page;
              draft = null;
            }),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(DesignCanvas));
    final a = await tester.startGesture(center - const Offset(80, 0));
    final b = await tester.startGesture(center + const Offset(80, 0));
    await a.moveBy(const Offset(-60, 0));
    await b.moveBy(const Offset(60, 0));
    await tester.pump();
    // The pinch itself reached the canvas.
    expect(
      draft?.layers.single.width ?? page.layers.single.width,
      greaterThan(.3),
    );
    await b.up();
    await tester.pump();
    final before = (draft ?? page).layers.single.x;
    // The remaining finger barely moves.
    await a.moveBy(const Offset(-1, 0));
    await a.moveBy(const Offset(-1, 0));
    await tester.pump();
    expect((draft ?? page).layers.single.x, closeTo(before, .02));
    await a.up();
  });

  testWidgets('pressing Back twice while saving closes only the editor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LumoraApp(
        store: returningGuestStore(),
        mediaPicker: FixturePicker('landscape.jpg'),
        projectEnvironment: TempProjects().environment,
        exportPlatform: const HostExportPlatform(),
      ),
    );
    Future<void> settle(Finder until) async {
      for (var i = 0; i < 300; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (i > 10 && until.evaluate().isNotEmpty) return;
      }
      expect(until, findsWidgets);
    }

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(f.first);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle(find.text('Social'));
    await tap(find.text('Social'));
    await tap(find.text('Blank canvas'));
    await settle(find.byType(DesignCanvas));
    await tap(find.text('Elements'));
    await tap(find.text('Ellipse'));
    await tester.binding.handlePopRoute();
    await tester.binding.handlePopRoute();
    await settle(find.text('Blank canvas'));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DesignCanvas), findsNothing);
    expect(find.text('Blank canvas'), findsOneWidget);
  });
}
