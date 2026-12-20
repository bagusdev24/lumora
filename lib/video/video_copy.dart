/// Localized text of Video Studio that depends on a value.
library;

import '../l10n/generated/app_localizations.dart';
import '../media/media_services.dart' show formatBytes;
import 'video_asset.dart';
import 'video_export_job.dart';

/// `1:04.5`, or `1:02:04` from one hour.
String formatTimecode(int us, {bool tenths = true}) {
  final total = us ~/ 100000;
  final seconds = total ~/ 10, minutes = seconds ~/ 60, hours = minutes ~/ 60;
  String two(int v) => v.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:${two(minutes % 60)}:${two(seconds % 60)}';
  final base = '$minutes:${two(seconds % 60)}';
  return tenths ? '$base.${total % 10}' : base;
}

const _minutes = VideoLimits.maxDurationUs ~/ 60000000;

(String, String) videoProblemCopy(
  VideoProblem problem,
  AppLocalizations c,
  String locale,
) => switch (problem) {
  VideoProblem.unreadable => (
    c.vidErrorUnreadableTitle,
    c.vidErrorUnreadableBody,
  ),
  VideoProblem.noVideo => (c.vidErrorNoVideoTitle, c.vidErrorNoVideoBody),
  VideoProblem.protected => (c.vidErrorProtectedTitle, c.vidErrorProtectedBody),
  VideoProblem.unsupportedVideo => (c.vidErrorCodecTitle, c.vidErrorCodecBody),
  VideoProblem.unsupportedHdr => (c.vidErrorHdrTitle, c.vidErrorHdrBody),
  VideoProblem.tooShort => (c.vidErrorShortTitle, c.vidErrorShortBody),
  VideoProblem.tooLong => (c.vidErrorLongTitle, c.vidErrorLongBody(_minutes)),
  VideoProblem.frameTooLarge => (c.vidErrorFrameTitle, c.vidErrorFrameBody),
  VideoProblem.fileTooLarge => (
    c.vidErrorFileTitle,
    c.vidErrorFileBody(formatBytes(VideoLimits.maxBytes, locale)),
  ),
  VideoProblem.permissionDenied => (
    c.vidErrorPermissionTitle,
    c.vidErrorPermissionBody,
  ),
  VideoProblem.inaccessible => (
    c.vidErrorInaccessibleTitle,
    c.vidErrorInaccessibleBody,
  ),
  VideoProblem.insufficientStorage => (
    c.vidErrorStorageTitle,
    c.vidErrorStorageBody,
  ),
  VideoProblem.interrupted => (
    c.vidErrorInterruptedTitle,
    c.vidErrorInterruptedBody,
  ),
  VideoProblem.pickerUnavailable => (
    c.vidErrorPickerTitle,
    c.vidErrorPickerBody,
  ),
  VideoProblem.cancelled ||
  VideoProblem.failed => (c.vidErrorFailedTitle, c.vidErrorFailedBody),
};

String exportFailureCopy(VideoExportFailure failure, AppLocalizations c) =>
    switch (failure) {
      VideoExportFailure.missing => c.vidExportFailMissing,
      VideoExportFailure.insufficientStorage => c.vidExportFailStorage,
      VideoExportFailure.unsupported => c.vidExportUnsupported,
      VideoExportFailure.decode => c.vidExportFailDecode,
      VideoExportFailure.encode => c.vidExportFailEncode,
      VideoExportFailure.audio => c.vidExportFailAudio,
      VideoExportFailure.invalidOutput => c.vidExportFailOutput,
      VideoExportFailure.hiddenMedia => c.vidExportFailHidden,
      VideoExportFailure.write ||
      VideoExportFailure.failed => c.vidExportFailOther,
    };

/// `H.264`, `AAC` and so on, or the MIME type when it has no common name.
String codecLabel(String mime) => switch (mime) {
  'video/avc' => 'H.264',
  'video/hevc' => 'HEVC',
  'video/av01' => 'AV1',
  'video/x-vnd.on2.vp9' => 'VP9',
  'video/x-vnd.on2.vp8' => 'VP8',
  'video/dolby-vision' => 'Dolby Vision',
  'audio/mp4a-latm' => 'AAC',
  'audio/mpeg' => 'MP3',
  'audio/opus' => 'Opus',
  _ => mime.split('/').last.toUpperCase(),
};
