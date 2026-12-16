import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_import.dart';
import 'package:lumora/media/media_model.dart';

import 'support/fixture_picker.dart';

Future<T> _run<T>(WidgetTester tester, Future<T> Function() body) async =>
    (await tester.runAsync(body)) as T;

Future<MediaImportError?> _failure(
  WidgetTester tester,
  MediaImporter importer,
) => _run(tester, () async {
  try {
    final media = await importer.importImage(MediaSource.photoPicker);
    media.release();
    return null;
  } on MediaImportException catch (error) {
    return error.error;
  }
});

void main() {
  for (final (name, format) in [
    ('landscape.jpg', ImageFormat.jpeg),
    ('landscape.png', ImageFormat.png),
    ('landscape.webp', ImageFormat.webp),
  ]) {
    testWidgets('imports a valid ${format.label} with real metadata', (
      tester,
    ) async {
      final picker = FixturePicker(name);
      final importer = MediaImporter(picker);
      final media = await _run(
        tester,
        () => importer.importImage(MediaSource.photoPicker),
      );
      final source = media.source;
      expect(source.format, format);
      expect(source.mimeType, format.mimeType);
      expect(source.kind, MediaKind.image);
      expect(source.pixelWidth, 120);
      expect(source.pixelHeight, 80);
      expect(source.byteSize, picker.source.lengthSync());
      expect(source.displayName, name);
      expect(source.exifOrientation, isNull);
      expect(media.preview.width, 120);
      expect(media.preview.height, 80);
      expect(source.internalPath, startsWith(picker.directory.path));
      await _run(tester, () async => media.release());
      expect(picker.privateFiles, isEmpty);
    });
  }

  testWidgets('applies EXIF orientation to metadata and preview', (
    tester,
  ) async {
    final importer = MediaImporter(FixturePicker('orientation_6.jpg'));
    final media = await _run(
      tester,
      () => importer.importImage(MediaSource.files),
    );
    expect(media.source.exifOrientation, 6);
    expect(media.source.pixelWidth, 80);
    expect(media.source.pixelHeight, 120);
    expect(media.preview.width, 80);
    expect(media.preview.height, 120);
    media.release();
  });

  testWidgets('bounds the preview without changing source metadata', (
    tester,
  ) async {
    final importer = MediaImporter(
      FixturePicker('landscape.jpg'),
      limits: const MediaImportLimits(previewLongEdge: 60),
    );
    final media = await _run(
      tester,
      () => importer.importImage(MediaSource.photoPicker),
    );
    expect(media.preview.width, 60);
    expect(media.preview.height, 40);
    expect(media.source.pixelWidth, 120);
    media.release();
  });

  final rejections = {
    'not_an_image.jpg': MediaImportError.unsupportedFormat,
    'landscape.heic': MediaImportError.unsupportedFormat,
    'landscape.gif': MediaImportError.unsupportedFormat,
    'truncated.jpg': MediaImportError.corrupted,
    'dimension_bomb.png': MediaImportError.dimensionsTooLarge,
  };
  for (final MapEntry(key: name, value: expected) in rejections.entries) {
    testWidgets('rejects $name and removes the private copy', (tester) async {
      final picker = FixturePicker(name);
      expect(await _failure(tester, MediaImporter(picker)), expected);
      expect(picker.privateFiles, isEmpty);
      expect(picker.discarded, hasLength(1));
    });
  }

  testWidgets('rejects files above the byte limit', (tester) async {
    final picker = FixturePicker('landscape.png');
    final importer = MediaImporter(
      picker,
      limits: const MediaImportLimits(maxBytes: 1024),
    );
    expect(await _failure(tester, importer), MediaImportError.fileTooLarge);
    expect(picker.privateFiles, isEmpty);
  });

  testWidgets('rejects images above the pixel limit', (tester) async {
    final picker = FixturePicker('landscape.jpg');
    final importer = MediaImporter(
      picker,
      limits: const MediaImportLimits(maxPixels: 5000),
    );
    expect(
      await _failure(tester, importer),
      MediaImportError.dimensionsTooLarge,
    );
  });

  testWidgets('reports picker cancellation as cancelled', (tester) async {
    final picker = FixturePicker(null);
    expect(
      await _failure(tester, MediaImporter(picker)),
      MediaImportError.cancelled,
    );
    expect(picker.discarded, isEmpty);
  });

  testWidgets('passes native access failures through unchanged', (
    tester,
  ) async {
    for (final error in [
      MediaImportError.inaccessible,
      MediaImportError.permissionDenied,
      MediaImportError.insufficientStorage,
      MediaImportError.interrupted,
      MediaImportError.pickerUnavailable,
    ]) {
      final picker = FixturePicker('landscape.jpg', error: error);
      expect(await _failure(tester, MediaImporter(picker)), error);
    }
  });

  testWidgets('a failed import can be retried successfully', (tester) async {
    final picker = FixturePicker('truncated.jpg');
    final importer = MediaImporter(picker);
    expect(await _failure(tester, importer), MediaImportError.corrupted);
    picker.fixture = 'landscape.webp';
    expect(await _failure(tester, importer), isNull);
  });

  testWidgets('never modifies or removes the original source', (tester) async {
    final picker = FixturePicker('orientation_6.jpg');
    final original = File('test/fixtures/media/orientation_6.jpg');
    final before = original.readAsBytesSync();
    final media = await _run(
      tester,
      () => MediaImporter(picker).importImage(MediaSource.photoPicker),
    );
    media.release();
    media.release();
    expect(original.existsSync(), isTrue);
    expect(original.readAsBytesSync(), before);
    expect(picker.discarded, hasLength(1));
  });

  testWidgets('sanitizes provider display names', (tester) async {
    final picker = FixturePicker(
      'landscape.jpg',
      displayName: '../private/\u0000holiday.jpg',
    );
    final media = await _run(
      tester,
      () => MediaImporter(picker).importImage(MediaSource.photoPicker),
    );
    expect(media.source.displayName, 'holiday.jpg');
    media.release();
  });
}
