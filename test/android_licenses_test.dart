import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/android_licenses.dart';
import 'package:lumora/guest_profile.dart';
import 'package:material_ui/material_ui.dart';

import 'support/video_app.dart';

void main() {
  test('every shipped Android library has its license text', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerAndroidLicenses();
    final found = <String, String>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final name in entry.packages) {
        if (androidLibraries.containsKey(name)) {
          found[name] = entry.paragraphs.map((p) => p.text).join('\n');
        }
      }
    }
    expect(found.keys.toSet(), androidLibraries.keys.toSet());
    expect(found['AndroidX Media3'], contains('Apache License'));
    expect(found['Checker Framework qualifiers'], contains('MIT License'));
  });

  testWidgets('the profile opens the license page', (tester) async {
    final app = VideoApp(tester);
    await app.open(twoClips());
    await app.show(
      Scaffold(
        body: SingleChildScrollView(
          child: GuestProfile(
            themeMode: ThemeMode.light,
            saving: false,
            saveFailed: false,
            sessionOnly: false,
            onThemeChanged: (_) {},
            onLanguageChanged: (_) {},
          ),
        ),
      ),
    );
    await app.tap(find.text('Open source licenses'));
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
