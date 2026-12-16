import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/presets/custom_presets.dart';
import 'package:lumora/processing/adjustments.dart';

class _MemoryStore {
  final data = <String, String>{};
  var failWrites = false;

  CustomPresetStore get store => CustomPresetStore(
    read: (key) async => data[key],
    write: (key, value) async {
      if (failWrites) throw StateError('disk full');
      data[key] = value;
    },
  );
}

final _look = Adjustments.neutral
    .withValue(Adjustment.exposure, 0.4)
    .withValue(Adjustment.vibrance, 20);

void main() {
  test('creates, persists, and reloads presets after restart', () async {
    final memory = _MemoryStore();
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    final created = await library.create('  Morning   light ', _look);
    expect(created, isNotNull);
    expect(created!.name, 'Morning light');
    expect(created.id, matches(RegExp(r'^[0-9a-f]{32}$')));

    final restarted = CustomPresetLibrary(memory.store);
    await restarted.load();
    expect(restarted.presets.single.id, created.id);
    expect(restarted.presets.single.adjustments, _look);
    expect(restarted.presets.single.name, 'Morning light');
  });

  test('persisted data holds only the preset, never media details', () async {
    final memory = _MemoryStore();
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    await library.create('Clean', _look);
    final stored = jsonDecode(memory.data[CustomPresetStore.key]!) as Map;
    final preset = (stored['presets'] as List).single as Map;
    expect(preset.keys.toSet(), {'id', 'name', 'created', 'adjustments'});
  });

  test('duplicate names get a predictable suffix', () async {
    final library = CustomPresetLibrary(_MemoryStore().store);
    await library.load();
    await library.create('Warm', _look);
    final second = await library.create('warm', _look);
    final third = await library.create('Warm', _look);
    expect(second!.name, 'warm 2');
    expect(third!.name, 'Warm 3');
  });

  test('rename, duplicate, and delete update the saved list', () async {
    final memory = _MemoryStore();
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    final a = (await library.create('Alpha', _look))!;
    expect(await library.rename(a.id, 'Beta'), isTrue);
    final copy = await library.duplicate(a.id);
    expect(copy!.name, 'Beta 2');
    expect(copy.id, isNot(a.id));
    expect(await library.delete(a.id), isTrue);

    final reloaded = CustomPresetLibrary(memory.store);
    await reloaded.load();
    expect(reloaded.presets.map((p) => p.name), ['Beta 2']);
  });

  test('invalid names are refused', () async {
    final library = CustomPresetLibrary(_MemoryStore().store);
    await library.load();
    expect(await library.create('   ', _look), isNull);
    expect(await library.create('\u202Eevil\u0000', _look), isNotNull);
    expect(library.presets.single.name, 'evil');
    final long = await library.create('x' * 200, _look);
    expect(long!.name.length, CustomPresetLibrary.maxNameLength);
  });

  test('neutral adjustments cannot be saved', () async {
    final library = CustomPresetLibrary(_MemoryStore().store);
    await library.load();
    expect(await library.create('Nothing', Adjustments.neutral), isNull);
  });

  test('corrupted entries are skipped and the original is backed up', () async {
    final memory = _MemoryStore();
    memory.data[CustomPresetStore.key] = jsonEncode({
      'version': 1,
      'presets': [
        {
          'id': 'a' * 32,
          'name': 'Kept',
          'created': '2026-12-15T00:00:00.000Z',
          'adjustments': {'exposure': 0.5},
        },
        {
          'id': 'b' * 32,
          'name': 'Broken',
          'created': '2026-12-15T00:00:00.000Z',
          'adjustments': {'exposure': 99},
        },
        {'id': '../escape', 'name': 'Bad id', 'adjustments': {}},
      ],
    });
    final raw = memory.data[CustomPresetStore.key];
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    expect(library.presets.map((p) => p.name), ['Kept']);
    expect(library.skipped, 2);
    await library.create('New', _look);
    expect(memory.data[CustomPresetStore.backupKey], raw);
  });

  test('unreadable data loads empty and is preserved as a backup', () async {
    final memory = _MemoryStore();
    memory.data[CustomPresetStore.key] = '{not json';
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    expect(library.presets, isEmpty);
    expect(library.corrupted, isTrue);
    await library.create('Fresh', _look);
    expect(memory.data[CustomPresetStore.backupKey], '{not json');
  });

  test('newer versions are left untouched', () async {
    final memory = _MemoryStore();
    final newer = jsonEncode({'version': 9, 'presets': []});
    memory.data[CustomPresetStore.key] = newer;
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    expect(library.readOnly, isTrue);
    expect(await library.create('Blocked', _look), isNull);
    expect(memory.data[CustomPresetStore.key], newer);
  });

  test(
    'unreadable storage blocks writes instead of reporting corruption',
    () async {
      final data = <String, String>{CustomPresetStore.key: 'kept'};
      final library = CustomPresetLibrary(
        CustomPresetStore(
          read: (key) async => throw StateError('storage unavailable'),
          write: (key, value) async => data[key] = value,
        ),
      );
      await library.load();
      expect(library.unavailable, isTrue);
      expect(library.corrupted, isFalse);
      expect(library.skipped, 0);
      expect(await library.create('Blocked', _look), isNull);
      expect(data, {CustomPresetStore.key: 'kept'});
    },
  );

  test('failed writes keep the previous list', () async {
    final memory = _MemoryStore();
    final library = CustomPresetLibrary(memory.store);
    await library.load();
    await library.create('One', _look);
    memory.failWrites = true;
    expect(await library.create('Two', _look), isNull);
    expect(library.presets.map((p) => p.name), ['One']);
  });

  test('the number of presets is bounded', () async {
    final library = CustomPresetLibrary(_MemoryStore().store);
    await library.load();
    for (var i = 0; i < CustomPresetLibrary.maxPresets; i++) {
      expect(await library.create('P$i', _look), isNotNull);
    }
    expect(await library.create('Overflow', _look), isNull);
  });
}
