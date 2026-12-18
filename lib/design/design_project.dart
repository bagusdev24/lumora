import 'dart:io';

import '../media/media_import.dart';
import '../projects/project_library.dart';
import '../projects/project_model.dart';
import '../workspace/edit_state.dart';
import 'design_document.dart';

/// Publish a new page or update the latest manifest without reverting a
/// concurrent rename or an export record.
Future<Project> saveDesign(
  ProjectLibrary library,
  ImportedMedia media,
  Project? current,
  DesignDocument page,
) async {
  if (current != null) {
    final latest = library.byId(current.id);
    if (latest == null || latest.design == null) {
      throw StateError('Missing design');
    }
    return library.save(
      latest.copyWith(design: page, updatedAt: DateTime.now().toUtc()),
    );
  }
  final source = media.source;
  final project = await library.create(
    sourceFile: File(source.internalPath),
    source: ProjectSource.of(source),
    title: source.displayName ?? 'Lumora',
    edit: EditState.initial,
    design: page,
  );
  media.transferOwnership();
  return project;
}
