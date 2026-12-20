/// Containers, codecs, and what this device reports for them.
///
/// A container says nothing about its codecs, and a codec in the report says
/// nothing about a particular size or frame rate. Ask the platform about the
/// exact export configuration before starting.
library;

enum MediaCodecId {
  h264('video/avc'),
  hevc('video/hevc'),
  vp8('video/x-vnd.on2.vp8'),
  vp9('video/x-vnd.on2.vp9'),
  av1('video/av01'),
  aac('audio/mp4a-latm'),
  mp3('audio/mpeg'),
  flac('audio/flac'),
  opus('audio/opus'),
  vorbis('audio/vorbis'),
  pcm('audio/raw');

  const MediaCodecId(this.mime);

  /// Android codec MIME type.
  final String mime;

  static MediaCodecId? ofMime(Object? mime) {
    if (mime is! String) return null;
    final lower = mime.toLowerCase();
    for (final c in values) {
      if (c.mime == lower) return c;
    }
    return null;
  }
}

enum MediaContainer {
  mp4({
    MediaCodecId.h264,
    MediaCodecId.hevc,
    MediaCodecId.vp9,
    MediaCodecId.av1,
    MediaCodecId.aac,
    MediaCodecId.mp3,
    MediaCodecId.flac,
    MediaCodecId.opus,
  }),
  webm({
    MediaCodecId.vp8,
    MediaCodecId.vp9,
    MediaCodecId.av1,
    MediaCodecId.opus,
    MediaCodecId.vorbis,
  }),
  wav({MediaCodecId.pcm});

  const MediaContainer(this._codecs);
  final Set<MediaCodecId> _codecs;

  bool mayHold(MediaCodecId codec) => _codecs.contains(codec);
}

class DeviceCodec {
  const DeviceCodec({
    required this.name,
    required this.id,
    required this.encoder,
    this.hardware,
  });

  final String name;
  final MediaCodecId id;
  final bool encoder;

  /// Null before Android 10, which does not report it.
  final bool? hardware;
}

class DeviceCodecs {
  const DeviceCodecs(this.codecs);

  /// Reads the channel reply. Unknown or malformed entries are left out.
  factory DeviceCodecs.fromPlatform(Object? reply) {
    final list = reply is Map ? reply['codecs'] : null;
    return DeviceCodecs([
      if (list is List)
        for (final entry in list)
          if (entry is Map)
            if ((
                  entry['name'],
                  MediaCodecId.ofMime(entry['mime']),
                  entry['encoder'],
                )
                case (
                  final String name,
                  final MediaCodecId id,
                  final bool encoder,
                ))
              DeviceCodec(
                name: name,
                id: id,
                encoder: encoder,
                hardware: entry['hardware'] is bool
                    ? entry['hardware'] as bool
                    : null,
              ),
    ]);
  }

  final List<DeviceCodec> codecs;

  bool canDecode(MediaCodecId id) =>
      codecs.any((c) => c.id == id && !c.encoder);
  bool canEncode(MediaCodecId id) => codecs.any((c) => c.id == id && c.encoder);
}
