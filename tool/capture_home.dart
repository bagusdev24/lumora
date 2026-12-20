/// Renders Home, empty and with projects, for visual review.
///
/// `flutter test tool/capture_home.dart` writes PNG files to build/home.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/studio_shell.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/video_app.dart';

Future<void> _fonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(family['family']! as String);
    for (final f in (family['fonts']! as List).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(f['asset']! as String));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_fonts);
  const phone = Size(393, 852);
  for (final (name, size, language, brightness, text, projects) in const [
    ('phone-id-light', phone, 'id', Brightness.light, 1.0, 4),
    ('phone-en-dark', phone, 'en', Brightness.dark, 1.0, 4),
    ('phone-empty-id', phone, 'id', Brightness.light, 1.0, 0),
    ('small-id-dark', Size(320, 568), 'id', Brightness.dark, 1.0, 1),
    ('phone-en-text200', phone, 'en', Brightness.light, 2.0, 2),
    ('tablet-id-light', Size(1180, 820), 'id', Brightness.light, 1.0, 4),
  ]) {
    testWidgets(name, (tester) async {
      final app = VideoApp(tester);
      final first = await app.open(twoClips(), title: 'Liburan danau');
      final covers =
          Directory('assets/images/catalog')
              .listSync()
              .whereType<File>()
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      await tester.runAsync(() async {
        if (projects == 0) return app.library.delete(first.id);
        for (var i = 1; i < projects; i++) {
          await app.library.duplicate(
            first,
            ['Produk kopi', 'Vlog pasar pagi', 'Promo akhir tahun'][i - 1],
          );
        }
        for (final (i, p) in app.library.projects.indexed) {
          await app.library.writeThumbnail(
            p.id,
            covers[i % covers.length].readAsBytesSync(),
          );
        }
      });
      await app.show(
        StudioShell(
          preferences: AppPreferences(languageCode: language),
          saving: false,
          saveFailed: false,
          sessionOnly: false,
          onThemeChanged: (_) {},
          onLanguageChanged: (_) {},
        ),
        size: size,
        language: language,
        brightness: brightness,
        text: text,
      );
      for (final image in tester.widgetList<Image>(find.byType(Image))) {
        await tester.runAsync(
          () => precacheImage(
            image.image,
            tester.element(find.byType(StudioShell)),
          ),
        );
      }
      await app.io(10);
      expect(tester.takeException(), isNull);
      await app.capture(File('build/home/$name.png'));
    });
  }
}
