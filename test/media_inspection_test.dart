import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_inspection.dart';
import 'package:lumora/media/media_model.dart';

Uint8List _fixture(String name) =>
    File('test/fixtures/media/$name').readAsBytesSync();

void main() {
  group('format detection uses content, not names', () {
    test('recognizes JPEG, PNG, and WebP signatures', () {
      expect(sniffImageFormat(_fixture('landscape.jpg')), ImageFormat.jpeg);
      expect(sniffImageFormat(_fixture('landscape.png')), ImageFormat.png);
      expect(sniffImageFormat(_fixture('landscape.webp')), ImageFormat.webp);
    });

    test('rejects text with an image extension, HEIC, and GIF', () {
      expect(sniffImageFormat(_fixture('not_an_image.jpg')), isNull);
      expect(sniffImageFormat(_fixture('landscape.heic')), isNull);
      expect(sniffImageFormat(_fixture('landscape.gif')), isNull);
      expect(sniffImageFormat(Uint8List(0)), isNull);
    });

    test('identifies recognized but unsupported containers', () {
      expect(describeUnsupportedContainer(_fixture('landscape.heic')), 'HEIF');
      expect(describeUnsupportedContainer(_fixture('landscape.gif')), 'GIF');
      expect(
        describeUnsupportedContainer(_fixture('not_an_image.jpg')),
        isNull,
      );
    });
  });

  group('EXIF orientation', () {
    test('reads orientation 6 from a JPEG APP1 segment', () {
      expect(readExifOrientation(_fixture('orientation_6.jpg')), 6);
    });

    test('returns null when no orientation is stored', () {
      expect(readExifOrientation(_fixture('landscape.png')), isNull);
      expect(readExifOrientation(_fixture('not_an_image.jpg')), isNull);
    });

    test('ignores malformed and out-of-range metadata safely', () {
      final bytes = _fixture('orientation_6.jpg');
      // Corrupt the TIFF byte-order marker.
      final badOrder = Uint8List.fromList(bytes)..[12] = 0x00;
      expect(readExifOrientation(badOrder), isNull);
      // Orientation value 42 is invalid.
      final badValue = Uint8List.fromList(bytes)..[31] = 42;
      expect(readExifOrientation(badValue), isNull);
      // A segment length that runs past the end of the buffer.
      final truncated = Uint8List.fromList(bytes.sublist(0, 20));
      expect(readExifOrientation(truncated), isNull);
    });

    test('orientations 5 to 8 swap the display axes', () {
      for (final value in [1, 2, 3, 4]) {
        expect(orientationSwapsAxes(value), isFalse);
      }
      for (final value in [5, 6, 7, 8]) {
        expect(orientationSwapsAxes(value), isTrue);
      }
    });
  });

  group('structural completeness', () {
    test('accepts complete fixtures', () {
      expect(
        isStructurallyComplete(_fixture('landscape.jpg'), ImageFormat.jpeg),
        isTrue,
      );
      expect(
        isStructurallyComplete(_fixture('landscape.png'), ImageFormat.png),
        isTrue,
      );
      expect(
        isStructurallyComplete(_fixture('landscape.webp'), ImageFormat.webp),
        isTrue,
      );
    });

    test('rejects truncated JPEG, PNG, and WebP data', () {
      expect(
        isStructurallyComplete(_fixture('truncated.jpg'), ImageFormat.jpeg),
        isFalse,
      );
      final png = _fixture('landscape.png');
      expect(
        isStructurallyComplete(
          png.sublist(0, png.length - 20),
          ImageFormat.png,
        ),
        isFalse,
      );
      final webp = _fixture('landscape.webp');
      expect(
        isStructurallyComplete(
          webp.sublist(0, webp.length - 10),
          ImageFormat.webp,
        ),
        isFalse,
      );
    });
  });

  group('display names', () {
    test('strips paths and control characters and bounds length', () {
      expect(sanitizeDisplayName('../../etc/passwd'), 'passwd');
      expect(sanitizeDisplayName('a\u0000b\nc.jpg'), 'abc.jpg');
      expect(sanitizeDisplayName('   '), isNull);
      expect(sanitizeDisplayName(null), isNull);
      final long = sanitizeDisplayName('${'x' * 400}.jpg')!;
      expect(long.length, lessThanOrEqualTo(120));
      expect(long.endsWith('.jpg'), isTrue);
    });
  });
}
