/// App-wide project state backed by [ProjectStore].
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design/design_document.dart';
import '../product/product_edit.dart';
import '../product/product_mask.dart';
import '../product/product_segmentation.dart';
import '../text_cleaning.dart';
import '../video/video_project.dart';
import '../workspace/edit_state.dart';
import 'project_model.dart';
import 'project_store.dart';

/// Private storage locations for projects and temporary exports.
class ProjectEnvironment {
  const ProjectEnvironment({
    required this.projectsRoot,
    required this.exportsDir,
  });

  /// Project directories. On Android: `noBackupFilesDir/projects`, a sibling of
  /// the session import directory that the launch sweep never touches.
  final Directory projectsRoot;

  /// Encoded exports and share files. On Android: `cacheDir/exports`, the only
  /// directory exposed through the FileProvider.
  final Directory exportsDir;

  static const _channel = MethodChannel('lumora/export');

  /// Android locations from the platform, or a temporary directory elsewhere.
  static Future<ProjectEnvironment> resolve() async {
    try {
      final paths = await _channel.invokeMapMethod<String, String>('paths');
      if (paths != null) {
        return ProjectEnvironment(
          projectsRoot: Directory('${paths['files']}/projects'),
          exportsDir: Directory('${paths['cache']}/exports'),
        );
      }
    } on MissingPluginException {
      // Not Android: fall through to a host directory.
    }
    final host = Directory.systemTemp.createTempSync('lumora_host');
    return ProjectEnvironment(
      projectsRoot: Directory('${host.path}/projects'),
      exportsDir: Directory('${host.path}/exports'),
    );
  }
}

class ProjectLibrary extends ChangeNotifier {
  ProjectLibrary(Future<ProjectEnvironment> environment)
    : _environment = environment;

  ProjectLibrary.withStore(ProjectStore store, {Directory? exportsDir})
    : _environment = Future.value(
        ProjectEnvironment(
          projectsRoot: store.root,
          exportsDir: exportsDir ?? Directory('${store.root.path}/../exports'),
        ),
      ),
      _store = store;

  final Future<ProjectEnvironment> _environment;
  ProjectStore? _store;
  ProjectEnvironment? _resolved;

  List<Project> _projects = const [];
  List<DamagedProject> _damaged = const [];
  Set<String> _missing = const {};
  Set<String> _recoverable = {};
  final Map<String, int> _thumbnailVersions = {};
  bool _loaded = false;
  bool _failed = false;
  bool _disposed = false;

  bool get loaded => _loaded;
  bool get failed => _failed;
  ProjectEnvironment? get environment => _resolved;
  ProjectStore? get store => _store;

  /// Most recently updated first.
  List<Project> get projects => _projects;
  List<DamagedProject> get damaged => _damaged;
  bool hasMissingSource(String id) => _missing.contains(id);

  /// Projects left open when the app last stopped.
  Set<String> get recoverable => _recoverable;

  Project? byId(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> load() async {
    try {
      final env = await _environment;
      _resolved = env;
      final store = _store ??= ProjectStore(env.projectsRoot);
      final scan = await store.loadAll();
      _projects = _sorted(scan.projects);
      _damaged = scan.damaged;
      _missing = scan.missingSource;
      _recoverable = {...scan.editing};
      _failed = false;
    } on Object catch (error) {
      debugPrint(
        'Lumora: project library failed to load: ${error.runtimeType}',
      );
      _failed = true;
    }
    _loaded = true;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static List<Project> _sorted(Iterable<Project> list) => List.unmodifiable(
    [...list]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
  );

  /// Keeps only outlines of Social pages, so the library never holds images.
  void _put(Project project) {
    _projects = _sorted([
      for (final p in _projects)
        if (p.id != project.id) p,
      project.withoutDesign(),
    ]);
    notifyListeners();
  }

  ProjectStore get _required {
    final store = _store;
    if (store == null) throw StateError('Project library is not loaded');
    return store;
  }

  Future<Project> create({
    required File sourceFile,
    required ProjectSource source,
    required String title,
    required EditState edit,
    DesignDocument? design,
    Directory? assets,
    String? id,
  }) async {
    final project = await _required.create(
      sourceFile: sourceFile,
      source: source,
      title: cleanProjectTitle(title),
      edit: edit,
      design: design,
      assets: assets,
      id: id,
    );
    _put(project);
    return project;
  }

  Future<Project> createProduct({
    required File sourceFile,
    required ProjectSource source,
    required String title,
    required ProductEdit edit,
    required MaskDocument mask,
    required MaskInitialization initialization,
  }) async {
    final project = await _required.createProduct(
      sourceFile: sourceFile,
      source: source,
      title: cleanProjectTitle(title),
      edit: edit,
      mask: mask,
      initialization: initialization,
    );
    _put(project);
    return project;
  }

  Future<Project> createVideo({
    required Map<String, File> files,
    required VideoProjectData video,
    required String title,
  }) async {
    final project = await _required.createVideo(
      files: files,
      video: video,
      title: cleanProjectTitle(title),
    );
    _put(project);
    return project;
  }

  Future<void> adoptVideo(String id, String assetId, File workingCopy) =>
      _required.adoptVideo(id, assetId, workingCopy);

  Future<String> adoptBackground(String id, File workingCopy) =>
      _required.adoptBackground(id, workingCopy);

  Future<void> removeUnreferencedBackgrounds(
    String id, {
    required Set<String> keep,
  }) => _required.removeUnreferencedBackgrounds(id, keep: keep);

  Future<Project> save(Project project) async {
    await _required.save(project);
    _put(project);
    return project;
  }

  /// Changes what is on disk at that moment, so a change made from an older
  /// copy never undoes a newer one. Reads the whole manifest.
  Future<Project> update(
    String id,
    Project Function(Project current) change, {
    Project? fallback,
  }) async {
    final project = await _required.update(id, change, fallback: fallback);
    _put(project);
    return project;
  }

  /// Size of the project's images or videos, which a copy needs again.
  Future<int> assetBytes(String id) => _required.assetBytes(id);

  /// The whole project, page included. Throws [FormatException] when the
  /// manifest is damaged or newer.
  Future<Project> openDesign(String id) => _required.read(id);

  Directory pendingAssets() => _required.pendingDir();

  Directory projectDir(String id) => _required.projectDir(id);

  Future<void> removeUnreferencedAssets(
    String id, {
    required Set<String> keep,
  }) => _required.removeUnreferencedAssets(id, keep: keep);

  Future<void> clearPreviews() async => _store?.clearPreviews();

  Future<Project> rename(Project project, String title) =>
      project.studio == ProjectStudio.video
      ? update(project.id, (p) => p.copyWith(title: cleanProjectTitle(title)))
      : save(project.copyWith(title: cleanProjectTitle(title)));

  /// [onCopied] and [cancelled] apply to video projects, whose files can take
  /// a while. Throws [CopyCancelled].
  Future<Project> duplicate(
    Project project,
    String title, {
    void Function(int copied)? onCopied,
    bool Function()? cancelled,
  }) async {
    final copy = await _required.duplicate(
      project,
      cleanProjectTitle(title),
      onCopied: onCopied,
      cancelled: cancelled,
    );
    _put(copy);
    return copy;
  }

  /// Deletes the project directory: its private source copy, manifest, and
  /// thumbnail. Gallery copies and shared files are separate and unaffected.
  Future<void> delete(String id) async {
    await _required.delete(id);
    _projects = List.unmodifiable(_projects.where((p) => p.id != id));
    _damaged = List.unmodifiable(_damaged.where((d) => d.id != id));
    _recoverable.remove(id);
    notifyListeners();
  }

  Future<void> markEditing(String id, {required bool editing}) async {
    await _required.markEditing(id, editing: editing);
    if (!editing && _recoverable.remove(id)) notifyListeners();
  }

  void dismissRecovery(String id) {
    if (_recoverable.remove(id)) notifyListeners();
  }

  File sourceFile(String id) => _required.sourceFile(id);
  File thumbnailFile(String id) => _required.thumbnailFile(id);

  /// Changes whenever a project's thumbnail is rewritten.
  int thumbnailVersion(String id) => _thumbnailVersions[id] ?? 0;

  Future<void> writeThumbnail(String id, Uint8List png) async {
    await _required.writeThumbnail(id, png);
    await FileImage(thumbnailFile(id)).evict();
    _thumbnailVersions[id] = thumbnailVersion(id) + 1;
    notifyListeners();
  }

  Future<ProjectStorageUsage> usage() async =>
      _store == null ? const ProjectStorageUsage() : _store!.usage();
}

/// Trims, collapses whitespace, drops control characters, and caps length.
String cleanProjectTitle(String input) {
  final cleaned = stripUnsafeCharacters(input)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (cleaned.length <= Project.maxTitleLength) return cleaned;
  return cleaned.substring(0, Project.maxTitleLength).trim();
}
