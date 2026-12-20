/// Notices for the Android libraries Video Studio ships. Flutter collects the
/// licenses of Dart packages by itself, but not those of Gradle libraries.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _apache = 'assets/licenses/Apache-2.0.txt';

/// Keep in step with docs/ASSET_LICENSES.md.
const androidLibraries = {
  'AndroidX Media3': _apache,
  'AndroidX Annotation': _apache,
  'Guava': _apache,
  'Kotlin coroutines': _apache,
  'JSpecify': _apache,
  'Error Prone annotations': _apache,
  'J2ObjC annotations': _apache,
  'JSR 305 annotations': _apache,
  'Checker Framework qualifiers': 'assets/licenses/checker-qual-MIT.txt',
};

void registerAndroidLicenses() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(:key, :value) in androidLibraries.entries) {
    yield LicenseEntryWithLineBreaks([
      key,
    ], await rootBundle.loadString(value, cache: false));
  }
});
