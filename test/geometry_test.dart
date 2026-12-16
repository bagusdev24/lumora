import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/workspace/edit_history.dart';
import 'package:lumora/workspace/image_geometry.dart';

const _landscape = Size(200, 100);
const _full = Rect.fromLTRB(0, 0, 1, 1);

Matcher _rectCloseTo(Rect expected) => predicate<Rect>(
  (rect) =>
      (rect.left - expected.left).abs() < 1e-6 &&
      (rect.top - expected.top).abs() < 1e-6 &&
      (rect.right - expected.right).abs() < 1e-6 &&
      (rect.bottom - expected.bottom).abs() < 1e-6,
  'close to $expected',
);

void main() {
  group('rotation and flip', () {
    test('four clockwise rotations return to the identity', () {
      var geometry = ImageGeometry.identity;
      for (var i = 0; i < 4; i++) {
        geometry = geometry.rotateClockwise();
      }
      expect(geometry, ImageGeometry.identity);
      expect(geometry.isIdentity, isTrue);
    });

    test('odd quarter turns swap the frame axes', () {
      final rotated = ImageGeometry.identity.rotateClockwise();
      expect(rotated.frameSize(_landscape), const Size(100, 200));
      expect(rotated.rotateClockwise().frameSize(_landscape), _landscape);
    });

    test('flipping twice restores the state', () {
      final geometry = ImageGeometry.identity
          .flipHorizontally()
          .flipHorizontally();
      expect(geometry, ImageGeometry.identity);
    });

    test('horizontal plus vertical flip equals a half turn', () {
      final flipped = ImageGeometry.identity
          .flipHorizontally()
          .flipVertically();
      final turned = ImageGeometry.identity.rotateClockwise().rotateClockwise();
      expect(flipped, turned);
    });

    test('rotation after a flip follows mirrored order', () {
      // Flip then rotate equals rotating the other way then flipping.
      final a = ImageGeometry.identity.flipHorizontally().rotateClockwise();
      final b = ImageGeometry.identity
          .rotateClockwise()
          .rotateClockwise()
          .rotateClockwise()
          .flipHorizontally();
      expect(a, b);
    });
  });

  group('crop bounds after rotation and flip', () {
    final leftHalf = ImageGeometry.identity.withCrop(
      const Rect.fromLTRB(0, 0, 0.5, 1),
      _landscape,
    );

    test('source region maps normalized crop to oriented pixels', () {
      expect(
        leftHalf.sourceRegion(_landscape),
        _rectCloseTo(const Rect.fromLTWH(0, 0, 100, 100)),
      );
      expect(leftHalf.outputSize(_landscape), const Size(100, 100));
    });

    test('rotating moves the crop with the image', () {
      final rotated = leftHalf.rotateClockwise();
      // The image's left half is at the top after a clockwise turn.
      expect(rotated.crop, _rectCloseTo(const Rect.fromLTRB(0, 0, 1, 0.5)));
      expect(
        rotated.sourceRegion(_landscape),
        _rectCloseTo(const Rect.fromLTWH(0, 0, 100, 100)),
      );
    });

    test('flips mirror the crop and keep the same source pixels', () {
      final flipped = leftHalf.flipHorizontally();
      expect(flipped.crop, _rectCloseTo(const Rect.fromLTRB(0.5, 0, 1, 1)));
      expect(
        flipped.sourceRegion(_landscape),
        _rectCloseTo(const Rect.fromLTWH(0, 0, 100, 100)),
      );
    });

    test('mixed operation sequences never move the cropped source', () {
      final topRight = ImageGeometry.identity.withCrop(
        const Rect.fromLTRB(0.6, 0.1, 0.9, 0.4),
        _landscape,
      );
      final expected = topRight.sourceRegion(_landscape);
      final sequence = topRight
          .rotateClockwise()
          .flipVertically()
          .rotateClockwise()
          .flipHorizontally()
          .rotateClockwise();
      final region = sequence.sourceRegion(_landscape);
      expect(region, _rectCloseTo(expected));
      for (final edge in [
        sequence.crop.left,
        sequence.crop.top,
        sequence.crop.right,
        sequence.crop.bottom,
      ]) {
        expect(edge, inInclusiveRange(0, 1));
      }
    });

    test('crops outside the frame are clamped', () {
      final geometry = ImageGeometry.identity.withCrop(
        const Rect.fromLTRB(-0.5, -1, 2, 0.5),
        _landscape,
      );
      expect(geometry.crop, _rectCloseTo(const Rect.fromLTRB(0, 0, 1, 0.5)));
    });
  });

  group('aspect ratios', () {
    test('lists the supported options in order', () {
      expect(CropAspect.values, [
        CropAspect.original,
        CropAspect.free,
        CropAspect.square,
        CropAspect.portrait4x5,
        CropAspect.portrait3x4,
        CropAspect.story9x16,
        CropAspect.wide16x9,
      ]);
    });

    test('square uses the largest centered square', () {
      final square = ImageGeometry.identity.withAspect(
        CropAspect.square,
        _landscape,
      );
      expect(square.crop, _rectCloseTo(const Rect.fromLTRB(0.25, 0, 0.75, 1)));
      expect(square.outputSize(_landscape), const Size(100, 100));
    });

    test('portrait ratios fit within a landscape frame', () {
      final story = ImageGeometry.identity.withAspect(
        CropAspect.story9x16,
        _landscape,
      );
      final size = story.outputSize(_landscape);
      expect(size.height, closeTo(100, 1e-6));
      expect(size.width / size.height, closeTo(9 / 16, 1e-6));
    });

    test('rotation turns a fixed ratio with the image', () {
      final portrait = ImageGeometry.identity.withAspect(
        CropAspect.portrait4x5,
        _landscape,
      );
      final rotated = portrait.rotateClockwise();
      final size = rotated.outputSize(_landscape);
      expect(size.width / size.height, closeTo(5 / 4, 1e-6));
      expect(rotated.aspectRatio(_landscape), closeTo(5 / 4, 1e-6));
      expect(rotated.aspect, CropAspect.portrait4x5);
    });

    test('original follows the rotated frame', () {
      final original = ImageGeometry.identity.rotateClockwise().withAspect(
        CropAspect.original,
        _landscape,
      );
      expect(original.aspectRatio(_landscape), closeTo(0.5, 1e-6));
      expect(original.crop, _rectCloseTo(_full));
    });

    test('free has no ratio constraint', () {
      expect(ImageGeometry.identity.aspectRatio(_landscape), isNull);
    });
  });

  group('crop interaction', () {
    test('moving keeps the crop inside the frame', () {
      final moved = moveCrop(
        const Rect.fromLTRB(0.2, 0.2, 0.6, 0.6),
        const Offset(0.9, -0.5),
      );
      expect(moved, _rectCloseTo(const Rect.fromLTRB(0.6, 0, 1, 0.4)));
    });

    test('free resizing anchors the opposite corner', () {
      final resized = resizeCrop(
        _full,
        CropHandle.topLeft,
        const Offset(0.3, 0.2),
        frame: _landscape,
      );
      expect(resized, _rectCloseTo(const Rect.fromLTRB(0.3, 0.2, 1, 1)));
    });

    test('ratio-locked resizing preserves the pixel ratio', () {
      final resized = resizeCrop(
        _full,
        CropHandle.bottomRight,
        const Offset(0.5, 0.9),
        frame: _landscape,
        ratio: 1,
      );
      final width = resized.width * _landscape.width;
      final height = resized.height * _landscape.height;
      expect(width / height, closeTo(1, 1e-6));
      expect(resized.left, 0);
      expect(resized.top, 0);
      expect(resized.right, lessThanOrEqualTo(1));
      expect(resized.bottom, lessThanOrEqualTo(1));
    });

    test('resizing never collapses below the minimum size', () {
      final resized = resizeCrop(
        const Rect.fromLTRB(0.2, 0.2, 0.8, 0.8),
        CropHandle.topLeft,
        const Offset(0.95, 0.95),
        frame: _landscape,
      );
      expect(resized.width * _landscape.width, greaterThanOrEqualTo(16 - 1e-6));
      expect(
        resized.height * _landscape.height,
        greaterThanOrEqualTo(16 - 1e-6),
      );
      expect(resized.right, closeTo(0.8, 1e-6));
      expect(resized.bottom, closeTo(0.8, 1e-6));
    });
  });

  group('edit history', () {
    test('starts with nothing to undo or redo', () {
      final history = EditHistory(ImageGeometry.identity);
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isFalse);
      expect(history.current, ImageGeometry.identity);
    });

    test('undoes and redoes sequential operations', () {
      final history = EditHistory(ImageGeometry.identity);
      final one = ImageGeometry.identity.rotateClockwise();
      final two = one.flipHorizontally();
      history.push(one, GeometryOperation.rotate);
      history.push(two, GeometryOperation.flipHorizontal);
      expect(history.undo(), isTrue);
      expect(history.current, one);
      expect(history.undo(), isTrue);
      expect(history.current, ImageGeometry.identity);
      expect(history.undo(), isFalse);
      expect(history.redo(), isTrue);
      expect(history.redo(), isTrue);
      expect(history.current, two);
      expect(history.redo(), isFalse);
      expect(history.undoOperation, GeometryOperation.flipHorizontal);
    });

    test('a new edit after undo clears the redo branch', () {
      final history = EditHistory(ImageGeometry.identity);
      history.push(
        ImageGeometry.identity.rotateClockwise(),
        GeometryOperation.rotate,
      );
      history.undo();
      final flipped = ImageGeometry.identity.flipHorizontally();
      history.push(flipped, GeometryOperation.flipHorizontal);
      expect(history.canRedo, isFalse);
      expect(history.current, flipped);
      history.undo();
      expect(history.current, ImageGeometry.identity);
    });

    test('pushing an unchanged state records nothing', () {
      final history = EditHistory(ImageGeometry.identity);
      expect(
        history.push(ImageGeometry.identity, GeometryOperation.crop),
        isFalse,
      );
      expect(history.canUndo, isFalse);
    });

    test('reset is one undoable entry', () {
      final history = EditHistory(ImageGeometry.identity);
      final edited = ImageGeometry.identity.rotateClockwise().withAspect(
        CropAspect.square,
        _landscape,
      );
      history.push(edited, GeometryOperation.aspect);
      history.push(ImageGeometry.identity, GeometryOperation.reset);
      expect(history.current, ImageGeometry.identity);
      history.undo();
      expect(history.current, edited);
    });

    test('keeps a bounded number of entries', () {
      final history = EditHistory(ImageGeometry.identity, limit: 3);
      var geometry = ImageGeometry.identity;
      for (var i = 0; i < 6; i++) {
        geometry = geometry.flipHorizontally();
        history.push(geometry, GeometryOperation.flipHorizontal);
      }
      var undone = 0;
      while (history.undo()) {
        undone++;
      }
      expect(undone, 3);
    });
  });
}
