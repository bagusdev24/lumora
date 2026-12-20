import 'package:lumora/multimedia/timeline.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_project.dart';

String vid(int n) => n.toRadixString(16).padLeft(32, '0');

const trackId = 'ffffffffffffffffffffffffffffffff';

/// What the native inspector replies for an ordinary phone recording.
Map<Object?, Object?> probe({
  int durationUs = 10000000,
  int width = 1920,
  int height = 1080,
  int rotation = 0,
  String? audio = 'audio/mp4a-latm',
  bool? hdr = false,
  double? fps = 30,
}) => {
  'durationUs': durationUs,
  'width': width,
  'height': height,
  'rotation': rotation,
  'byteSize': 5000000,
  'container': 'video/mp4',
  'videoMime': 'video/avc',
  'videoDecoder': true,
  'frameRate': fps,
  'hdr': hdr,
  'hdrSupported': true,
  'audioMime': audio,
  'audioDecoder': audio != null,
  'channels': audio == null ? null : 2,
  'sampleRate': audio == null ? null : 48000,
};

VideoAsset asset(
  int n, {
  int durationUs = 10000000,
  int width = 1920,
  int height = 1080,
  String? audio = 'audio/mp4a-latm',
  double? fps = 30,
  bool? hdr = false,
}) => VideoAsset(
  id: vid(n),
  name: 'clip $n.mp4',
  info: VideoInfo.fromPlatform(
    probe(
      durationUs: durationUs,
      width: width,
      height: height,
      audio: audio,
      fps: fps,
      hdr: hdr,
    ),
  ),
);

TimelineClip clip(
  int id,
  VideoAsset a, {
  int startUs = 0,
  int? endUs,
  ClipLook look = ClipLook.none,
}) => TimelineClip(
  id: vid(id),
  assetId: a.id,
  assetDurationUs: a.info.durationUs,
  startUs: startUs,
  endUs: endUs ?? a.info.durationUs,
  look: look,
);

VideoProjectData videoData(
  List<VideoAsset> assets,
  List<TimelineClip> clips, {
  VideoCanvas canvas = const VideoCanvas(),
}) => VideoProjectData(
  assets: assets,
  track: TimelineTrack(id: trackId, kind: TrackKind.video, items: clips),
  canvas: canvas,
);
