# Development progress

## Phase 01 · Foundation and Glacier Blue

Implemented the guest workspace, theme extension, light and dark themes, locally bundled type and editorial imagery, responsive navigation, shared components, appearance settings, and a searchable registry of 13 planned studios. All studio launch actions remain disabled pending verified workflows.

## Verification · 2026-12-15

| Check | Result |
| --- | --- |
| `flutter pub get --offline` | Passed using the pinned Flutter 3.50.3 and Dart 3.14.3 SDK. |
| `dart format --output=none --set-exit-if-changed lib test` | Passed. Eleven Dart files checked, zero changes. |
| `flutter analyze --no-pub` | Passed with zero issues. |
| `flutter test --no-pub` | 25 tests passed. Includes exact palette, role contrast, registry coverage, comparison control, navigation, theme selection, studio search, 48dp targets, and labeled actions. |
| Adaptive and inset checks | Both themes at 320, 360, 393, 412, 480, 600, and 840dp, plus 740dp landscape, with 200% text and reduced motion. A separate test exercised keyboard and system-bar insets. |
| `flutter build apk --debug --no-pub` | Built `build/app/outputs/flutter-apk/app-debug.apk`. The archive contains ARM64, ARMv7, and x86-64 Flutter libraries and both local design assets. |
| `git diff --check` | Passed. |
| Android device QA | ADB reported zero devices. APK launch, TalkBack, and gesture navigation require a device or emulator. |

The FVM SDK cache was outside the writable workspace. Verification used a temporary copy of the pinned SDK. Flutter Test required local socket access, and the Android build required official artifact downloads.

## Rendered screen review

Inspected Flutter-rendered captures of Workspace, Studios, and Settings at 393dp in both themes and at 840dp in light mode. Corrected the rail label font, top-aligned the tablet content, adjusted the directory breakpoint, and added a contrasting light-theme selection outline. Inspected updated captures after the fixes.

| Screen | Provisional visual score | Review |
| --- | --- | --- |
| Workspace | 92/100 | Strong photo and title hierarchy, clear single action, legible contrast, and responsive reflow. Native motion and TalkBack still require device checks. |
| Studios | 91/100 | Clear search, categorical icons, readable availability, and coherent one- or two-column browsing. The directory uses iconography until studio media previews exist. |
| Settings | 91/100 | Clear selection, accessible labels, and a consistent appearance group. Score excludes media presentation because this screen has no media. |

Scores are subjective and cover Flutter-rendered UI. Phase 01 shipped session-scoped appearance and English-only UI. Phase 02 resolves both.


## Phase 02 · Onboarding, guest experience, and localization

Implemented the native Glacier splash, initialization and recovery, first-launch language selection, the welcome and three-page tour, guest settings, and persistent theme, language, and completion. Returning guests open the workspace directly. Replay from Settings preserves preferences. All 13 studios retain their metadata and disabled launch actions. The permission education describes future contextual import and capture access.

### Verification · 2026-12-15

| Check | Result |
| --- | --- |
| `flutter pub get --offline` and `flutter gen-l10n` | Passed on Flutter 3.50.3 and Dart 3.14.3 after fetching the official preference plugin. |
| Dart format and `git diff --check` | Passed. 20 Dart files checked, zero formatting changes. |
| `flutter analyze --no-pub` | Passed with zero issues. |
| `flutter test --no-pub` | 53 tests passed. The 25 Phase 01 checks still run, with returning guest state supplied where startup behavior changed. Phase 02 covers initialization, locale fallback, skip and completion, simulated relaunch, persistence, replay, unreadable and newer records, save failure recovery, and localization. |
| Adaptive and accessibility checks | Onboarding exercised in both languages at 320, 360, 393, 412, 480, 600, and 840dp, plus 740dp landscape, with 200% text, reduced motion, and simulated system insets. Automated target size, labels, and text contrast passed. |
| `flutter build apk --debug --no-pub` | Passed. Output is `build/app/outputs/flutter-apk/app-debug.apk`. `apksigner verify` passed. `aapt2` confirmed the legacy and API 31+ splash resources and the packaged Android target SDK 36. |
| Android runtime | `flutter doctor -v` confirmed a working Android toolchain. `flutter devices`, `flutter emulators`, and `adb devices -l` found no Android target. On-device launch, actual process-termination persistence, offline operation, TalkBack, and gesture navigation remain open. |

### Rendered screen review

Captured 24 Flutter renders across the language picker, welcome, all three tour pages, workspace, studio directory, and guest settings. Reviewed English light and Indonesian dark at 393dp and Indonesian light at 840dp. The 200% text tests surfaced a horizontal overflow in the tour progress row at four compact widths. The label now wraps within its allocation. Workflow and privacy use separate content columns at tablet widths for readable line lengths, and both localized tours pass the viewport checks. The native Android transition is outside the Flutter render harness.

### Next phase

Phase 03 covers the home dashboard, studio and preset discovery, and clear availability states. Confirm the Android runtime checks when a device becomes available.

## Phase 03 · Creative discovery

Home has an editorial Glacier feature, Quick Create, and routes to studios, presets, and favorites. The four main destinations are Home, Studios, Projects, and Profile. Projects shows an empty state until creation is implemented. The local catalog includes 13 studios, 24 presets, 12 curated collections, and 13 preset categories. Studio details describe planned capabilities. Preset details identify illustrative previews and keep Apply Preset disabled.

Global search matches terms across localized studio names and descriptions, preset names, categories, and collections. The directory and explorer retain filters and query state on Back. Favorite IDs are saved with existing guest preferences.

### Verification · 2026-12-15

| Check | Result |
| --- | --- |
| Flutter and Dart | Flutter 3.50.3 and Dart 3.14.3 from the pinned SDK. |
| `flutter gen-l10n` | Passed for English and Indonesian. |
| Dart format and `git diff --check` | Passed. 33 Dart files checked with zero changes. |
| `flutter analyze --no-pub` | Passed with zero issues. |
| `flutter test --no-pub` | 73 tests passed, including 53 earlier checks. Added catalog integrity, bundled assets, search, filters, navigation, favorite persistence and removal, availability, responsive discovery at eight sizes, 200% text, reduced motion, and accessibility. |
| APK | `flutter build apk --debug --no-pub` and `apksigner verify` passed. The APK contains all 12 new WebP catalog images, totaling 761,788 bytes in the app bundle. |
| Android detection | `flutter doctor -v` confirmed the Android toolchain. `flutter devices` and `adb devices -l` detected a physical Android 13 device. `flutter emulators` found no emulator. |

### Rendered screen review

Captured 33 Flutter renders across Home, directory, studio details, global search, preset explorer, collection directory and details, preset details, populated and empty favorites, and Projects. Examined English light and Indonesian dark at 393dp and Indonesian light at 840dp. The dark search floating label needed a higher contrast foreground, so it now uses the theme's secondary text role. Studio, collection, and preset details place visual and explanatory content side by side at tablet widths, with the original stacked layout at compact widths or enlarged text.

### Android runtime review

The debug APK installed successfully and showed language selection on first launch. Verified Indonesian onboarding replay through an actual swipe and subsequent stages, the studio directory and Photo Studio details, Android system Back, global preset search, the illustrative preview, and the favorite toggle via the Android accessibility hierarchy. The final layout build was reinstalled over the existing app data. On that build, force-stopping and reopening the app restored the returning-guest route, Indonesian, the dark theme, and the saved Glacial Light preset. With no active default network, the app reopened, found the preset through global search, rendered its local image, and retained the saved state. The original Wi-Fi setting was restored after the check. Android system edge gestures and TalkBack remain unverified. The phone was in three-button navigation mode.

### Next phase

Phase 04 covers contextual photo selection, non-destructive media import, and the creative workspace. Keep the original media intact and add preview and editing controls when a verifiable operation is available.

## Phase 04 · Media import and creative workspace

Photo Studio has early access to import, preview, and geometry editing. Quick Create Photo and Photo Studio details open a source screen with the Android photo picker and the system document picker. The selected image is copied once into private storage and validated by content. The preview shows only extracted metadata: name, dimensions, format, size, and orientation correction. The universal workspace adds a neutral canvas with pinch, pan, double-tap, Fit, and actual-size zoom. It also adds full-screen preview, crop with handles, rotation, horizontal and vertical flips, seven aspect options, reset, undo, redo, and discard confirmation. Light, Color, Effects, Detail, preset application, and export remain disabled. Other studios remain in development.

### Verification · 2026-12-15

| Check | Result |
| --- | --- |
| Flutter and Dart | Flutter 3.50.3 and Dart 3.14.3 from the pinned SDK. No new dependency. |
| `flutter gen-l10n`, format, and `git diff --check` | Passed. `dart format --set-exit-if-changed lib test` changed none of the 50 files. |
| `flutter analyze --no-pub` | Zero issues. |
| `flutter test --no-pub` | 168 tests passed. The 73 Phase 01–03 checks still run. Two were updated on purpose: Photo Studio availability is now early access, and the Quick Create details test uses Product because Photo opens import. The new suites cover byte inspection, EXIF, and truncation; geometry, crop bounds, operation order, and history; pixel-exact painter output; real JPEG, PNG, WebP, EXIF 6, HEIC, GIF, truncated, text, dimension-bomb, size-limit, cancellation, and access-error imports; and session lifecycle. Widget flows cover import, replacement, errors, workspace tools, drag-to-crop, zoom, pinch, discard, full screen, disabled presets and export, themes, both languages, eight sizes at 200% text, and accessibility guidelines. Only the Android system picker is substituted in tests. Decoding, validation, files, and cleanup are real. |
| APK | `flutter build apk --debug --no-pub` passed. `apksigner verify` passed (Android Debug certificate). `aapt2` lists only `INTERNET` from the debug manifest and the AndroidX receiver permission, plus the photo picker backport declaration. |

### Android runtime review

Tested on the physical Android 13 phone (API 33, three-button navigation) with QA images derived from project assets in a dedicated album. These checks passed:

- The system photo picker (`com.google.android.photopicker`) opened.
- A JPEG with EXIF orientation 6 imported as 854 × 1,280 px with the orientation correction shown. JPEG, PNG, and WebP imports passed.
- The SAF document picker imported WebP with the original file name.
- Picker cancellation showed its message and kept the source screen.
- A truncated JPEG showed the damaged-photo error, and HEIC showed the unsupported-format error. The rejected copies were removed.
- A crop corner drag produced one history entry. Rotate, flip, undo, and redo worked, and their labels named the operation.
- Double-tap zoom, Fit, and 1:1 (100%) worked. Full screen exited with system Back.
- Back with edits showed the discard dialog. Keep editing preserved the session. Background and foreground preserved the session.
- Discard deleted the private copy, and all six source SHA-256 hashes were unchanged.
- Killing the backgrounded process left one copy, which the next launch removed and logged. The app reopened on Home.

The temporary Don't keep activities setting did not cause recreation during picking on this phone, and it was restored to 0. Process death while a picker was open could not be triggered without root. Pinch was verified in widget tests, not on the device. TalkBack and gesture navigation remain unverified. During a late re-check, automated text input went to another foreground app. Device automation was stopped. The final visual fixes were verified in Flutter renders and not re-checked on the device. Cold launch of the final debug APK reported `TotalTime` 6,664 ms. This debug-build number is not a performance benchmark.

### Rendered screen review

Captured 30 Flutter renders with Plus Jakarta Sans and Material Icons loaded. They cover import, preview, workspace, 4:5 crop, rotate and flip, presets, and discard in English light and Indonesian dark at 393dp, English light at 840dp, Indonesian light landscape at 852 × 393dp, and two error states. Seven representative renders were inspected: the English light preview and 4:5 crop, the 840dp rotate and flip, the Indonesian dark presets and discard, the landscape crop, and the English error. Eleven device screenshots were taken and eight were inspected. Fixes from the review:

- Metadata rows were centered; they now use label and value alignment.
- The selected aspect chip lacked contrast in dark mode; it now uses the action roles.
- Keep editing had low contrast on the dark dialog; it now uses the on-surface foreground.
- The selected tool label failed contrast at 1.28:1; it now uses the action role.
- Ratio chips overflowed the tablet side panel; they now wrap.
- The preset browser copy now states that thumbnails are illustrative.

### Next phase

Phase 05 adds the preset engine. It renders presets and Light, Color, Effects, and Detail adjustments on the session preview with the existing geometry and history model.


## Phase 05 · Universal Preset Engine and Photo Studio

Implemented a local, deterministic photo engine and the professional editing workflow in Photo Studio:

- Engine: typed adjustments, a pure-Dart reference color pipeline baked into a 33³ shaped LUT, per-pixel vignette and deterministic grain, and a long-lived worker isolate with coalesced, generation-guarded renders. See [decisions](DECISIONS.md).
- Presets: 15 original, versioned, validated preset definitions apply with one tap. Intensity runs from 0 to 100%. Thumbnails are rendered from the user's own photo, lazily, with cancellation and a bounded cache. Filters cover All, Favorites, Yours, and collections.
- Light: exposure, contrast, highlights, shadows, whites, blacks, a throttled histogram of the edited crop with clipping percentages, and a master and RGB point curve editor.
- Color: temperature, tint, vibrance, saturation, and an eight-band color mix for hue, saturation, and luminance.
- Effects: vignette, fade, and grain.
- Auto Enhance: a local histogram heuristic that sets Light and Color as one undoable step.
- Compare: hold to see the original, an accessible toggle, and a draggable split view with Before and After tags.
- History: one timeline for geometry, looks, intensity, and adjustments. Slider drags commit once. Each control, each group, and all adjustments can be reset.
- Custom presets: save with a name and chosen groups, apply, rename, duplicate, and delete. They persist across restarts, never store images, paths, or geometry, and survive corrupted or unreadable storage without data loss.
- Catalog: image presets are marked available in Photo Studio, and their details open the import flow. Design, video, and audio presets stay unavailable.

Detail (sharpening and noise reduction) stays disabled and says so. Export stays disabled until Phase 06.

### Verification · 2026-12-15

| Check | Result |
| --- | --- |
| Flutter and Dart | Flutter 3.50.3 and Dart 3.14.3 from the pinned SDK. `meta` is now a direct dependency; it was already in the lock through the SDK. |
| `flutter gen-l10n`, `dart format --set-exit-if-changed lib test tool`, `git diff --check` | Passed. Format changed none of the 75 files. |
| `flutter analyze --no-pub` | Zero issues. |
| `flutter test --no-pub` | 251 tests passed. New suites: tone curves (8), adjustments (6), color pipeline (17), pixel renderer and LUT conformance (9), image analysis and Auto Enhance (10), preset definitions (6), custom presets (12), and the real processing isolate (7). Workspace flows add preset application with undo, a typed exposure value with range validation and undo, hold, toggle, and split compare, and saving a custom preset without geometry or file names. Session tests cover drafts, mixed undo and redo, look switching, scoped resets, and Auto Enhance scope. |
| Updated tests | Two Phase 04 assertions changed on purpose. Light is now enabled while Detail stays disabled with its explanation. Apply Preset was replaced by one-tap thumbnails, so the test now checks application, selection, intensity, and undo. Preset details for image presets now offer Use in Photo Studio, and a video preset still shows the disabled Apply Preset. |
| APK | `flutter build apk --debug --no-pub` passed (203 MB debug build, SHA-256 `2f8c27f4…6edd`). `apksigner verify` passed with the Android Debug certificate. `aapt2` lists only `INTERNET` from the debug manifest and the AndroidX receiver permission, unchanged from Phase 04. |
| Integration tests | Not added. No Android device or emulator was attached, so `integration_test` and `flutter drive --profile` could not run. |

### Performance

Measured with `tool/benchmark_pipeline.dart`, compiled with `dart compile exe` (AOT) and run on the development Mac (macOS, Apple silicon). Median of seven runs on synthetic pixels:

| Operation | Time |
| --- | --- |
| LUT bake, 33³ | 26 ms |
| Thumbnail render, 192 × 128 | 1.3 ms |
| Interactive render, 720 × 480 | 17 ms |
| Settled render, 1,600 × 1,067 | 82 ms |
| 12 MP render, 4,000 × 3,000 | 580 ms |
| Histogram, 1,600 × 1,067 | 1.5 ms |

The benchmark found boxed `num.clamp` calls and `late final` table reads in the per-pixel loop. Replacing them cut render time by about 2.6× with identical output. These are host numbers, not Android measurements. Mid-range Android CPUs are expected to be several times slower, and the isolate transfer and image upload are not included. Device profiling is open in [known issues](KNOWN_ISSUES.md).

### Android runtime review

Not performed. `adb devices -l` reported no attached device during this phase, so no device interaction took place. The device automation rules are now in [AGENTS.md](../AGENTS.md) and [device QA](DEVICE_QA.md). Manual verification is requested for preset application, sliders, compare, custom preset persistence after restart, and frame pacing on a mid-range phone.

### Rendered screen review

Captured 28 Flutter renders with Plus Jakarta Sans and Material Icons: presets, an applied preset, Light, Color, Effects, split view, and the save sheet, in English light and Indonesian dark at 393dp, English dark at 1180 × 820dp, and Indonesian light landscape at 852 × 393dp. Across three capture runs, 14 distinct renders covering all four layouts were inspected, seven of them after the fixes. Fixes from the review:

- Long tablet panels scrolled the tool tabs away. Tool tabs are now pinned when the side panel is at least 560dp tall, and each tool opens at its top. Shorter landscape windows still scroll everything together.
- The empty preset name field showed its hint at nearly full contrast, so it looked filled. The field now starts with an editable default name, fully selected.
- Unreadable preset storage was reported as skipped presets. It now has its own message and blocks writes.

## Phase 06 · Photo Studio MVP: projects, export, and sharing

Handed over from Codex to Claude Code on 2026-12-15. Work continued on the existing code; no phase was restarted. `CLAUDE.md` was added as a short pointer to [AGENTS.md](../AGENTS.md) and these docs.

Implemented:

- Projects: a versioned, validated project manifest (`lib/projects/project_model.dart`) with the full edit snapshot, including the applied look's adjustments, not only a preset ID. `ProjectStore` keeps each project in `noBackupFilesDir/projects/<random id>/` with a private copy of the original, an atomically written manifest, and a thumbnail. Damaged or newer manifests are reported and never rewritten.
- Autosave: debounced and serialized saves of committed edits only. States: Not saved yet, Unsaved changes, Saving, Saved, and Couldn't save with retry. Saved appears only after the manifest was renamed into place for exactly the current state. Leaving the editor saves first; a failed save asks before leaving. Saves flush when the app is hidden or paused.
- Recovery: a marker records projects open when the process stopped. Home offers to reopen them with their last saved edits.
- Library: the Projects tab lists projects with processed thumbnails, search, sort by last edited, date created, or name, grid and list views, empty, loading, error, damaged, and missing-original states, and a New project action. Actions: open, export, rename, duplicate, details, and delete with confirmation. Home shows recent projects.
- Export: full-resolution rendering from the private original copy with the same `RenderRecipe` and CPU engine as the preview, EXIF orientation, rotation, mirror, and crop. JPEG with quality and a flattening background, and lossless PNG with alpha. Sizes: original, 4,096, 2,048, 1,080, or custom long edge, never upscaled. Social sizes 1080 × 1080, 1080 × 1350, 1080 × 1920, 1920 × 1080, 1080 × 1440, and 2000 × 2000 with Fill frame (adjustable position) or Show whole photo (padding), previewed to scale. A memory preflight explains an export over budget and offers a smaller size that must be confirmed.
- Export job: preparing, reading, applying edits (measured progress), encoding, and finishing stages; cancellation that kills the render isolate; work files that are always removed; no partial file published.
- Result: the encoded file decoded on screen with its name, pixel size, format, and byte size; Save to gallery (MediaStore with `IS_PENDING`, Android 10+); Share (Android share sheet through a FileProvider grant); Continue editing; Back to projects. Each status appears only after the platform confirms it. Export records are kept per project.
- Storage: usage of private originals, thumbnails, edit data, and temporary exports, with a confirmed clear of temporary exports only.

### Verification · 2026-12-15

| Check | Result |
| --- | --- |
| Flutter and Dart | Flutter 3.50.3 and Dart 3.14.3 from the pinned SDK. `integration_test` (SDK package) added as a dev dependency, resolved offline. |
| `flutter gen-l10n`, `dart format --set-exit-if-changed lib test tool integration_test`, `git diff --check` | Passed. |
| `flutter analyze --no-pub` | Zero issues. |
| `flutter test --no-pub` | All tests passed (count in the final report). New suites: project store (14), export pipeline (18, including byte-identical preview and export at full scale), export job (12), autosave (8), and project screens (12). Workspace flows add save-on-leave, an untouched import that creates no project, the discard dialog when the library is unavailable, and Export to result to Continue editing. |
| Updated tests | Four earlier assertions changed on purpose. Leaving with edits now saves to Projects instead of asking to discard; the discard dialog is still tested when the library is unavailable. Export is enabled, so the workspace and session tests expect it. The Projects empty state now offers New project. The studio capability test lists project persistence, export, and sharing. |
| Builds | Debug, release (signed with the Android debug key from the template, no secrets), split per ABI, and app bundle built. See the APK audit below. |

### APK audit · 2026-12-15

| Artifact | Size |
| --- | --- |
| Debug APK (3 ABIs, JIT) | 231.2 MB |
| Release APK, universal | 57.1 MB |
| Release APK, arm64-v8a | 20.7 MB |
| Release APK, armeabi-v7a | 18.5 MB |
| Release APK, x86_64 | 22.0 MB |
| Release app bundle | 56.3 MB |

arm64 release contributions (`--analyze-size`): `libflutter.so` 11.3 MB, Dart AOT `libapp.so` 7.1 MB (Flutter 2 MB, material_ui 1 MB, Lumora 633 KB), `classes.dex` 455 KB compressed, assets about 1 MB (font 176 KB, editorial images about 1.1 MB). The release manifest requests no permissions beyond the AndroidX dynamic receiver permission; `INTERNET` stays debug-only. The FileProvider is not exported and grants per URI. `apksigner verify` passed for both builds; the release build carries the Android Debug certificate and is not distributable. Release builds must run pub (not `--no-pub`) so the dev-only `integration_test` plugin is excluded from the generated registrant.

### Performance

Host measurements, Apple M1, `flutter test` (JIT, debug-mode Dart), synthetic pixels:

| Operation | Median |
| --- | --- |
| Export render, 4,000 × 3,000 to 3,000 × 4,000 (rotated, original size) | 935 ms |
| Export render to 1,536 × 2,048 | 808 ms |
| Export render to a 1080 × 1350 social canvas | 552 ms |
| Manifest save (atomic write and rename) | 0.75 ms |
| Library scan of 50 projects | 34 ms |

These are host numbers, not Android measurements, and they exclude decoding and encoding. `integration_test/photo_studio_test.dart` reports device timings (autosave, library load, JPEG and PNG export, 12 MP export, cancellation) when it runs on a device.

### Android runtime review

Not performed. The preflight (read-only) identified the phone `192.168.1.8:5555` (model 2201117PG, Android 13, API 33) with `com.example.lumora` installed, but the foreground activity was another app (`com.freereels.app`), so someone was likely using the phone. Per [device QA](DEVICE_QA.md), automation stopped before launching anything. No input was sent. The on-device suite is ready: `flutter test integration_test/photo_studio_test.dart -d <serial>`. It runs inside Lumora only, uses embedded project fixtures and private QA directories that it removes, and never opens the picker, the gallery, or the share sheet.

### Rendered screen review

Captured 35 Flutter renders with Plus Jakarta Sans and Material Icons: Home with recovery, the library grid and list, the actions sheet, export settings, a social export with padding, the result, and storage, in English and Indonesian, light and dark, at 390dp, plus the library, a Story export, and the result at 1180 × 820dp. Ten renders were inspected, covering every screen, both themes, both languages, and the tablet layout. Fixes from the review: the duplicate File name heading was removed, the position slider got spacing, and the recovery banner moved to the top of Home, where it was previously off screen.

### Checkpoint

- Completed: projects, autosave, recovery, library, project actions, full-resolution export, memory preflight, social sizes, export job, result, gallery and share bridges, export records, storage, EN and ID copy, tests, docs.
- Current state: everything is verified in host tests and renders. Android runtime checks are pending, so Photo Studio stays early access and is not production-ready.
- Decisions: see [decisions](DECISIONS.md) for project storage, autosave, the export pipeline, memory preflight, gallery and share, and no WebP export.
- Pending tests: run `integration_test/photo_studio_test.dart` on the device when it is idle. Manually verify Save to gallery (Android 10+), the share sheet with explicit user choice, process-death recovery, offline export, TalkBack, and frame pacing.
- Blockers: no idle Android device during this session.
- Next action: run the device suite and the manual checks, record the results here, then plan Phase 07.
