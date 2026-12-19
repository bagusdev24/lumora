import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/projects/project_library.dart';

/// Private project and export directories in a fresh temporary folder,
/// deleted after the test.
class TempProjects {
  TempProjects() : root = Directory.systemTemp.createTempSync('lumora_test') {
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
  }

  final Directory root;

  Directory get projectsRoot => Directory('${root.path}/projects');
  Directory get exportsDir => Directory('${root.path}/exports');

  Future<ProjectEnvironment> environment() async =>
      ProjectEnvironment(projectsRoot: projectsRoot, exportsDir: exportsDir);

  /// Project directories currently on disk.
  List<String> get projectIds => projectsRoot.existsSync()
      ? [
          for (final e in projectsRoot.listSync())
            if (e is Directory &&
                !e.uri.pathSegments
                    .where((s) => s.isNotEmpty)
                    .last
                    .startsWith('.'))
              e.uri.pathSegments.where((s) => s.isNotEmpty).last,
        ]
      : const [];
}

/// Lets real file IO finish, then settles the UI.
Future<void> settleIO(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
  expect(until, findsWidgets);
}
