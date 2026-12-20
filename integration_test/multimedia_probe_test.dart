/// Read-only codec probe for a device chosen by the project owner. It opens no
/// media, picker or other app. Running it can uninstall Lumora and erase its
/// projects on that device: read docs/DEVICE_QA.md first.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lumora/multimedia/media_codecs.dart';
import 'package:lumora/multimedia/multimedia_platform.dart';
import 'package:lumora/multimedia/video_export.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reports codecs and the first export target', (tester) async {
    const platform = AndroidMultimediaPlatform();
    final report = await platform.codecs();
    for (final c in report.codecs) {
      debugPrint(
        'codec ${c.id.name} ${c.encoder ? 'encode' : 'decode'} '
        'hardware=${c.hardware} ${c.name}',
      );
    }
    for (final (w, h) in [
      (1280, 720),
      (720, 1280),
      (1920, 1080),
      (1080, 1920),
    ]) {
      for (final fps in VideoExportSettings.frameRates) {
        final name = await platform.videoEncoderFor(
          VideoExportSettings(width: w, height: h, fps: fps),
        );
        debugPrint('h264 $w x $h @ $fps: ${name ?? 'not supported'}');
      }
    }
    // Android requires these decoders and encoders on phones.
    expect(report.canDecode(MediaCodecId.h264), isTrue);
    expect(report.canEncode(MediaCodecId.h264), isTrue);
    expect(report.canDecode(MediaCodecId.aac), isTrue);
    expect(report.canEncode(MediaCodecId.aac), isTrue);
  });
}
