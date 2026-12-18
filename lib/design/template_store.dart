import 'dart:convert';
import 'dart:io';

import '../projects/project_store.dart' show ProjectStore;

/// Favorite and recently used template ids, kept on this device.
class TemplateStore {
  TemplateStore(this.file);
  final File file;
  Set<String> favorites = {};
  List<String> recents = [];

  Future<void> load() async {
    try {
      if (!await file.exists() || await file.length() > 16 * 1024) return;
      final data = jsonDecode(await file.readAsString());
      if (data case {'favorites': List f, 'recents': List r}) {
        favorites = f.whereType<String>().take(100).toSet();
        recents = r.whereType<String>().take(12).toList();
      }
    } on Object {
      // Preferences only: a damaged file starts empty.
    }
  }

  Future<void> toggle(String id) {
    favorites = {...favorites};
    if (!favorites.remove(id)) favorites.add(id);
    return _save();
  }

  Future<void> used(String id) {
    recents = [id, ...recents.where((r) => r != id)].take(12).toList();
    return _save();
  }

  Future<void> _save() async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.${ProjectStore.newId()}.tmp');
    await temp.writeAsString(
      jsonEncode({'favorites': favorites.toList(), 'recents': recents}),
      flush: true,
    );
    await temp.rename(file.path);
  }
}
