import 'dart:async';
import 'dart:io';

import 'package:lumora/media/media_import.dart' show MediaSource;
import 'package:lumora/multimedia/video_export.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_platform.dart';

import 'video_fixtures.dart';

/// Stands in for the Android engine. It records commands and replies with
/// made-up values: it proves how Lumora reacts, never that a codec works.
class FakeVideoPlatform implements VideoPlatform {
  FakeVideoPlatform(this.directory);

  final Directory directory;
  final calls = <String>[];
  PlayerListener? player;
  ExportListener? export;
  PlayerLoad? loaded;
  VideoExportCommand? command;

  /// Reply of the next inspections, or the error to throw.
  Map<Object?, Object?> reply = probe();
  Object? inspectError, pickError, loadError, exportError;
  final failingFrames = <int>{};
  List<int> frameBytes = const [1, 2, 3];

  /// A picture for each time, instead of [frameBytes].
  List<int> Function(int timeUs)? frameAt;
  Completer<void>? frameGate, pickGate, inspectGate, openGate, closeGate;
  Object? closeFramesError;
  bool encoder = true;
  String? pickName = 'holiday.mp4';
  int picks = 0;

  /// What the finished export file holds.
  List<int> exported = const [];

  @override
  Future<PickedVideo?> pick(
    MediaSource source, {
    void Function(int copied, int? total)? onProgress,
  }) async {
    picks++;
    calls.add('pick ${source.name}');
    onProgress?.call(1024, 4096);
    if (pickGate case final gate?) await gate.future;
    if (pickError case final error?) throw error;
    if (pickName == null) return null;
    final file = File('${directory.path}/picked-$picks.media')
      ..createSync(recursive: true)
      ..writeAsStringSync('video $picks');
    return PickedVideo(path: file.path, name: pickName);
  }

  @override
  Future<void> cancelPick() async {
    calls.add('cancelPick');
    pickError = const VideoException(VideoProblem.cancelled);
    pickGate?.complete();
  }

  @override
  Future<void> discard(String path) async {
    calls.add('discard');
    for (final p in [path, '$path.part']) {
      if (File(p).existsSync()) File(p).deleteSync();
    }
  }

  @override
  Future<VideoInfo> inspect(String path) async {
    if (inspectGate case final gate?) await gate.future;
    if (inspectError case final error?) throw error;
    return VideoInfo.fromPlatform(reply);
  }

  @override
  Future<void> writeFrame({
    required String path,
    required int timeUs,
    required int longEdge,
    required String output,
  }) async {
    calls.add('frame $timeUs');
    if (frameGate case final gate?) await gate.future;
    if (failingFrames.contains(timeUs)) {
      throw const VideoException(VideoProblem.unreadable);
    }
    File(output)
      ..createSync(recursive: true)
      ..writeAsBytesSync(frameAt?.call(timeUs) ?? frameBytes);
  }

  @override
  Future<void> closeFrames() async {
    calls.add('closeFrames');
    if (closeFramesError case final error?) throw error;
  }

  @override
  Future<PlayerTexture> openPlayer(PlayerListener listener) async {
    calls.add('open');
    player = listener;
    if (openGate case final gate?) await gate.future;
    return const PlayerTexture(id: 7, correctsRotation: true);
  }

  @override
  Future<void> load(PlayerLoad load) async {
    calls.add('load ${load.session} ${load.index}+${load.offsetUs}');
    if (loadError case final error?) throw error;
    loaded = load;
  }

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> seek(int seek, int index, int offsetUs) async =>
      calls.add('seek $seek $index+$offsetUs');

  @override
  Future<void> closePlayer() async {
    calls.add('close');
    if (closeGate case final gate?) await gate.future;
  }

  @override
  Future<bool> canEncode(VideoExportSettings settings) async => encoder;

  @override
  Future<void> startExport(
    VideoExportCommand command,
    ExportListener listener,
  ) async {
    calls.add('export');
    if (exportError case final error?) throw error;
    this.command = command;
    export = listener;
    File(command.output)
      ..createSync(recursive: true)
      ..writeAsBytesSync(exported);
  }

  @override
  Future<void> cancelExport(String job) async => calls.add('cancel');
}
