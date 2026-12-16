// On-device Photo Studio checks for Phase 06.
//
// Runs inside the Lumora process through Flutter's own input pipeline, so it
// cannot reach other apps. It uses only project-owned fixtures, writes to
// dedicated QA directories inside Lumora's private storage, and removes them
// afterwards. It never opens the system picker, the gallery, or the share
// sheet: those need manual verification (docs/DEVICE_QA.md).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/main.dart';
import 'package:lumora/media/media_import.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/preferences.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

/// Hands Lumora a private copy of an embedded fixture, as the picker channel
/// does, without opening any system UI.
class _QaPicker implements MediaPickerPlatform {
  _QaPicker(this.dir);
  final Directory dir;
  Uint8List bytes = base64Decode(landscapeJpg);
  String name = 'qa-landscape.jpg';
  int _count = 0;

  @override
  Future<PickedMedia?> pick(MediaSource source, {required int maxBytes}) async {
    await dir.create(recursive: true);
    final file = File('${dir.path}/qa-${_count++}.media');
    await file.writeAsBytes(bytes, flush: true);
    return PickedMedia(
      id: 'qa-$_count',
      path: file.path,
      byteSize: bytes.length,
      displayName: name,
    );
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<void> discard(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<int> cleanupAbandoned() async => 0;
}

PreferenceStore _prefs() {
  String? data = '{"version":1,"language":"en","onboardingComplete":true}';
  return PreferenceStore(
    read: () async => data,
    write: (value) async => data = value,
  );
}

/// Waits in real time until [finder] matches, pumping frames meanwhile.
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final clock = Stopwatch()..start();
  while (finder.evaluate().isEmpty) {
    if (clock.elapsed > timeout) {
      fail('Timed out waiting for $finder');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitFor(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 200));
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 200));
}

void _report(String line) => debugPrint('QA: $line');

Future<ui.Image> _decode(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  return (await codec.getNextFrame()).image;
}

/// A synthetic gradient photo encoded as PNG.
Future<Uint8List> _gradientPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final rect = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  ui.Canvas(recorder).drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, const [
        Color(0xFF1579E6),
        Color(0xFFF59E0B),
      ]),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

bool _hasExif(Uint8List jpeg) {
  // APP1 segments carry EXIF and XMP; Lumora's encoder writes neither.
  for (var i = 2; i + 3 < jpeg.length;) {
    if (jpeg[i] != 0xFF) return false;
    final marker = jpeg[i + 1];
    if (marker == 0xDA) return false; // Start of scan: headers are over.
    final length = (jpeg[i + 2] << 8) | jpeg[i + 3];
    if (marker == 0xE1) return true;
    i += 2 + length;
  }
  return false;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ProjectEnvironment qa;
  late Directory imports;

  setUpAll(() async {
    final real = await ProjectEnvironment.resolve();
    qa = ProjectEnvironment(
      projectsRoot: Directory('${real.projectsRoot.parent.path}/qa_projects'),
      exportsDir: Directory('${real.exportsDir.path}/qa'),
    );
    imports = Directory('${Directory.systemTemp.path}/qa_imports');
    for (final dir in [qa.projectsRoot, qa.exportsDir, imports]) {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  });

  tearDownAll(() async {
    for (final dir in [qa.projectsRoot, qa.exportsDir, imports]) {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  });

  Widget app(_QaPicker picker) => LumoraApp(
    key: UniqueKey(),
    store: _prefs(),
    mediaPicker: picker,
    projectEnvironment: () async => qa,
  );

  testWidgets('autosave, restart recovery, and JPEG and PNG export', (
    tester,
  ) async {
    final resources = await const AndroidExportPlatform().resources();
    _report(
      'resources availableMemory=${resources.availableMemory} '
      'budget=${resources.memoryBudget} freeStorage=${resources.freeStorage} '
      'gallerySupported=${resources.gallerySupported} '
      'shareSupported=${resources.shareSupported}',
    );

    final picker = _QaPicker(imports);
    await tester.pumpWidget(app(picker));
    await _tap(tester, find.text('Photo'));
    await _tap(tester, find.text('Photo gallery'));
    await _tap(tester, find.text('Open in workspace'));
    await _waitFor(tester, find.text('Not saved yet'));

    await _tap(tester, find.text('Crop'));
    final autosave = Stopwatch()..start();
    await _tap(tester, find.byTooltip('Rotate 90°'));
    await _waitFor(tester, find.text('Saved'));
    _report(
      'autosave commit-to-Saved ${autosave.elapsedMilliseconds} ms '
      '(includes the 800 ms debounce)',
    );
    expect(find.text('Result 80 × 120 px'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _waitFor(tester, find.text('Saved to Projects'));
    final ids = [
      for (final e in qa.projectsRoot.listSync())
        if (e is Directory) e.uri.pathSegments.where((s) => s.isNotEmpty).last,
    ];
    expect(ids, hasLength(1));
    final projectDir = '${qa.projectsRoot.path}/${ids.single}';
    expect(File('$projectDir/source.media').existsSync(), isTrue);
    expect(File('$projectDir/project.json').existsSync(), isTrue);
    expect(imports.listSync(), isEmpty, reason: 'working copy moved');

    // A fresh app instance reads the project from disk.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    final load = Stopwatch()..start();
    await tester.pumpWidget(app(picker));
    await _tap(tester, find.text('Projects').last);
    await _waitFor(tester, find.text('qa-landscape'));
    _report('library load to visible ${load.elapsedMilliseconds} ms');
    _report(
      'thumbnail written=${File('$projectDir/thumbnail.png').existsSync()}',
    );

    await _tap(tester, find.text('qa-landscape'));
    await _waitFor(tester, find.text('Saved'));
    await _tap(tester, find.text('Crop'));
    expect(find.text('Result 80 × 120 px'), findsOneWidget);

    // JPEG at original size, through Android's Bitmap encoder.
    await _tap(tester, find.byTooltip('Export'));
    await _waitFor(tester, find.text('File name'));
    var timer = Stopwatch()..start();
    await _tap(tester, find.widgetWithText(FilledButton, 'Export'));
    await _waitFor(tester, find.text('Export ready'));
    _report('JPEG 80x120 export ${timer.elapsedMilliseconds} ms');
    final jpeg = File('${qa.exportsDir.path}/qa-landscape.jpg');
    expect(jpeg.existsSync(), isTrue);
    final jpegBytes = await jpeg.readAsBytes();
    expect(jpegBytes.sublist(0, 2), [0xFF, 0xD8]);
    expect(_hasExif(jpegBytes), isFalse);
    final jpegImage = await _decode(jpeg);
    expect((jpegImage.width, jpegImage.height), (80, 120));
    jpegImage.dispose();
    _report('JPEG bytes ${jpegBytes.length}');

    await _tap(tester, find.text('Continue editing'));
    await _waitFor(tester, find.byTooltip('Export'));
    await _tap(tester, find.byTooltip('Export'));
    await _tap(tester, find.text('PNG'));
    timer = Stopwatch()..start();
    await _tap(tester, find.widgetWithText(FilledButton, 'Export'));
    await _waitFor(tester, find.text('Export ready'));
    _report('PNG 80x120 export ${timer.elapsedMilliseconds} ms');
    final png = File('${qa.exportsDir.path}/qa-landscape.png');
    final pngBytes = await png.readAsBytes();
    expect(pngBytes.sublist(1, 4), utf8.encode('PNG'));
    final pngImage = await _decode(png);
    expect((pngImage.width, pngImage.height), (80, 120));
    pngImage.dispose();
    expect(Directory('${qa.exportsDir.path}/.work').listSync(), isEmpty);

    final manifest = jsonDecode(
      await File('$projectDir/project.json').readAsString(),
    ) as Map<String, Object?>;
    expect(manifest['exports'], hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('EXIF orientation is applied to exported pixels', (tester) async {
    final picker = _QaPicker(imports)
      ..bytes = base64Decode(orientation6Jpg)
      ..name = 'qa-rotated.jpg';
    await tester.pumpWidget(app(picker));
    await _tap(tester, find.text('Photo'));
    await _tap(tester, find.text('Photo gallery'));
    await _tap(tester, find.text('Open in workspace'));
    await _tap(tester, find.byTooltip('Export'));
    await _waitFor(tester, find.text('80 × 120 px'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Export'));
    await _waitFor(tester, find.text('Export ready'));
    final file = File('${qa.exportsDir.path}/qa-rotated.jpg');
    final bytes = await file.readAsBytes();
    expect(_hasExif(bytes), isFalse);
    final image = await _decode(file);
    // The 120 × 80 sensor image with orientation 6 is 80 × 120 upright.
    expect((image.width, image.height), (80, 120));
    image.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('12 MP export timing, then cancellation leaves no file', (
    tester,
  ) async {
    final store = ProjectStore(qa.projectsRoot);
    final source = File('${imports.path}/large.png');
    await imports.create(recursive: true);
    await source.writeAsBytes(await _gradientPng(4000, 3000), flush: true);
    await store.create(
      sourceFile: source,
      source: ProjectSource(
        format: ImageFormat.png,
        byteSize: await source.length(),
        width: 4000,
        height: 3000,
      ),
      title: 'qa-large',
      edit: const EditState(),
    );

    await tester.pumpWidget(app(_QaPicker(imports)));
    await _tap(tester, find.text('Projects').last);
    await _tap(tester, find.byTooltip('More actions for qa-large'));
    await _tap(tester, find.text('Export'));
    await _waitFor(tester, find.text('4,000 × 3,000 px'));

    final full = Stopwatch()..start();
    await _tap(tester, find.widgetWithText(FilledButton, 'Export'));
    final memoryDialog = find.text('Full size needs more memory');
    final ready = find.text('Export ready');
    await _waitFor(
      tester,
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            (w.data == 'Export ready' ||
                w.data == 'Full size needs more memory'),
      ),
      timeout: const Duration(minutes: 3),
    );
    if (memoryDialog.evaluate().isNotEmpty) {
      _report('12 MP export asked to reduce size (memory budget)');
      await _tap(tester, find.text('Cancel'));
    } else {
      expect(ready, findsOneWidget);
      final out = File('${qa.exportsDir.path}/qa-large.jpg');
      _report(
        '12 MP JPEG export ${full.elapsedMilliseconds} ms, '
        '${await out.length()} bytes',
      );
      await _tap(tester, find.text('Continue editing'));
      await _waitFor(tester, find.byTooltip('Export'));
      await _tap(tester, find.byTooltip('Export'));
    }

    // Cancel during rendering.
    for (final f in qa.exportsDir.listSync().whereType<File>()) {
      await f.delete();
    }
    await _tap(tester, find.widgetWithText(FilledButton, 'Export'));
    await _waitFor(
      tester,
      find.text('Applying your edits'),
      timeout: const Duration(minutes: 2),
    );
    final cancel = Stopwatch()..start();
    await _tap(tester, find.widgetWithText(OutlinedButton, 'Cancel'));
    await _waitFor(tester, find.text('Export cancelled. No file was created.'));
    _report('cancel to settled ${cancel.elapsedMilliseconds} ms');
    expect(qa.exportsDir.listSync().whereType<File>(), isEmpty);
    final work = Directory('${qa.exportsDir.path}/.work');
    expect(work.existsSync() ? work.listSync() : const [], isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
