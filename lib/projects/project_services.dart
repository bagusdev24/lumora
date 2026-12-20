/// Makes the project library and export platform available to the UI.
library;

import 'package:material_ui/material_ui.dart';

import '../export/export_platform.dart';
import '../video/video_platform.dart';
import 'project_library.dart';

class ProjectServices extends InheritedNotifier<ProjectLibrary> {
  const ProjectServices({
    super.key,
    required ProjectLibrary library,
    required this.platform,
    required this.projectsRequests,
    this.video = const AndroidVideoPlatform(),
    required super.child,
  }) : super(notifier: library);

  final ExportPlatform platform;
  final VideoPlatform video;

  /// Incremented when a screen asks the shell to show the Projects tab.
  final ValueNotifier<int> projectsRequests;

  /// The library, rebuilding [context] when it changes.
  static ProjectLibrary? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProjectServices>()?.notifier;

  static ProjectLibrary of(BuildContext context) => maybeOf(context)!;

  /// The services without a rebuild dependency, for callbacks and initState.
  static ProjectServices? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ProjectServices>();

  /// Returns to the shell root and shows the Projects tab.
  static void showProjects(BuildContext context) {
    final services = read(context);
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    if (services != null) services.projectsRequests.value++;
  }
}
