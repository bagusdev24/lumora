import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/video/video_export_screen.dart';
import 'package:lumora/video/video_import_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/video_app.dart';

void main() {
  for (final (size, text) in const [
    (Size(320, 568), 1.0),
    (Size(320, 640), 2.0),
    (Size(360, 740), 1.0),
    (Size(393, 852), 2.0),
    (Size(412, 915), 1.0),
    (Size(480, 960), 1.0),
    (Size(600, 960), 2.0),
    (Size(840, 1180), 1.0),
    (Size(1180, 820), 2.0),
    (Size(740, 360), 1.0),
    (Size(852, 393), 2.0),
  ]) {
    for (final language in ['en', 'id']) {
      testWidgets('fits ${size.width}x${size.height} at $text in $language', (
        tester,
      ) async {
        final id = language == 'id';
        final (app, project) = await workspace(
          tester,
          size: size,
          language: language,
          text: text,
        );
        await selectFirst(app);
        for (final tool
            in id
                ? ['Potong', 'Krop', 'Volume', 'Format']
                : ['Trim', 'Crop', 'Volume', 'Format']) {
          await app.tap(find.text(tool).first);
          expect(tester.takeException(), isNull, reason: tool);
          final close = tip(id ? 'Tutup' : 'Close');
          expect(close, findsOneWidget, reason: tool);
          expect(
            tester.getSize(find.byType(AspectRatio).first).shortestSide,
            greaterThan(40),
            reason: 'preview with $tool',
          );
          await app.tap(close);
        }
        await app.show(
          VideoExportScreen(projectId: project.id),
          size: size,
          language: language,
          text: text,
        );
        expect(tester.takeException(), isNull);
        await app.show(
          const VideoImportScreen(),
          size: size,
          language: language,
          text: text,
        );
        await app.tap(find.text(id ? 'Galeri video' : 'Video gallery'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
