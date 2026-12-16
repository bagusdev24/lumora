# Lumora Studio

Android-first creative workspace built with Flutter. On first launch, choose English or Indonesian and take or skip the tour. The app opens the offline guest workspace on subsequent launches and restores language and appearance. Home introduces the local catalog. Explore 13 studios, 12 collections, and 24 illustrative presets, search across them, and save favorites on the device.

Use Flutter 3.50.3, pinned in `.fvmrc`. Run `flutter pub get`, then `flutter run`. After editing strings in `lib/l10n`, run `flutter gen-l10n`. Verify with `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`. Android builds require an Android SDK and Java 17.

See [project context](docs/PROJECT_CONTEXT.md), [phase progress](docs/PROGRESS.md), [design system](docs/DESIGN_SYSTEM.md), and [asset licenses](docs/ASSET_LICENSES.md).
