/// File-based project storage in an application-private directory.
///
/// Layout, under [ProjectStore.root]:
///
/// ```text
/// <32-hex id>/project.json   versioned manifest, replaced atomically
/// <32-hex id>/source.media   project-owned copy of the imported source
/// <32-hex id>/thumbnail.png  processed thumbnail, optional
/// <32-hex id>/editing        marker while a workspace has the project open
/// <32-hex id>/assets/        Social layer images (schema 5) or imported
///                            videos (schema 6), original bytes
/// <32-hex id>/previews/      smaller copies or video frames, regenerable
/// .staging-<id>/             a project being created; swept on load
/// .pending-<id>/             images of a Social design not saved yet; swept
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

import 'package:meta/meta.dart' show visibleForTesting;

import '../design/design_asset.dart' show isAssetRef;
import '../design/design_document.dart';
import '../product/product_edit.dart';
import '../product/product_mask.dart';
import '../product/product_mask_store.dart';
import '../product/product_segmentation.dart';
import '../video/video_project.dart';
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
    this.assets = 0,
    this.previews = 0,
  });

  final int sources;
  final int thumbnails;
  final int manifests;

  /// Social layer images and videos. Originals: never removed by cleanup.
  final int assets;

  /// Derived previews and video frames. Safe to clear; rebuilt when needed.
  final int previews;

  int get total => sources + thumbnails + manifests + assets + previews;
}

/// Copying a project was stopped. Nothing of the copy is left.
class CopyCancelled implements Exception {
  const CopyCancelled();
}

class ProjectStore {
  ProjectStore(this.root);

  final Directory root;

  static const manifestName = 'project.json';
  static const thumbnailName = 'thumbnail.png';
  static const _editingName = 'editing';
  static const _stagingPrefix = '.staging-';
  static const _pendingPrefix = '.pending-';
  static const _assets = 'assets', _previews = 'previews';

  /// Test seam: the next publish fails after its files were moved in.
  @visibleForTesting
  static bool failNextPublish = false;

  /// One manifest writer per project at a time.
  final _queues = <String, Future<void>>{};

  Future<T> _serial<T>(String id, Future<T> Function() task) {
    final previous = _queues[id] ?? Future.value();
    final result = previous.then((_) => task());
    final done = result.then<void>((_) {}, onError: (_) {});
    _queues[id] = done;
    done.whenComplete(() {
      if (identical(_queues[id], done)) _queues.remove(id);
    });
    return result;
  }

  /// A fresh directory for images of a design that has no project yet.
  Directory pendingDir() => Directory('${root.path}/$_pendingPrefix${newId()}');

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
    Directory? assets,
    DateTime? now,

    /// A reserved id, so an interrupted caller can later find the project.
    /// Refused when a project directory with this id already exists.
    String? id,
  }) async {
    final time = (now ?? DateTime.now()).toUtc();
    if (id != null && await projectDir(id).exists()) {
      throw StateError('Project id in use');
    }
    final project = Project(
      id: id ?? newId(),
      title: title,
      createdAt: time,
      updatedAt: time,
      source: source,
      edit: edit,
      design: design,
    );
    // Checked before anything moves, so a refusal leaves every file in place.
    if (design != null) await _requireAssets(assets ?? root, design);
    final moved = <String>[];
    await _publish(
      project,
      (staging) async {
        await sourceFile.rename('${staging.path}/$projectSourceFile');
        // Pending images move with the design, including ones only undo uses.
        if (assets != null) {
          for (final folder in [_assets, _previews]) {
            final from = Directory('${assets.path}/$folder');
            if (await FileSystemEntity.type(from.path, followLinks: false) ==
                FileSystemEntityType.directory) {
              await from.rename('${staging.path}/$folder');
              moved.add(folder);
            }
          }
        }
      },
      // A failed publish must not take the only copies of the images with it.
      restore: (staging) async {
        if (assets == null) return;
        for (final folder in moved) {
          await assets.create(recursive: true);
          await Directory('${staging.path}/$folder')
              .rename('${assets.path}/$folder');
        }
        final source = File('${staging.path}/$projectSourceFile');
        if (await source.exists()) await source.rename(sourceFile.path);
      },
    );
    if (assets != null) {
      try {
        await assets.delete();
      } on FileSystemException {
        // Not empty or already gone: swept at the next launch.
      }
    }
    return project;
  }

  /// A manifest is never published naming an image file that is not there.
  static Future<void> _requireAssets(Directory dir, DesignDocument page) async {
    for (final ref in page.assets.where(isAssetRef)) {
      final file = '${dir.path}/$_assets/$ref';
      if (await FileSystemEntity.type(file, followLinks: false) !=
          FileSystemEntityType.file) {
        throw const FileSystemException('Missing design asset');
      }
    }
  }

  /// Moves imported videos into a new project. [files] maps asset ids to
  /// app-owned working copies; after a failure they are back where they were.
  Future<Project> createVideo({
    required Map<String, File> files,
    required VideoProjectData video,
    required String title,
    DateTime? now,
  }) async {
    final time = (now ?? DateTime.now()).toUtc();
    final project = Project.video(
      id: newId(),
      title: title,
      createdAt: time,
      updatedAt: time,
      video: video,
    );
    final moved = <(String, File)>[];
    await _publish(
      project,
      (staging) async {
        await Directory('${staging.path}/$_assets').create();
        for (final asset in video.assets) {
          final file = files[asset.id];
          if (file == null) throw const FileSystemException('Missing video');
          final target = '${staging.path}/$_assets/${asset.fileName}';
          await file.rename(target);
          moved.add((target, file));
        }
      },
      restore: (staging) async {
        for (final (from, to) in moved) {
          await File(from).rename(to.path);
        }
      },
    );
    return project;
  }

  /// Moves an imported video into an existing project.
  Future<void> adoptVideo(String id, String assetId, File workingCopy) async {
    if (!isProjectId(assetId)) throw ArgumentError.value(assetId, 'assetId');
    final dir = Directory('${projectDir(id).path}/$_assets');
    if (await FileSystemEntity.type(dir.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Project directory is missing');
    }
    await workingCopy.rename('${dir.path}/$assetId.media');
  }

  static Future<bool> _hasFiles(Directory dir, Iterable<String> names) async {
    for (final name in names) {
      if (await FileSystemEntity.type(
            '${dir.path}/$_assets/$name',
            followLinks: false,
          ) !=
          FileSystemEntityType.file) {
        return false;
      }
    }
    return true;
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
  Future<Project> duplicate(
    Project original,
    String title, {
    void Function(int copied)? onCopied,
    bool Function()? cancelled,
  }) async {
    if (original.studio == ProjectStudio.social && original.design == null) {
      return duplicate(await read(original.id), title);
    }
    final time = DateTime.now().toUtc();
    if (original.video case final video?) {
      final copy = Project.video(
        id: newId(),
        title: title,
        createdAt: time,
        updatedAt: time,
        video: video,
      );
      final from = projectDir(original.id);
      await _publish(copy, (staging) async {
        if (!await _hasFiles(from, video.files)) {
          throw const FileSystemException('Missing video');
        }
        await Directory('${staging.path}/$_assets').create();
        var copied = 0;
        for (final name in video.files) {
          await _copyLarge(
            File('${from.path}/$_assets/$name'),
            File('${staging.path}/$_assets/$name'),
            (bytes) => onCopied?.call(copied += bytes),
            cancelled ?? () => false,
          );
        }
        final thumb = thumbnailFile(original.id);
        if (await thumb.exists()) {
          await thumb.copy('${staging.path}/$thumbnailName');
        }
      });
      return copy;
    }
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
      // Each copy owns its images; previews are rebuilt on open.
      final refs = original.design?.assets.where(isAssetRef) ?? const [];
      if (refs.isNotEmpty) {
        await Directory('${staging.path}/$_assets').create();
      }
      for (final ref in refs.toSet()) {
        final file = File('${projectDir(original.id).path}/$_assets/$ref');
        if (await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file) {
          throw const FileSystemException('Missing design asset');
        }
        await file.copy('${staging.path}/$_assets/$ref');
      }
    });
    return project.withoutDesign();
  }

  /// Copies in small pieces, so it can report and stop at any point.
  static Future<void> _copyLarge(
    File from,
    File to,
    void Function(int bytes) onBytes,
    bool Function() cancelled,
  ) async {
    final input = await from.open();
    try {
      final output = await to.open(mode: FileMode.writeOnly);
      try {
        final buffer = Uint8List(1024 * 1024);
        while (true) {
          if (cancelled()) throw const CopyCancelled();
          final read = await input.readInto(buffer);
          if (read == 0) break;
          await output.writeFrom(buffer, 0, read);
          onBytes(read);
        }
        await output.flush();
      } finally {
        await output.close();
      }
    } finally {
      await input.close();
    }
  }

  Future<int> assetBytes(String id) async {
    final dir = Directory('${projectDir(id).path}/$_assets');
    if (!await dir.exists()) return 0;
    var bytes = 0;
    await for (final file in dir.list(followLinks: false)) {
      if (file is File) bytes += await file.length();
    }
    return bytes;
  }

  Future<void> _publish(
    Project project,
    Future<void> Function(Directory staging) fill, {
    Future<void> Function(Directory staging)? restore,
  }) async {
    await root.create(recursive: true);
    final staging = Directory('${root.path}/$_stagingPrefix${project.id}');
    await staging.create();
    try {
      await fill(staging);
      if (failNextPublish) {
        failNextPublish = false;
        throw const FileSystemException('Simulated publish failure');
      }
      await _writeAtomic(
        File('${staging.path}/$manifestName'),
        utf8.encode(jsonEncode(project.toJson())),
      );
      await staging.rename(projectDir(project.id).path);
    } catch (_) {
      if (restore != null) {
        try {
          await restore(staging);
        } on Object {
          // Keep the staging folder: it still holds the images.
          rethrow;
        }
      }
      if (await staging.exists()) await staging.delete(recursive: true);
      rethrow;
    }
  }

  /// Replaces the manifest atomically. For a Social project whose page is not
  /// loaded, only title, dates and export records change on disk; the stored
  /// page, images and schema stay exactly as they are.
  Future<void> save(Project project) =>
      _serial(project.id, () => _write(project));

  /// Changes the manifest as it is on disk, after every write already on its
  /// way. [fallback] stands in for one that cannot be read.
  Future<Project> update(
    String id,
    Project Function(Project current) change, {
    Project? fallback,
  }) => _serial(id, () async {
    Project current;
    try {
      current = await read(id);
    } on Exception {
      if (fallback == null) rethrow;
      current = fallback;
    }
    final next = change(current);
    await _write(next);
    return next;
  });

  Future<void> _write(Project project) async {
    if (project.studio == ProjectStudio.social && project.design == null) {
      final file = manifestFile(project.id);
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, Object?> || json['id'] != project.id) {
        throw const FormatException('Manifest changed');
      }
      final light = project.toJsonWithoutDesign();
      for (final key in ['title', 'updatedAt', 'exports']) {
        json[key] = light[key];
      }
      await _writeAtomic(file, utf8.encode(jsonEncode(json)));
      return;
    }
    if (project.design case final page?) {
      await _requireAssets(projectDir(project.id), page);
    }
    if (project.video case final video?
        when !await _hasFiles(projectDir(project.id), video.files)) {
      throw const FileSystemException('Missing video');
    }
    await _writeAtomic(
      manifestFile(project.id),
      utf8.encode(jsonEncode(project.toJson())),
    );
  }

  /// Reads one whole project, embedded images included. Throws
  /// [FormatException] for damaged or newer manifests.
  Future<Project> read(String id) async {
    final data = jsonDecode(await manifestFile(id).readAsString());
    if (data is Map &&
        data['schemaVersion'] is int &&
        (data['schemaVersion'] as int) > projectSchemaVersion) {
      throw const FormatException('Newer project');
    }
    final project = Project.fromJson(data);
    if (project.id != id) throw const FormatException('ID mismatch');
    return project;
  }

  /// `<image>.png` for Social, `<video>-<milliseconds>.jpg` for frames.
  static final _preview = RegExp(r'^[0-9a-f]{32}(\.png|-\d+\.jpg)$');

  /// Removes asset and preview files of [id] that [keep] does not name.
  Future<void> removeUnreferencedAssets(
    String id, {
    required Set<String> keep,
  }) async {
    for (final folder in [_assets, _previews]) {
      final dir = Directory('${projectDir(id).path}/$folder');
      if (await FileSystemEntity.type(dir.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        continue;
      }
      final ids = {for (final k in keep) k.substring(0, 32)};
      await for (final entity in dir.list(followLinks: false)) {
        final name = entity.uri.pathSegments.last;
        final kept = folder == _assets
            ? keep.contains(name)
            : _preview.hasMatch(name) && ids.contains(name.substring(0, 32));
        if (!kept && entity is File) await entity.delete();
      }
    }
  }

  /// Deletes every derived preview. Original images are untouched.
  Future<void> clearPreviews() async {
    if (!await root.exists()) return;
    await for (final entity in root.list(followLinks: false)) {
      final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (entity is! Directory || !isProjectId(name)) continue;
      final dir = Directory('${entity.path}/$_previews');
      if (await FileSystemEntity.type(dir.path, followLinks: false) ==
          FileSystemEntityType.directory) {
        await dir.delete(recursive: true);
      }
    }
  }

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
      if (entity is Directory &&
          (name.startsWith(_stagingPrefix) ||
              name.startsWith(_pendingPrefix))) {
        await entity.delete(recursive: true);
        continue;
      }
      if (entity is! Directory || !isProjectId(name)) continue;
      final leftover = File('${entity.path}/$manifestName.tmp');
      if (await leftover.exists()) await leftover.delete();
      final Object? data;
      var video = const <String>{};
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
        // The library keeps outlines only; pages load when a project opens.
        final project = Project.fromJson(data, outlineOnly: true);
        if (project.id != name) throw const FormatException('ID mismatch');
        projects.add(project);
        video = project.video?.files ?? const {};
      } on FormatException {
        damaged.add(DamagedProject(name, ProjectDamage.invalid));
        continue;
      }
      final present = video.isEmpty
          ? await sourceFile(name).exists()
          : await _hasFiles(entity, video);
      if (!present) missing.add(name);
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
    var sources = 0, thumbnails = 0, manifests = 0, assets = 0, previews = 0;
    if (!await root.exists()) return const ProjectStorageUsage();
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) continue;
      await for (final file in entity.list(followLinks: false)) {
        if (file is Directory) {
          final name = file.uri.pathSegments.where((s) => s.isNotEmpty).last;
          if (name != _assets && name != _previews) continue;
          await for (final f in file.list(followLinks: false)) {
            if (f is! File) continue;
            if (name == _assets) {
              assets += await f.length();
            } else {
              previews += await f.length();
            }
          }
          continue;
        }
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
      assets: assets,
      previews: previews,
    );
  }
}
