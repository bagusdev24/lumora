import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';
import 'package:lumora/workspace/image_geometry.dart';

final _look = AppliedLook(
  id: 'custom:0123456789abcdef0123456789abcdef',
  adjustments: Adjustments.neutral
      .withValue(Adjustment.exposure, 0.5)
      .withValue(Adjustment.vignette, -20),
  intensity: 0.6,
);

final _edit = EditState(
  geometry: ImageGeometry.identity
      .rotateClockwise()
      .flipHorizontally()
      .withCrop(const Rect.fromLTRB(0.1, 0.2, 0.9, 0.8), const Size(120, 80)),
  look: _look,
  manual: Adjustments.neutral.withValue(Adjustment.contrast, 15),
);

const _info = ProjectSource(
  format: ImageFormat.jpeg,
  byteSize: 5,
  width: 120,
  height: 80,
  exifOrientation: 6,
);

void main() {
  late Directory root;
  late ProjectStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('lumora_projects');
    store = ProjectStore(Directory('${root.path}/projects'));
  });
  tearDown(() => root.deleteSync(recursive: true));

  File sessionCopy([String bytes = 'image']) =>
      File('${root.path}/session.media')..writeAsStringSync(bytes);

  test(
    'creating a project moves the working copy and restores exactly',
    () async {
      final copy = sessionCopy();
      final project = await store.create(
        sourceFile: copy,
        source: _info,
        title: 'Glacier',
        edit: _edit,
        now: DateTime.utc(2026, 12, 15, 9),
      );

      expect(project.id, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(copy.existsSync(), isFalse, reason: 'ownership moved, no copy');
      expect(store.sourceFile(project.id).readAsStringSync(), 'image');

      final scan = await ProjectStore(store.root).loadAll();
      final restored = scan.projects.single;
      expect(restored.id, project.id);
      expect(restored.title, 'Glacier');
      expect(restored.edit, _edit);
      expect(restored.edit.look!.adjustments, _look.adjustments);
      expect(restored.source.exifOrientation, 6);
      expect(restored.createdAt, DateTime.utc(2026, 12, 15, 9));
      expect(scan.damaged, isEmpty);
    },
  );

  test('preset snapshots survive deleted or changed presets', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Look',
      edit: _edit,
    );
    final manifest = jsonDecode(
      store.manifestFile(project.id).readAsStringSync(),
    ) as Map<String, Object?>;
    final look = (manifest['edit']! as Map)['look']! as Map;
    // The executable values are stored, not only the mutable preset ID.
    expect(look['adjustments'], {'exposure': 0.5, 'vignette': -20.0});
    expect(look['intensity'], 0.6);
    expect(manifest['recipeVersion'], 1);
  });

  test('saving is atomic and leaves no temporary file', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'One',
      edit: EditState.initial,
    );
    final updated = project.copyWith(
      edit: _edit,
      updatedAt: DateTime.utc(2027),
    );
    await store.save(updated);
    final files = store
        .projectDir(project.id)
        .listSync()
        .map((e) => e.uri.pathSegments.last);
    expect(
      files,
      isNot(contains(predicate<String>((n) => n.endsWith('.tmp')))),
    );
    final scan = await store.loadAll();
    expect(scan.projects.single.edit, _edit);
  });

  test('an interrupted manifest write keeps the previous version', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Stable',
      edit: _edit,
    );
    // Simulates a crash after writing the temporary file but before rename.
    File('${store.projectDir(project.id).path}/project.json.tmp')
        .writeAsStringSync('{"schemaVersion": 1, "trunc');
    final scan = await store.loadAll();
    expect(scan.projects.single.title, 'Stable');
    expect(scan.damaged, isEmpty);
  });

  test('corrupted manifests are reported and never overwritten', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Broken',
      edit: _edit,
    );
    final manifest = store.manifestFile(project.id)
      ..writeAsStringSync('{not json');
    final scan = await store.loadAll();
    expect(scan.projects, isEmpty);
    expect(scan.damaged.single.id, project.id);
    expect(manifest.readAsStringSync(), '{not json');
    expect(store.sourceFile(project.id).existsSync(), isTrue);
  });

  test('manifests from a newer schema are read-only', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Future',
      edit: _edit,
    );
    final file = store.manifestFile(project.id);
    final data = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    data['schemaVersion'] = 99;
    file.writeAsStringSync(jsonEncode(data));
    final scan = await store.loadAll();
    expect(scan.projects, isEmpty);
    expect(scan.damaged.single.reason, ProjectDamage.newerVersion);
  });

  test('invalid values are rejected by the schema', () {
    final valid = Project(
      id: '0123456789abcdef0123456789abcdef',
      title: 'Valid',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      source: _info,
      edit: _edit,
    ).toJson();
    expect(Project.fromJson(valid).edit, _edit);
    for (final mutate in <void Function(Map<String, Object?>)>[
      (m) => m['id'] = '../escape',
      (m) => m['title'] = '',
      (m) => (m['source']! as Map)['width'] = -1,
      (m) => (m['source']! as Map)['file'] = '../../etc/passwd',
      (m) => ((m['edit']! as Map)['geometry']! as Map)['quarterTurns'] = 7,
      (m) => ((m['edit']! as Map)['look']! as Map)['intensity'] = 3,
      (m) => (m['edit']! as Map)['manual'] = {'exposure': 99},
    ]) {
      final copy = jsonDecode(jsonEncode(valid)) as Map<String, Object?>;
      mutate(copy);
      expect(() => Project.fromJson(copy), throwsFormatException);
    }
  });

  test('a missing source is reported without losing the project', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Lost',
      edit: _edit,
    );
    store.sourceFile(project.id).deleteSync();
    final scan = await store.loadAll();
    expect(scan.projects.single.id, project.id);
    expect(scan.missingSource, {project.id});
  });

  test('rename, duplicate, and delete keep ownership boundaries', () async {
    final outside = File('${root.path}/gallery_original.jpg')
      ..writeAsStringSync('original');
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Base',
      edit: _edit,
    );
    await store.save(project.copyWith(title: 'Renamed'));
    final copy = await store.duplicate(
      project.copyWith(title: 'Renamed'),
      'Renamed copy',
    );
    expect(copy.id, isNot(project.id));
    expect(store.sourceFile(copy.id).readAsStringSync(), 'image');

    await store.delete(project.id);
    final scan = await store.loadAll();
    expect(scan.projects.map((p) => p.title), ['Renamed copy']);
    expect(store.sourceFile(copy.id).existsSync(), isTrue);
    expect(outside.readAsStringSync(), 'original');
  });

  test('delete refuses paths outside the project root', () async {
    expect(() => store.delete('../outside'), throwsArgumentError);
    final link = Link('${store.root.path}/0123456789abcdef0123456789abcdef');
    store.root.createSync(recursive: true);
    final target = Directory('${root.path}/target')..createSync();
    File('${target.path}/keep.txt').writeAsStringSync('keep');
    link.createSync(target.path);
    await store.delete('0123456789abcdef0123456789abcdef');
    expect(File('${target.path}/keep.txt').existsSync(), isTrue);
  });

  test(
    'interrupted project creation is swept, finished projects are not',
    () async {
      final project = await store.create(
        sourceFile: sessionCopy(),
        source: _info,
        title: 'Keep',
        edit: _edit,
      );
      final staging = Directory('${store.root.path}/.staging-abc')
        ..createSync();
      File('${staging.path}/source.media').writeAsStringSync('partial');
      final scan = await store.loadAll();
      expect(staging.existsSync(), isFalse);
      expect(scan.projects.single.id, project.id);
    },
  );

  test('editing markers identify drafts to recover', () async {
    final project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'Draft',
      edit: _edit,
    );
    await store.markEditing(project.id, editing: true);
    expect((await store.loadAll()).editing, {project.id});
    await store.markEditing(project.id, editing: false);
    expect((await store.loadAll()).editing, isEmpty);
  });

  test('export records are bounded and persisted', () async {
    var project = await store.create(
      sourceFile: sessionCopy(),
      source: _info,
      title: 'History',
      edit: _edit,
    );
    for (var i = 0; i < Project.maxExportRecords + 5; i++) {
      project = project.withExport(
        ExportRecord(
          at: DateTime.utc(2026, 1, 1, 0, i),
          format: ExportFormat.png,
          width: 100 + i,
          height: 50,
          byteSize: 1000,
        ),
      );
    }
    await store.save(project);
    final restored = (await store.loadAll()).projects.single;
    expect(restored.exports, hasLength(Project.maxExportRecords));
    expect(restored.exports.first.width, 100 + Project.maxExportRecords + 4);
    expect(restored.lastExportedAt, DateTime.utc(2026, 1, 1, 0, 24));
  });

  test('storage usage separates sources, thumbnails, and manifests', () async {
    final project = await store.create(
      sourceFile: sessionCopy('12345'),
      source: _info,
      title: 'Usage',
      edit: _edit,
    );
    await store.writeThumbnail(project.id, Uint8List.fromList([1, 2, 3]));
    final usage = await store.usage();
    expect(usage.sources, 5);
    expect(usage.thumbnails, 3);
    expect(usage.manifests, greaterThan(0));
  });
}
