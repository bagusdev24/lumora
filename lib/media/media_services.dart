import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'media_import.dart';
import 'media_model.dart';

/// Provides the app-wide importer to import screens.
class MediaServices extends InheritedWidget {
  const MediaServices({
    super.key,
    required this.importer,
    required super.child,
  });

  final MediaImporter importer;

  static MediaImporter of(BuildContext context) {
    final services = context
        .dependOnInheritedWidgetOfExactType<MediaServices>();
    assert(services != null, 'MediaServices is missing above this context');
    return services!.importer;
  }

  @override
  bool updateShouldNotify(MediaServices oldWidget) =>
      importer != oldWidget.importer;
}

String formatBytes(int bytes, String locale) {
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;
  final number = NumberFormat.decimalPattern(locale)..maximumFractionDigits = 1;
  if (bytes >= gb) return '${number.format(bytes / gb)} GB';
  if (bytes >= mb) return '${number.format(bytes / mb)} MB';
  if (bytes >= kb) return '${number.format(bytes / kb)} KB';
  return '${NumberFormat.decimalPattern(locale).format(bytes)} B';
}

String formatCount(num value, String locale) =>
    NumberFormat.decimalPattern(locale).format(value.round());

/// Localized title and recovery guidance for an import failure.
(String, String) importErrorCopy(
  MediaImportError error,
  AppLocalizations copy,
  MediaImportLimits limits,
  String locale,
) => switch (error) {
  MediaImportError.unsupportedFormat => (
    copy.errorUnsupportedTitle,
    copy.errorUnsupportedBody,
  ),
  MediaImportError.invalidMedia => (
    copy.errorInvalidTitle,
    copy.errorInvalidBody,
  ),
  MediaImportError.corrupted => (
    copy.errorCorruptedTitle,
    copy.errorCorruptedBody,
  ),
  MediaImportError.permissionDenied => (
    copy.errorPermissionTitle,
    copy.errorPermissionBody,
  ),
  MediaImportError.inaccessible => (
    copy.errorInaccessibleTitle,
    copy.errorInaccessibleBody,
  ),
  MediaImportError.insufficientStorage => (
    copy.errorStorageTitle,
    copy.errorStorageBody,
  ),
  MediaImportError.fileTooLarge => (
    copy.errorFileTooLargeTitle,
    copy.errorFileTooLargeBody(formatBytes(limits.maxBytes, locale)),
  ),
  MediaImportError.dimensionsTooLarge => (
    copy.errorDimensionsTitle,
    copy.errorDimensionsBody(
      limits.maxPixels ~/ 1000000,
      limits.maxPngPixels ~/ 1000000,
      formatCount(limits.maxEdge, locale),
    ),
  ),
  MediaImportError.previewFailed => (
    copy.errorPreviewTitle,
    copy.errorPreviewBody,
  ),
  MediaImportError.interrupted => (
    copy.errorInterruptedTitle,
    copy.errorInterruptedBody,
  ),
  MediaImportError.pickerUnavailable => (
    copy.errorPickerTitle,
    copy.errorPickerBody,
  ),
  MediaImportError.cancelled || MediaImportError.processingFailed => (
    copy.errorProcessingTitle,
    copy.errorProcessingBody,
  ),
};
