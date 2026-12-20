/// Reports what an exported MP4 really contains. Run on the computer with a
/// file copied from the phone:
///
///     .fvm/flutter_sdk/bin/dart run tool/check_video_export.dart export.mp4
///
/// Exit code 1 means trimmed footage, a location or unknown data is inside.
/// A file built in a way Lumora never writes ends with a FormatException.
library;

import 'dart:io';

import 'package:lumora/video/mp4_check.dart';

Future<void> main(List<String> args) async {
  var bad = args.isEmpty;
  for (final path in args) {
    final report = await Mp4Report.read(File(path));
    stdout.writeln(path);
    for (final t in report.tracks) {
      stdout.writeln(
        '  ${t.kind}: stored ${t.mediaUs / 1e6} s, shown ${t.shownUs / 1e6} s, '
        'hidden ${t.hiddenUs / 1e6} s',
      );
    }
    stdout
      ..writeln('  hidden footage: ${report.hidesFootage ? 'YES' : 'no'}')
      ..writeln('  bytes outside every sample: ${report.unusedBytes}')
      ..writeln('  location: ${report.hasLocation ? 'YES' : 'no'}')
      ..writeln('  other data: ${report.hasExtraData ? 'YES' : 'no'}');
    bad |= report.hidesFootage || report.hasLocation || report.hasExtraData;
  }
  exitCode = bad ? 1 : 0;
}
