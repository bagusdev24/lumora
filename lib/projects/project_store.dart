/// File-based project storage in an application-private directory.
///
/// Layout, under [ProjectStore.root]:
///
/// ```text
/// <32-hex id>/project.json   versioned manifest, replaced atomically
/// <32-hex id>/source.media   project-owned copy of the imported source
/// <32-hex id>/thumbnail.png  processed thumbnail, optional
/// <32-hex id>/editing        marker while a workspace has the project open
/// .staging-<id>/             a project being created; swept on load
/// ```
///
/// Creation assembles a project in a staging directory and publishes it with
/// one directory rename, so a crash never leaves a half-created project.
/// Manifests are written to a temporary file, flushed, and renamed over the
/// previous manifest. Deletion only follows real directories directly inside
/// [root] whose name is a project ID; links are removed, never followed.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../design/design_document.dart';
import '../product/product_edit.dart';
import '../product/product_mask.dart';
import '../product/product_mask_store.dart';
import '../product/product_segmentation.dart';
import '../workspace/edit_state.dart';
import 'project_model.dart';

enum ProjectDamage { unreadable, invalid, newerVersion }

class DamagedProject {
  const DamagedProject(this.id, this.reason);
  final String id;
  final ProjectDamage reason;
}

class ProjectScan {
  const ProjectScan({
    this.projects = const [],
    this.damaged = const [],
    this.missingSource = const {},
    this.editing = const {},
  });

  final List<Project> projects;
  final List<DamagedProject> damaged;

  /// Projects whose source copy is missing. They can be viewed or deleted.
  final Set<String> missingSource;

  /// Projects that were open in a workspace when the app last stopped.
  final Set<String> editing;
}

class ProjectStorageUsage {
  const ProjectStorageUsage({
    this.sources = 0,
    this.thumbnails = 0,
    this.manifests = 0,
  });

  final int sources;
  final int thumbnails;
  final int manifests;

  int get total => sources + thumbnails + manifests;
}

class ProjectStore {
  ProjectStore(this.root);

  final Directory root;

  static const manifestName = 'project.json';
  static const thumbnailName = 'thumbnail.png';
  static const _editingName = 'editing';
  static const _stagingPrefix = '.staging-';

  Directory projectDir(String id) {
    if (!isProjectId(id)) {
      throw ArgumentError.value(id, 'id', 'Not a project ID');
    }
    return Directory('${root.path}/$id');
  }

  File manifestFile(String id) => File('${projectDir(id).path}/$manifestName');
  File sourceFile(String id) =>
      File('${projectDir(id).path}/$projectSourceFile');
  File thumbnailFile(String id) =>
      File('${projectDir(id).path}/$thumbnailName');

  static String newId() {
    final random = math.Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  /// Moves [sourceFile] (an app-owned working copy) into a new project.
  ///
  /// The working copy is renamed, not copied, so no second full-size file is
  /// written. Both live in the same private storage volume.
  Future<Project> create({
    required File sourceFile,
    required ProjectSource source,
    required String title,
    required EditState edit,
    DesignDocument? design,
    DateTime? now,
  }) async {
    final time = (now ?? DateTime.now()).toUtc();
    final project = Project(
      id: newId(),
      title: title,
      createdAt: time,
      updatedAt: time,
      source: source,
      edit: edit,
      design: design,
    );
    await _publish(project, (staging) async {
      await sourceFile.rename('${staging.path}/$projectSourceFile');
    });
    return project;
  }

  /// Creates a Product Studio project. The mask document is written inside
  /// the staging directory, so the published manifest never references a
  /// missing or partial mask.
  Future<Project> createProduct({
    required File sourceFile,
    required ProjectSource source,
    required String title,
    required ProductEdit edit,
    required MaskDocument mask,
    required MaskInitialization initialization,
    DateTime? now,
  }) async {
    final time = (now ?? DateTime.now()).toUtc();
    final maskFile = 'mask-${newId()}.lmsk';
    final project = Project(
      id: newId(),
      title: title,
      createdAt: time,
      updatedAt: time,
      source: source,
      edit: const EditState(),
      product: ProductProjectData(
        edit: edit,
        maskFile: maskFile,
        initialization: initialization,
      ),
    );
    await _publish(project, (staging) async {
      await _writeAtomic(
        File('${staging.path}/$maskFile'),
        ProductMaskStore.encodeDocument(mask),
      );
      await sourceFile.rename('${staging.path}/$projectSourceFile');
    });
    return project;
  }

  /// Moves an app-owned working copy into a project as a new background file
  /// and returns its name. The project directory must be a real directory.
  Future<String> adoptBackground(String id, File workingCopy) async {
    final dir = projectDir(id);
    if (await FileSystemEntity.type(dir.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Project directory is missing');
    }
    final name = 'background-${newId()}.media';
    await workingCopy.rename('${dir.path}/$name');
    return name;
  }

  /// Deletes background files of [id] that [keep] does not name.
  Future<void> removeUnreferencedBackgrounds(
    String id, {
    required Set<String> keep,
  }) async {
    final dir = projectDir(id);
    if (await FileSystemEntity.type(dir.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return;
    }
    await for (final entity in dir.list(followLinks: false)) {
      final name = entity.uri.pathSegments.last;
      if (isBackgroundFileName(name) &&
          !keep.contains(name) &&
          entity is File) {
        await entity.delete();
      }
    }
  }

  /// Copies a project's source, manifest, and product files into a new
  /// project. Each copy owns separate files, so editing one never changes the
  /// other.
  Future<Project> duplicate(Project original, String title) async {
    final time = DateTime.now().toUtc();
    final project = Project(
      id: newId(),
      title: title,
      createdAt: time,
      updatedAt: time,
      source: original.source,
      edit: original.edit,
      product: original.product,
      design: original.design,
    );
    await _publish(project, (staging) async {
      await sourceFile(original.id).copy('${staging.path}/$projectSourceFile');
      for (final name in original.product?.files ?? const <String>{}) {
        final file = File('${projectDir(original.id).path}/$name');
        if (await FileSystemEntity.type(file.path, followLinks: false) ==
            FileSystemEntityType.file) {
          await file.copy('${staging.path}/$name');
        }
      }
      final thumb = thumbnailFile(original.id);
      if (await thumb.exists()) {
        await thumb.copy('${staging.path}/$thumbnailName');
      }
    });
    return project;
  }

  Future<void> _publish(
    Project project,
    Future<void> Function(Directory staging) fill,
  ) async {
    await root.create(recursive: true);
    final staging = Directory('${root.path}/$_stagingPrefix${project.id}');
    await staging.create();
    try {
      await fill(staging);
      await _writeAtomic(
        File('${staging.path}/$manifestName'),
        utf8.encode(jsonEncode(project.toJson())),
      );
      await staging.rename(projectDir(project.id).path);
    } catch (_) {
      if (await staging.exists()) await staging.delete(recursive: true);
      rethrow;
    }
  }

  /// Replaces the manifest atomically.
  Future<void> save(Project project) => _writeAtomic(
    manifestFile(project.id),
    utf8.encode(jsonEncode(project.toJson())),
  );

  Future<void> writeThumbnail(String id, Uint8List png) =>
      _writeAtomic(thumbnailFile(id), png);

  Future<void> markEditing(String id, {required bool editing}) async {
    final marker = File('${projectDir(id).path}/$_editingName');
    if (editing) {
      await marker.writeAsString('', flush: true);
    } else if (await marker.exists()) {
      await marker.delete();
    }
  }

  static Future<void> _writeAtomic(File target, List<int> bytes) async {
    if (await FileSystemEntity.type(target.path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw const FileSystemException('Refusing a linked project file');
    }
    final temp = File('${target.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(target.path);
  }

  /// Reads every project. Damaged manifests are reported, never rewritten.
  /// Abandoned staging directories and temporary manifests are removed.
  Future<ProjectScan> loadAll() async {
    if (!await root.exists()) return const ProjectScan();
    final projects = <Project>[];
    final damaged = <DamagedProject>[];
    final missing = <String>{};
    final editing = <String>{};
    await for (final entity in root.list(followLinks: false)) {
      final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (entity is Directory && name.startsWith(_stagingPrefix)) {
        await entity.delete(recursive: true);
        continue;
      }
      if (entity is! Directory || !isProjectId(name)) continue;
      final leftover = File('${entity.path}/$manifestName.tmp');
      if (await leftover.exists()) await leftover.delete();
      final Object? data;
      try {
        data = jsonDecode(await manifestFile(name).readAsString());
      } on Object {
        damaged.add(DamagedProject(name, ProjectDamage.unreadable));
        continue;
      }
      if (data is Map &&
          data['schemaVersion'] is int &&
          (data['schemaVersion'] as int) > projectSchemaVersion) {
        damaged.add(DamagedProject(name, ProjectDamage.newerVersion));
        continue;
      }
      try {
        final project = Project.fromJson(data);
        if (project.id != name) throw const FormatException('ID mismatch');
        projects.add(project);
      } on FormatException {
        damaged.add(DamagedProject(name, ProjectDamage.invalid));
        continue;
      }
      if (!await sourceFile(name).exists()) missing.add(name);
      if (await File('${entity.path}/$_editingName').exists()) {
        editing.add(name);
      }
    }
    return ProjectScan(
      projects: projects,
      damaged: damaged,
      missingSource: missing,
      editing: editing,
    );
  }

  /// Deletes a project directory. Only real directories directly inside
  /// [root] are removed; a link in their place is unlinked, not followed.
  Future<void> delete(String id) async {
    final dir = projectDir(id);
    final type = await FileSystemEntity.type(dir.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return;
    if (type == FileSystemEntityType.link) {
      await Link(dir.path).delete();
      return;
    }
    if (type != FileSystemEntityType.directory) return;
    final rootPath = await root.resolveSymbolicLinks();
    final parent = await dir.parent.resolveSymbolicLinks();
    if (parent != rootPath) return;
    // Renaming first makes the deletion appear atomic to later scans.
    final doomed = Directory('${root.path}/$_stagingPrefix$id-deleted');
    await dir.rename(doomed.path);
    await doomed.delete(recursive: true);
  }

  Future<ProjectStorageUsage> usage() async {
    var sources = 0, thumbnails = 0, manifests = 0;
    if (!await root.exists()) return const ProjectStorageUsage();
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) continue;
      await for (final file in entity.list(followLinks: false)) {
        if (file is! File) continue;
        final size = await file.length();
        final name = file.uri.pathSegments.last;
        if (name == projectSourceFile) {
          sources += size;
        } else if (name == thumbnailName) {
          thumbnails += size;
        } else {
          manifests += size;
        }
      }
    }
    return ProjectStorageUsage(
      sources: sources,
      thumbnails: thumbnails,
      manifests: manifests,
    );
  }
}
