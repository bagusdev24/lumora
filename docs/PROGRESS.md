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

## Phase 07 · Product Studio and local background removal

### 07A · Repository handover and baseline · 2026-12-15

- The complete Phase 01–06 working tree was committed as `b001f46` and pushed to `origin/main` before Phase 07 edits. The working tree was clean at that checkpoint.
- The pinned Flutter suite passed all 318 tests; `flutter analyze --no-pub` reported no issues. The staged baseline diff check found one existing trailing space in `assets/fonts/OFL.txt`; the license text was preserved in the checkpoint.
- The existing project manifest is schema 1 and accepts only `studio: photo`. Project copies, atomic manifest replacement, recovery markers, and thumbnail storage are implemented in `lib/projects`. Product projects will need an explicit versioned extension that continues to load Photo projects.
- The existing full-resolution export plans output geometry and runs pixel rendering in a worker isolate. Product composition must use original pixels and a real mask through this path; preview-only rendering would not meet the export contract.
- `integration_test/photo_studio_test.dart` uses embedded fixtures and private QA directories. Android runtime verification remains pending; no device interaction was performed during this handover.
- Model and runtime research is in progress. No model, weight, inference runtime, or Product Studio action has been enabled yet.

### 07B · Model and runtime research

- [Primary-source research](PRODUCT_STUDIO_MODEL_RESEARCH.md) shortlisted U²-NetP with ONNX Runtime Android for a technical proof. The maintainer explicitly applies Apache-2.0 to released models, but the DUTS training-data provenance leaves commercial product distribution unresolved. No model has been selected for bundling.
- No checkpoint has been downloaded or inferred, so model quality, CPU latency, memory, input/output tensors, and Android compatibility remain unverified. The Product Studio action stays unavailable.

### 07D · Independent mask core

- Added a pure-Dart alpha-mask document that retains the original AI mask and normalized erase/restore strokes separately. It resamples the original mask for output dimensions and supports path interpolation, brush hardness, undo, redo, and reset. Input dimensions and stroke coordinates are validated. A full 100-stroke history refuses a new operation instead of silently dropping an edit.
- Added a versioned binary mask store for original and refined masks in project-owned directories. Reads reject corrupt dimensions and checksums; writes reject linked mask destinations and invalid project IDs. Five mask behavior tests and four file storage tests passed. This is a host-tested core only; brush history, model version, the project manifest, inference, UI, and export are not yet connected. It does not establish real background removal.

### 07C · Local model proof of concept

- With user approval for internal testing only, downloaded the [author-linked U²-NetP checkpoint](https://drive.google.com/file/d/1rbSTGKAE-MTxBYHd-51l2hMOQPT_7EPy/view?usp=sharing) into Git-ignored `.experiments/models`. The official source checkout is pinned at `ac7e1c817ecab7c7dff5ce6b1abba61cd213ff29`. The checkpoint is 4,683,258 bytes with SHA-256 `e7567cde013fb64813973ce6e1ecc25a80c05c3ca7adbc5a54f3c3d90991b854`.
- `tool/product_model_poc.py` loads only a tensor state dictionary (`weights_only=True`), exports the first mask output as ONNX opset 17, checks the ONNX graph, and compares PyTorch with ONNX Runtime CPU. The converted graph is 4,619,392 bytes, SHA-256 `a068639f9ea58c8dc4822a1a4130c4f1d95728e785a5c23b942bef4720580c02`. Input is float32 `[1,3,320,320]`; output is float32 `[1,1,320,320]`. No model artifact entered Git, app assets, APK, or AAB.
- Host PoC: macOS, CPU, four runtime threads, PyTorch 2.5.1, ONNX 1.17.0, ONNX Runtime 1.19.2. ONNX Runtime session initialization took 34.00 ms after the PyTorch load/export process; model load took 120.64 ms. On four project-owned 512px illustrations, warm inference medians were perfume 533.22 ms, food 408.42 ms, car 460.41 ms, flowers 396.21 ms. Maximum absolute ONNX/PyTorch raw-output difference was under 0.0001. The process peak RSS was 1,256,210,432 bytes, **including PyTorch model loading and ONNX conversion**; it is not ONNX-only or Android memory. The fixture preprocessing uses Pillow bilinear resize rather than the upstream scikit-image resize, so it is a technical comparison, not a production-quality benchmark.
- Four generated masks and the source illustrations were visually inspected. Perfume detects the bottle but merges its cast shadow; transparent glass is treated largely as opaque. Food selects the central plate and food while missing other food objects. Car selects the main silhouette with a faint shadow/structure ghost. Flowers selects the two largest blooms but loses fine foliage and ribbon. No annotated ground-truth masks were available, so no accuracy metric is claimed. Packaging, electronics, shoes, clothing, low-contrast objects, and Android CPU behavior are still untested.
- Status required by the user: `MODEL_TECHNICAL_STATUS=EXPERIMENTAL`, `COMMERCIAL_LICENSE_STATUS=PENDING`, `MODEL_DISTRIBUTION=BLOCKED`, `PRODUCTION_FEATURE=DISABLED`.
- A separate ONNX-only host process (no PyTorch import or conversion) measured 62.61 ms session creation, 325.62 ms first inference, 384.10 ms warm median, and 484,753,408 bytes process peak RSS for the perfume fixture. This is a macOS process-level peak, not model-only allocation or Android memory.
- The debug APK built and `apksigner verify` passed. Its size was 231,164,018 bytes, effectively the Phase 06 baseline; archive inspection found no U²-Net, ONNX, or experiment files. No model runtime was added to the app.

### 07E · Independent composition core

- Added a pure-Dart compositor that consumes the original RGBA pixels and a real alpha mask, retains transparency, blends against solid colors, linear gradients, and an imported pixel buffer, and uses a normalized product position/scale/rotation transform. A mask-derived shadow supports opacity, color, offset, and bounded separable softness. Foreground sampling uses bilinear, alpha-aware interpolation. Seven focused pixel tests passed.
- This core is not yet wired to the editor, project storage, or export. The imported background still uses nearest-neighbor sampling, and large compositions need profiling and memory preflight before any Product Studio action is enabled.
- `tool/benchmark_product_composition.dart` measured a synthetic 512px foreground and mask rendered onto a 1080×1080 gradient with a soft shadow on the development Mac. Four runs, warm median of the final three: 183 ms with Dart AOT, 229 ms with `dart run` JIT. AOT reported 22,790,144 bytes **current** RSS after the loop, not peak memory. These numbers exclude image decoding, mask refinement, and encoding; Android performance remains unknown.

### 07G · Template definitions

- Added 12 original, versioned, typed product template directions with stable `product.*` IDs separate from the Photo preset catalog. Each defines dimensions, background, transform, and shadow using only operations implemented by the composition core. Three host tests cover unique IDs, Clean Commerce pixel output, and execution of every definition against user-provided pixels. Template UI, immutable project snapshots, and export use are pending.

### Phase 07 checkpoint verification

| Check | Actual result |
| --- | --- |
| `dart format --set-exit-if-changed lib test tool` | Passed; 104 files checked, zero changed. |
| `flutter analyze --no-pub` | Zero issues. |
| `flutter test --no-pub` | All 337 tests passed. |
| `flutter build apk --debug --no-pub` | Passed; 231,164,018 bytes. |
| `flutter build apk --release --split-per-abi` | Passed; ARM64 20,677,177 bytes, ARMv7 18,542,981 bytes, x86_64 21,978,465 bytes. Release remains debug-signed and is not distributable. |
| `apksigner verify` | Passed for debug and ARM64 release APKs. |
| Model exclusion | `.experiments/` is Git-ignored. Archive listing found no U²-Net, ONNX, or experiment paths in ARM64 release. |
| Release permissions | `aapt2 dump permissions` shows only the AndroidX dynamic receiver permission; no network permission. |
| `git diff --check` | Passed for tracked changes. |

Android runtime, Product Studio screens, model integration, Product project manifests, and Product export remain unverified or unimplemented. This checkpoint is **not** Phase 07 acceptance or production readiness.

### 07F–07H · Manual Product Studio (Claude Code continuation) · 2026-12-16

Handover: baseline re-verified before edits (`flutter analyze` 0 issues, 337 tests passed). Codex's uncommitted Phase 07 work was preserved and extended, not replaced.

Checkpoint A, domain and persistence (host-tested, TDD):

- `product_mask.dart`: the rasterizer now visits only each stroke's padded bounds (verified pixel-identical to the per-pixel reference). A full history flattens the older half into a `base` raster at the session's working size; restore still targets the original coverage.
- `product_segmentation.dart`: replaceable provider boundary. Effective alpha is `sourceAlpha × coverage / 255`; coverage never contains source alpha, so it is applied once and restore cannot reveal transparent source pixels. The app's provider is `UnavailableSegmentation`.
- `product_edit.dart`, `product_render.dart`: immutable, validated edit with an immutable template snapshot; one `renderProduct` contract for preview, thumbnails, and export; export planning decodes only the drawn size.
- `product_mask_store.dart`: LMSK v2 document (original, optional base, strokes, trailing checksum) in revisioned `mask-<id>.lmsk` files.
- Project schema 2 for `studio: product`; Photo manifests are still written as schema 1. Duplicate copies mask and background files. `ExportJob.product` reuses the worker isolate and platform encoder.
- `product_session.dart`, `product_autosave.dart`: bounded shared undo history; mask revision written before the manifest, old revisions removed after it.
- At this checkpoint the workspace UI, export screen, navigation, localization, visual QA, and Android were pending; see the checkpoints below.

Checkpoint B, workspace and export (07F.2–07H.2, host-tested):

- Product Studio opens from Home, the studio directory, and Quick Create into the shared import and preview screens, then `ProductWorkspaceScreen`. Reopening a product project restores its composition; an unreadable mask asks before starting a fresh one, which is not saved until the next edit.
- Mask tool: Erase and Restore, brush size and softness, one finger paints and two fingers zoom and pan, Reset mask, and an honest unavailable notice for automatic removal. Transparent PNGs start from their own alpha.
- Background, Position (canvas presets, position, size 5–300%, rotation, center snapping, Center, Fit, Reset), Shadow, Adjust (product-only Light and Color), and Templates (12 previews rendered from the person's product, Based on, Reset to template). One undo history covers all of them.
- Export: PNG or JPEG (flattened onto white or black), canvas, double, or custom size, memory preflight, then the Phase 06 result screen with Save to gallery and Share. The library labels product projects.
- English and Indonesian strings for every screen, regenerated with `gen-l10n`.

### 07I.1 · Visual QA · 2026-12-16

Captured 40 Flutter renders with Plus Jakarta Sans and Material Icons through a temporary scratch harness (not in the repository), using synthetic 900 × 1200 product images drawn in code: a transparent PNG bottle and an opaque one on a backdrop with a real erase stroke. Configurations: English light and Indonesian dark at 393dp, English light at 840 × 1180dp, Indonesian light landscape at 852 × 393dp, and English dark at 1180 × 820dp; each covers preview, mask, all five other tools, and export. Seventeen renders were inspected across three capture runs, covering every configuration and screen. Separately, `test/product_responsive_test.dart` checks nine sizes from 320dp to 1180dp at 200% text for overflow and tap-target guidelines.

Fixes from the review, each with a failing test first:

- The export preview showed the 512 px library thumbnail, soft at tablet width and empty until that thumbnail existed. It now renders from the saved state at 1,280 px through `renderProduct`, with a progress bar until it is ready.
- A thumbnail requested while another was rendering was dropped, so the saved thumbnail could stay one edit behind. Autosave now renders the latest pending state after the current one.
- Product and Photo projects looked identical in the library. Product cards now start their subtitle with the Product label.

Left as known issues: the floating canvas controls overlap the lower-left of the canvas at short heights, and Indonesian uses Bayangan for both the drop shadow and the tonal Shadows slider.

### 07I.2 · Performance and security · 2026-12-16

`tool/benchmark_product_studio.dart`, AOT on the development Mac (Apple Silicon, Dart 3.14.3), synthetic product and 160-point full-width strokes. Host numbers only; Android is unmeasured. Medians of warm runs:

| Measurement | Before | After |
| --- | --- | --- |
| Mask, 1 stroke, 768 × 1024 | 38.3 ms | 12.6 ms |
| Mask, 20 strokes, 768 × 1024 | 229.0 ms | 126.9 ms |
| Mask, 100 strokes, 768 × 1024 | 1,031.7 ms | about 615 ms |
| Mask, 100 strokes, 1536 × 2048 | 4,023.0 ms | 2,190 ms |
| History flatten at 101 strokes | 2,058.9 ms | about 1,150 ms |
| Encode flattened document (3.1 MB) | 150.5 ms | 14.6 ms |
| Recovery: decode and preview mask | 613.9 ms | about 350 ms |
| Composition preview 576 × 720 | 349.2 ms | 212.4 ms |
| 12 template previews at 240 px | 766.5 ms | 790.8 ms |
| Export render 1080 × 1350 / 2160 × 2700 / 3277 × 4096 from 12 MP | 461 / 2,024 / 4,404 ms | 458 / 1,359 / 3,183 ms |

The rasterizer now compares squared distances against the radius, uses precomputed pixel coordinates, and fills a constant initial coverage directly; pixel output still matches the reference rasterizer. The document encoder writes the checksum in place instead of copying the buffer through a list. The LMSK codec moved to pure-Dart `product_mask_codec.dart` and `product_edit.dart` now depends on `package:meta`, so the product domain compiles with `dart compile exe`. Export plan peaks are 26, 104, and 239 MB; benchmark max RSS was 230 MB.

Security self-review is recorded in [security](SECURITY.md#phase-07-manual-product-studio-review--2026-12-16). No new finding required a code change.

### 07J.1 · Final verification · 2026-12-16

| Check | Actual result |
| --- | --- |
| `dart format --set-exit-if-changed lib test tool` | Passed; 125 files, zero changed. |
| `flutter analyze --no-pub` | Zero issues. |
| `flutter test --no-pub` | All 395 tests passed. |
| `flutter build apk --debug --no-pub` | Passed; 231,392,550 bytes. |
| `flutter build apk --release --target-platform android-arm64` (with pub) | Passed; 21,201,349 bytes (+524,172 over the 07 checkpoint). Debug-signed, not distributable. |
| `apksigner verify` | Passed for the ARM64 release APK. |
| Model exclusion | No ONNX, model, U²-Net, or `.experiments` paths in the release archive; no `integration_test` plugin. |
| Release permissions | Only the AndroidX dynamic receiver permission; no network permission. |
| `git diff --check` | Passed for tracked changes. |

Android: not run. The handover requires explicit confirmation before using the personal test phone, and none was given, so every Product Studio device check in [device QA](DEVICE_QA.md#phase-07-product-studio-checks-pending) is pending.

### 07J.2 · Documentation and blockers

Updated project context, decisions, design system, security, device QA, known issues, asset licenses, roadmap, skill routing, and the changelog. Blockers: automatic background removal stays disabled (`MODEL_TECHNICAL_STATUS=EXPERIMENTAL`, `COMMERCIAL_LICENSE_STATUS=PENDING`, `MODEL_DISTRIBUTION=BLOCKED`, `PRODUCTION_FEATURE=DISABLED`), and Android runtime verification needs a confirmed, safe device session. Nothing was committed or pushed.

## Phase 07Q

### 07Q-A–B · Handover and review

Started at clean c31e51e. Reproduced 395 passing tests with pinned Flutter 3.50.3. Counted 13 studio definitions and verified the 15 executable photo presets and 12 product templates. The baseline analyzer overlapped the first red test, so only the final clean analysis is reported. No confirmed P0 data loss or critical security issue in this review.

### 07Q-C–D · Rendering and memory

- P1 responsiveness: the workspace synchronously flattened history on stroke 101. A worker now computes it while the workspace displays progress and guards navigation. Changed or disposed sessions reject late commits.
- P2: each interactive edit replayed all strokes. A single unrounded coverage checkpoint now reuses matching prefixes (see Decisions). Publication checks after image upload discard superseded results. Decode and upload resources are released on exceptional paths.
- P2: mask size multiplication could overflow before allocation. Division guards reject excessive dimensions.
- The full render path remains the reference for project thumbnails and export. Tests compare cached bytes across soft erase/restore, consolidation, undo/redo, reset, resizing and source replacement. Four controller sessions each queue 20 requests and verify the latest cutout and partial alpha. This is not a leak profile.

Apple Silicon macOS, Dart 3.14.3 AOT, synthetic 160-point strokes, 768 × 1024, hardness 0.6. Run the compiled tool with `--cache`. One warmup and median of three worker calls per case, including isolate transfer. Compare a cold full replay with applying the final stroke to its cached prefix in the same run.

| Strokes | Replay ms | Append/redo ms | Undo ms |
| --- | ---: | ---: | ---: |
| 1 | 11.3 | 11.5 | 4.9 |
| 20 | 129.3 | 11.6 | 122.2 |
| 100 | 622.5 | 13.4 | 620.2 |

500 consecutive commits including consolidation at a smaller 96 × 128 preview and 128² working size took 655.4 ms total. Cache benchmark process peak RSS was 75,874,304 bytes. No frame-rate inference. These timings preceded a final empty-suffix allocation shortcut.

The separate original AOT suite ran before and after implementation. Baseline overlapped other host jobs. The uncached 100-stroke replay varied from 1628.7 to 618.1 ms, so these runs cannot isolate a cache speedup. Post-change reference timings in ms were 1125.7 for consolidation, 14.7 for consolidated encoding, 348.2 for recovery including rasterization, 213.9 for 576 × 720 composition, 370.8 for twelve 240px template previews and 354.5 / 1324.3 for 1080 × 1350 / 2160 × 2700 export rendering. Suite peak RSS was 229.5 MB. Full session memory growth under repeated export, background replacement and cancellation remains unprofiled.

### 07Q-E–G · UI, persistence and security

P2 overlap reproduced by rectangle assertions. The mask toolbar now reserves a 48dp row or rail. P3 Indonesian labels now distinguish Area gelap and Bayangan produk. Regenerated localizations. Ten sizes from 320 × 520 through tablet and landscape passed the responsive tests at 200% text.

Captured 21 Flutter renders and reviewed 21 scaled previews under ignored `build/shots/` with a temporary harness, project fonts and synthetic fixtures. Covered English light, Indonesian dark, Indonesian light and English dark across landing, editor, disabled automation, brush, toolbar, background, transform, shadow, adjustments, templates, reopened project, export and result. Three loading captures were revisited after settling. The shortest layout still has limited canvas height and truncated toolbar text. Reopen was a normal saved project, not Android process recovery.

Existing project and export tests cover schema compatibility, revision publication, concurrent edits, duplicate ownership, corrupt masks, symlinks, interrupted creation and decoded PNG pixels. Added white JPEG matte coverage alongside black. The host encoder supports PNG only. Native JPEG encoding and metadata need Android verification.

### 07Q-H · Android

No device interaction. Personal phone confirmation was absent. Phase 05–07 device QA remains pending, including native gallery, sharing, TalkBack, process death and mobile profiling. Model status remains EXPERIMENTAL, commercial license PENDING, distribution BLOCKED and production feature DISABLED.

### 07Q-I · Verification

Pinned SDK formatting (125 files unchanged), analysis (zero issues), 402 tests, debug build, split release build, standalone ARM64 release build and Git whitespace check passed. All five APKs under `build/app/outputs/flutter-apk/` passed apksigner verification with Android Debug certificates. Do not distribute.

| APK | Bytes |
| --- | ---: |
| app-debug.apk | 166,689,914 |
| app-release.apk (ARM64) | 21,201,349 |
| app-arm64-v8a-release.apk | 20,940,445 |
| app-armeabi-v7a-release.apk | 18,888,169 |
| app-x86_64-release.apk | 22,241,733 |

Standalone ARM64 matches the reported size. Confirmed updated Indonesian copy in all four release libraries. Release manifests request only the dynamic receiver permission. Native libraries are app, Flutter, dartjni and datastore_shared_counter. Archive checks found no ONNX, U²-Net, Python, experimental or integration-test paths. Git ignores .experiments. No commit, push or publication.

## Phase 07Q-H · PENDING_MANUAL_QA

The owner chose manual personal-phone QA and authorized Phase 08 in parallel. No ADB access to personal devices, emulator downloads or system image installation. Initial device inventory was empty. No Android interaction, device measurements, new screen captures or Android pass claims. See [manual checklist](MANUAL_ANDROID_QA.md). No confirmed Android defects yet. Runtime memory, frame timing, 100-stroke undo, native codecs, persistence under process death and system flows remain open. No production readiness claim.

Before the manual-only decision, the pinned SDK host regression run passed 402 tests. Format, analyzer, host tests, debug and split release builds, signature checks and whitespace check exited 0. A separate host-only PNG fixture check passed. The new Android product encoder integration test was analyzed but not run on Android. SHA-256 checks passed for all ten host media fixtures. The release archives contained no experimental paths, Python scripts, ONNX runtime or model files and requested no network permission. All four rebuilt APKs use debug certificates.

Under build/app/outputs/flutter-apk the debug, ARMv7, ARM64 and x86_64 split artifacts remain 166,689,914 / 18,888,169 / 20,940,445 / 22,241,733 bytes respectively. The manual package is a copy of the ARM64 split under build/manual-07Q/Lumora-07Q-arm64.apk, SHA-256 212d8194207a9bd960c1a3a7571fef0f32a04c85f3e59deef6682683d3fcbbed. The same ignored directory contains fixtures.zip and SHA256SUMS. These local artifacts are not included in Git.

Model technical status remains EXPERIMENTAL, commercial license PENDING, distribution BLOCKED and production feature DISABLED.

## Phase 08 · Social Media Studio early access

The owner authorized continuing while 07Q-H is PENDING_MANUAL_QA. See [roadmap](ROADMAP.md#phase-08--social-media-studio) and [UX references](DECISIONS.md#phase-08--mobile-design-references). No personal device, emulator installation or network feature was used.

- **08A–B** delivered normalized document coordinates, ordered layers, 60 undo steps, a viewport independent of output, shared preview/thumbnail/export painting and multiple private brand profiles. Profiles support create, edit, duplicate and delete, two logo slots, four assets, 2–8 colors and regular/bold local typography. Applying style updates the background, text and shapes in a single undo step. Insert logos separately.
- **08C–F** connected Social to existing local photo import, Post and Story composition, explicit Save, a guarded exit, schema 3 project manifests, thumbnail creation, reopening, duplication and PNG export through the Phase 06 encoder, result view and export history. Original photos and design snapshots survive profile edits. Existing Photo and Product schemas remain 1 and 2. The registry test now checks Social's exact early-access capabilities. Existing Photo and Product assertions remain.
- **08G–I** added profile controls, portrait and thumbnail sizes, layer list, order changes, duplication, deletion, translation, scaling, rotation and precision sliders. Tests exercise Post and Story through decoded PNG output, Story brand application, gesture undo/redo, reloading the manifest and an independent project duplicate. Portrait and YouTube Thumbnail are available but lack separate end-to-end export runs.
- **08J–K** fixed a profile refresh callback that returned a Future, short drags that lost the original pointer position, missing canvas semantics and truncated size text. The final scratch harness captured 11 Flutter renders, 11 reviewed including repeated initial states, under ignored `build/social/`. Covered English light editor, branding and results plus Indonesian dark at 320 × 520, 740 × 360 and 840 × 1180 with 200% text. Horizontal tool rows require scrolling. No Android screenshots.
- **Verification** pinned format check on changed code, analysis, 69 targeted tests across nine files, ARM64 release build, apksigner, archive checks and git diff whitespace checks exited 0. Tests covered the new engine, brand persistence, editor, registry and affected project and navigation paths. The 402-test baseline was run before Phase 08. No full suite rerun after Phase 08. The first manual APK and fixtures remain under build/manual-07Q. The standalone app-release.apk path now contains Phase 08.
- **08L** PENDING_MANUAL_QA. [Manual checklist](MANUAL_ANDROID_QA.md). `build/manual-08/Lumora-08-arm64.apk` is 21,464,265 bytes, SHA-256 `58adfe62ddfddc4da1594115974dcf5e87d99d32b2d1772c4ace1cfd976bfefd`. Debug certificate, no network permission, no experimental model or Python paths. Personal phone runtime, native output and resource use remain unverified. No production readiness claim. No commit, push or distribution.

## Phase 08 · Advanced Social Media Studio · 2026-12-19 (Claude Code)

Started at clean a972ba8 with 411 passing tests and no analyzer issues. Phase 09 not started.

| Step | State |
| --- | --- |
| 08A–B audit, Brand Kit | HOST_VERIFIED |
| 08C–F layers, typography, image, shape, background, snapping, groups | HOST_VERIFIED |
| 08G–H templates, persistence, autosave | HOST_VERIFIED |
| 08I transfer from Photo and Product export results | HOST_VERIFIED, including the Photo and Product result buttons and deletion of the source project |
| 08J PNG and JPEG export | PNG HOST_VERIFIED; native JPEG PENDING_MANUAL_QA |
| 08K performance, security self-review, visual QA | Host only |
| 08L handover | Android PENDING_MANUAL_QA |

Verification with the pinned SDK: format check, analyzer, 439 tests, debug and split release builds and `git diff --check` exited 0. APK signatures verify with the Android Debug certificate; do not distribute. Release manifest requests only the dynamic receiver permission. The only archive name matching the exclusion patterns is AndroidX `annotation-experimental.version`; no ONNX, U²-Net, Python or integration-test entries. ARM64 21,532,293 bytes (previous Phase 08 build 21,464,265), ARMv7 19,561,937, x86_64 22,899,117, debug 194,917,637. Manual package: `build/manual-08b/Lumora-08b-arm64.apk`, SHA-256 starting `c365e78984c7`.

Visual QA: 26 screen captures from Flutter renders and 3 template contact sheets, reviewed as composed sheets (ignored `build/social-08/`). Covered English light phone, Indonesian dark, Indonesian 320 × 520 at 200% text, English dark landscape and Indonesian dark tablet. Fixed a wrapped Indonesian thumbnail title, clipped shape labels and truncated layer names in the tablet panel. Not captured: alignment guides, error states, project library and reopened project.

Host timings, `flutter test tool/benchmark_design.dart`, Apple Silicon macOS, test engine (not AOT, not Android), median of five after warmup, 1080 × 1350 with mixed photo, wrapped text and shape layers:

| Layers | Record ms | 384 px ms | Full size ms | Snap and move ms |
| ---: | ---: | ---: | ---: | ---: |
| 5 | 0.24 | 2.3 | 16.1 | 0.10 |
| 20 | 0.55 | 4.0 | 25.6 | 0.28 |
| 50 | 1.47 | 8.2 | 43.0 | 0.45 |
| 100 | 2.35 | 14.4 | 75.0 | 0.58 |

No frame-rate claim. Memory, long sessions and repeated export were not profiled.

Not done: per-layer photo adjustments, additional font families, curved text, side-by-side template application that keeps existing content, unsaved-template thumbnails in the project library before the first save.

### Final quality gate · 2026-12-19

Verification with the pinned SDK after the gate: format check, analyzer, 456 tests, debug and split release builds and `git diff --check` exited 0. This replaces the counts and artifacts above. ARM64 21,532,293 bytes, ARMv7 19,578,321, x86_64 22,899,117, debug 194,930,836, all Android Debug signed. The release APKs request only the dynamic receiver permission; the debug APK also has Flutter's `INTERNET` permission. Manual package SHA-256 starts `8eaa800555fc`.

Found and fixed, each with a regression test:

- Multi-line text and images above 1024 px or 512 KiB were written as schema 3, which the first Social release would report as damaged. They now use schema 4.
- Export reused the editor's preview-size images. It now decodes full stored pixels and counts them in the memory preflight.
- Images could be stored or exported below their source resolution without notice. Both cases now say so.
- Review findings: a full Brand Kit could not be reloaded; a second brand did not replace the first logo; an oversized image replacement threw; a second Back could pop two screens; layer names with control characters were refused; typing a size lost the aspect ratio; lines offered an unused border color; lifting one finger of a pinch moved the layer.

Visual QA added: snapping guides, export error, project library with newer and unreadable projects, reopened project.

Host memory, desktop test engine, not Android:

- Twelve 1600 × 1600 layers decode to 117.2 MiB at full size and 48.0 MiB at the 1024 px preview size.
- 200 edit, thumbnail and export cycles (`tool/profile_design_memory.dart`): RSS 246 MiB at start, about 450–461 MiB from cycle 20 on, peak 470.7. No unbounded growth seen.
- Project library load with designs holding about 9.5 MiB of image text each (`tool/profile_design_library.dart`): see table. This is an open limit.

| Designs | loadAll ms | RSS before → after MiB |
| ---: | ---: | ---: |
| 1 | 100 | 240 → 208 |
| 10 | 670 | 207 → 294 |
| 25 | 1730 | 260 → 465 |
| 50 | 3359 | 339 → 576 |

RSS before and after includes collector noise, so read the trend, not single values.

## Phase 08C · Asset storage and memory · 2026-12-19 (Claude Code)

Started at f37281e with 456 passing tests. Committed as 29ded84.

| Step | State |
| --- | --- |
| 08C-A storage and memory audit | Baseline reproduced on the host |
| 08C-B file-backed assets, schema 5 | HOST_VERIFIED |
| 08C-C lazy upgrade of schema 3 and 4, recovery | HOST_VERIFIED |
| 08C-D outline-only project library | HOST_VERIFIED |
| 08C-E original-quality import, preview cache | HOST_VERIFIED |
| 08C-F export decoding at drawn size, preflight | HOST_VERIFIED |
| 08C-G ownership, cleanup, storage screen | HOST_VERIFIED |
| 08C-H benchmarks, 23 new tests | Host only |
| 08C-I visual QA, security self-review, builds, docs | Android PENDING_MANUAL_QA |

Host library benchmark, `tool/profile_design_library.dart`, one process per scenario, Apple Silicon macOS, test engine (not AOT, not Android). Each design holds five 1024 px PNG images (about 1.6 MiB each). "Before" ran the same fixture on f37281e. Times vary between runs: the second 50-project run is in parentheses.

| Projects | Scenario | loadAll ms | RSS growth over load MiB | Peak RSS MiB | Open one design ms |
| ---: | --- | ---: | ---: | ---: | ---: |
| 10 | before | 877 | +92.9 | 372.6 | 145 |
| 50 | before | 4,180 | +332.1 | 609.8 | 146 |
| 100 | before | 11,799 | +226.0 | 606.5 | 151 |
| 10 | after, schema 3/4 not yet opened | 456 | −9.8 | 328.4 | 277 first, 112 after upgrade |
| 50 | after, schema 3/4 not yet opened | 2,413 (1,730) | +6.9 (−31.5) | 301.1 (312.2) | 279 first, 111 after |
| 100 | after, schema 3/4 not yet opened | 5,131 | −105.6 | 339.6 | 296 first, 118 after |
| 10 | after, schema 5 | 43 | +0.7 | 216.6 | 114 |
| 50 | after, schema 5 | 79 (70) | +1.0 (+0.7) | 226.3 (235.1) | 114 |
| 100 | after, schema 5 | 93 | +10.4 | 221.4 | 113 |
| 200 | after, schema 5 | 165 | +3.3 | 234.4 | 114 |

Twelve library thumbnails (1024 px test images) decoded in 246–309 ms in every scenario; thumbnails were not changed. Negative growth is collector noise. Targets for 50 projects: load below 1 s and at least 70% less memory growth are met for schema 5 (79 ms, about 99% less growth). Designs still on schema 3 or 4 take 1.7–2.4 s until opened once.

Host editor benchmark, `tool/profile_design_memory.dart`, twelve 2400 px original PNG images, portrait 1080 × 1350, second run after the review fixes:

| Layers | Images | Previews cold / cached ms | Preview MiB | Full decode MiB | Export decode MiB 1350 / 2700 px | Render ms | Export ms 1350 / 2700 px |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5 | 5 | 299 / 14 | 20.0 | 109.9 | 2.0 / 8.1 | 33 | 66 / 124 |
| 12 | 12 | 698 / 27 | 48.0 | 263.7 | 4.9 / 19.3 | 45 | 129 / 240 |
| 50 | 12 | 694 / 25 | 48.0 | 263.7 | 4.9 / 19.3 | 132 | 142 / 240 |
| 100 | 12 | 720 / 25 | 48.0 | 263.7 | 4.9 / 19.3 | 70 | 153 / 246 |

Twenty image layers are not supported (the limit stays 12). 200 edit, thumbnail and export cycles on a 50-layer design: RSS 415.5 MiB at start, 311.8–375.5 MiB from cycle 20 on, peak 438.0 MiB; no growth. Export left no work files.

Decoder memory on the host: decoding a 6000 × 6000 image to 500 px raised peak RSS by 223 MiB for PNG and by 41 MiB for JPEG. The export preflight counts a whole original only for PNG and WebP.

Review (`code-review`, medium) found four issues, all fixed with tests watched failing first: a failed first save deleted the only copies of the images; an image picked during the first save went to the wrong folder; transfers of exports above the PNG limit failed (now a confirmed smaller copy); the preflight over-counted JPEG decoding. Also found and fixed: an empty pending folder after the first save, and repeated save failures while an image is missing.

Visual QA: 16 Flutter renders (ignored `build/social-08c/`), Indonesian light and English dark, 393 × 851: project library, upgraded legacy design, upgrade-postponed notice, missing-image banner and blocked export, export sheet with the image-inclusive memory estimate, storage screen with design images and previews. The banners and dialogs read clearly in both themes. Not captured: the smaller-copy dialog and image import on a device.

Verification with the pinned SDK: format check, analyzer, 479 tests (456 before, 23 added), debug and split release builds and `git diff --check` exited 0. All APKs verify with the Android Debug certificate; do not distribute. The release APKs request only the dynamic receiver permission (the debug APK also has Flutter's `INTERNET`). The only archive name matching the exclusion patterns is AndroidX `annotation-experimental.version`; no ONNX, U²-Net, Python, key or integration-test entries. ARM64 21,597,829 bytes (f37281e 21,532,293), ARMv7 19,627,473, x86_64 22,964,653, debug 194,971,119. Manual package: `build/manual-08c/Lumora-08c-arm64.apk`, SHA-256 starting `822dc17ba673`.

## Phase 09 · Campaign Studio · plan · 2026-12-19 (Claude Code)

Started at 509997e (equal to origin/main) with 479 passing tests, verified. Campaign Studio is `StudioId.campaign`, already registered (in development); the studio count stays 13.

Research (official help pages, 2026-12-19): Canva Bulk Create and Adobe Express Bulk create both build the template first, map one column per field and one row per design, and offer a CSV with the headers filled in. Both cap a batch (Adobe: 99 variations; Canva Sheets: 300 rows). Both treat image URLs as text, so images are assigned separately. Lumora follows the same shape offline: typed fields, a header-only example, bounded rows, and images picked through media import.

Architecture, reusing the Social engine:

- A campaign is a folder `campaigns/<id>/` beside `projects/`, holding `campaign.json` (campaign schema 1, atomic writes) and an `AssetVault` (`assets/`, `previews/`) for product photos and brand logos. No images in JSON.
- Generation binds a pack layout to one product and one format, then publishes an ordinary Social project (schema 5) with its own copies of the images. Generated designs are edited in the existing Social editor, and stay valid when the campaign is deleted. Social schema 5 is unchanged.
- Each job item has a stable id (product, pack, format) and reserves its project id before work starts. `ProjectStore.create` gains an optional id, so a retry after an interruption finds the published project instead of creating a second one.
- One render at a time. The queue persists each transition. On reopen, a running item becomes interrupted and nothing resumes without the person.
- Edits are detected by a fingerprint of the generated page. Regenerating an edited design needs confirmation.
- Export calls `exportDesign` sequentially, then renames to safe unique names inside a per-run folder. The ZIP is stored (no compression), streamed file by file, published only when complete, and shared through the existing single-file share contract.

Milestones: 09A model, 09B brief and catalog, 09C CSV, 09D binding and brand, 09E packs and formats, 09F review and editing, 09G queue and recovery, 09H storage, 09I export and ZIP, 09J UI, 09K benchmarks, security and visual QA, 09L verification and docs. The first slice: one product, three formats, editable designs, persistence, sequential export.

### 09 checkpoint · Campaign Studio · 2026-12-19 (Claude Code)

Status: HOST_COMPLETE, Android PENDING_MANUAL_QA. Committed as 155a5c3.

Implemented in `lib/campaign/` (16 files) with small, additive engine changes:

- Model and storage (09A, 09H): `campaign_model.dart` (campaign schema 1, limits: 200 products, 12 packs, 8 sizes, 240 designs, confirmation above 24), `campaign_store.dart` (staging then rename, atomic manifest writes, 4 MiB manifest cap, per-campaign serial saves, sweep of abandoned staging folders, damaged and newer-version reporting, duplicate, delete, unreferenced-asset cleanup). Photo schema 1, Product 2 and Social 3, 4 and 5 are unchanged.
- Brief and catalog (09B): objective, business, call to action, contact, promotional text, description, terms, currency (IDR, USD, SGD, MYR, EUR) and dates. Products: name, SKU, category, description, price and promotional price in minor units, photo, availability, badge text and call to action. Search, category filter, sort, multi-select delete, duplicate. Currency is locked once products have prices.
- CSV (09C): `campaign_csv.dart`, RFC 4180 with BOM, quoted line breaks, record line numbers, 512 KiB and 500 rows. Values are text only: formulas are not evaluated and URLs are not fetched. Paste from clipboard, copy the example, row-by-row preview with reasons, merge by SKU when asked. A file picker is DEFERRED (needs a native change that cannot be device-verified now).
- Binding and brand (09D): `campaign_binding.dart` fills named template slots, applies a brand snapshot (colors and a logo copied into the campaign), shrinks overflowing text to at most 70% and marks the design "text fitted"; text is never cut. Badge precedence: product promo text, then "Save N%" (floored, at least 1%), then the pack default.
- Packs and sizes (09E): `campaign_packs.dart`, 12 original procedural packs with per-family rectangles (square, portrait, story with safe zones, wide). Presets for every Social format plus custom sizes within the Social canvas limits.
- Generation and recovery (09F, 09G): `campaign_queue.dart` runs one design at a time, reserves and persists each project id before work, pauses or cancels between designs, maps failures to codes, and stops as interrupted when the campaign cannot be saved. On load, a running design returns to the queue and the job is marked interrupted; nothing resumes without the person. `campaign_generator.dart` publishes an ordinary Social schema 5 project with its own image copies and a thumbnail; a retry adopts an already published project. Edits are detected by page fingerprint; regenerating or removing an edited design asks first, and removing keeps the edited project in Projects.
- Export (09I): `campaign_export.dart` exports sequentially through `exportDesign` into `exports/campaign-<name>-<time>[-n]/<size>/`, with safe unique names and no overwrite. Optional stored ZIP (`zip_writer.dart`, CRC-32, no ZIP64, written to `.part` and published only when complete). Save to gallery and ZIP share use the existing channel; Lumora says it opens the share sheet and does not post.
- UI (09J): campaign library (search, sort, rename, duplicate, delete, damaged list), the campaign hub (Setup steps, Results with filters, grid or list, selection, regenerate, remove), plan review with blocked combinations and storage, progress with real counts, design preview with Edit in Social Studio and an independent copy, export settings and summary. Entry from Studios → Campaign Studio (early access, `StudioCapability.batchDesign`). 251 new strings in English and Indonesian.

Engine changes: `TemplatePage` is public with optional slot names; `DesignRenderer.textHeight`; `AssetVault.copyFrom`; `ProjectStore.create` and `ProjectLibrary.create` take an optional reserved id; `ExportPlatform.shareArchive` (Android passes `application/zip` to the existing share method; no Kotlin change).

Verification (host): `dart format` clean, `flutter analyze` no issues, `flutter test` 570 passed (479 before the phase). New tests (91): model 14, binding 14, store 8, generation 12, export and ZIP 11, CSV 18, plan 5, UI 9. The UI tests drive Studios → Campaign Studio → new campaign, and plan → generate → results → export with real files, and check every campaign screen for overflow at 320 dp and 1024 dp with 200% text, plus contrast and tap-target guidelines on setup.

Defects found by the new tests and fixed: the library refresh passed a Future to `setState`, so the list never refreshed and showed a save error; the progress bar's semantics value was text and asserted; an export folder that could not be made left the export screen unclosable; two dialogs disposed their text controllers while still animating; the brief overflowed at 320 dp; pack tiles overflowed at 200% text; the storage estimate's 160 KiB per-design reserve was unverified and too small (now an upper bound of 640 KiB, see decisions).

Benchmarks (host, `flutter test tool/profile_campaign.dart`, macOS desktop test engine, not Android). Inputs: 2400 × 3000 JPEG (0.6 MB, via `sips`), 2400 × 3000 PNG (0.7 MB), 4000 × 5000 transparent PNG (2.6 MB). Previews are made on adoption as the photo picker does.

| Workload | Generate | Per design | Export PNG | ZIP | Peak RSS |
| --- | --- | --- | --- | --- | --- |
| 1 × 3 JPEG | 349 ms | 116 ms | 3 files, 456 ms | 22 ms | 377 MB |
| 5 × 3 PNG | 1,111 ms | 74 ms | 15 files, 2.7 s | 48 ms | 374 MB |
| 10 × 5 JPEG + PNG | 3.8 s | 75 ms | 50 files, 8.7 s | 171 ms | 401 MB |
| 20 × 3 mixed with 20 MP PNG | 4.6 s | 76 ms | 60 files, 11.6 s | not run | 427 MB (setup) |
| 3 × 3 transparent 20 MP PNG | 690 ms | 76 ms | 9 files, 2.6 s | 32 ms | 294 MB |

Disk per design beyond image and preview copies: 52–62 KiB measured. A full-bleed design of random pixels measured 181 KiB (test). Cancel stopped 1 ms after the request with 2 of 18 done. Loading 6 campaigns: 15 ms. Three generate, export and delete cycles of 5 × 3 ended at 193, 205 and 189 MB RSS; no growth trend across three cycles, which does not prove the absence of leaks. Process max RSS 428 MB. Baseline engine RSS was 304 MB.

Visual QA: three capture runs of 60 Flutter renders each (12 screens × 5 configurations) with Plus Jakarta Sans and Material Icons, under ignored `build/campaign-09/`: English light 393 × 851, Indonesian dark 393 × 851, Indonesian light 320 × 568 at 200% text, English dark landscape 852 × 393, Indonesian light tablet 1180 × 820. Reviewed as contact sheets: all five configurations (60 screens) in the second run, the 200% sheet and one tablet screen again after fixes. Fixes from review: floating buttons outside the design system replaced by bottom action buttons; bottom actions capped at 640 dp on tablets; tabs scroll at large text instead of truncating; prices no longer break across lines. Open: results thumbnails are small at 200% text in 320 dp; filter rows scroll horizontally.

Cross-studio: product photos come from the shared photo picker, which also reaches Photo and Product exports saved to the gallery. Direct import from a project is DEFERRED. Generated designs open in the Social editor and appear in Projects.

Builds and APK: see the 09L entry below.

### 09L · Builds and APK · 2026-12-19

- `flutter build apk --debug --no-pub`: built, 195,266,421 bytes.
- `flutter build apk --release --split-per-abi` (with pub, so `integration_test` is left out; no `IntegrationTestPlugin` in the dex): arm64-v8a 22,516,377 bytes, armeabi-v7a 20,644,325, x86_64 23,948,737.
- ARM64 against the 08C APK (21,597,829): +918,548 bytes (+4.3%). `libapp.so` +917,504 (Campaign Studio code and 502 strings), Material Icons +1,045. No new assets, native libraries or models.
- Signatures verify (APK Signature Scheme v2) with the Android Debug certificate: not for distribution. Release permissions: only the AndroidX `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; `INTERNET` appears only in the debug APK (Flutter tooling). Manifest, Kotlin, pubspec and lockfile unchanged.
- Manual QA copy: `build/manual-09/Lumora-09-arm64.apk`, SHA-256 `8f79d31117a948c5f88c6503a000b5b1a266bfa1d90303c424ad6740da3d8fd3`.
- `git diff --check` clean. Android runtime: PENDING_MANUAL_QA (no device or emulator used).

### 09 handover audit · 2026-12-20 (Claude Code)

Scope: repository state, source against the 09A–09L criteria, documentation. No feature code changed, no build, no benchmark, no device access.

- Git: Phase 09 is one commit, 155a5c3 (55 files: 16 in `lib/campaign`, engine changes, localizations, 8 test files, benchmark, docs). `main`, `origin/main` and the remote branch were all at 155a5c3, with a clean tree before this audit.
- Rerun at 155a5c3: format clean, `flutter analyze` no issues, `flutter test` 570 passed.
- APK `build/manual-09/Lumora-09-arm64.apk`: 22,516,377 bytes, SHA-256 matches the 09L entry. No file in `lib`, `assets`, Android `main` or `pubspec.yaml` is newer than the APK. It is ignored by Git and debug-signed.

| Capability | State |
| --- | --- |
| Campaign model, storage, brief, catalog, CSV paste | IMPLEMENTED, HOST_VERIFIED |
| Binding, brand snapshot, 12 packs, 8 sizes per campaign | IMPLEMENTED, HOST_VERIFIED |
| Sequential queue, pause, cancel, retry, interrupted-run recovery | IMPLEMENTED, HOST_VERIFIED; real process death PENDING_MANUAL_QA |
| Image ownership (each design copies its images) | IMPLEMENTED, HOST_VERIFIED |
| PNG batch export and ZIP | IMPLEMENTED, HOST_VERIFIED; Android encoder PENDING_MANUAL_QA |
| JPEG batch export, gallery, ZIP share | IMPLEMENTED; output PENDING_MANUAL_QA (the host has no JPEG encoder or gallery) |
| Bilingual responsive UI | IMPLEMENTED, HOST_VERIFIED; TalkBack PENDING_MANUAL_QA |
| PNG decoder memory, speed and heat on a device | PENDING_MANUAL_QA (09.6, 09.15) |
| CSV/XLSX file picker, cross-studio import, multi-file share, background generation | DEFERRED, see the [backlog](ROADMAP.md#phase-09-backlog) |
| Automatic background removal (Phase 07) | BLOCKED by the model license |
| Store distribution | BLOCKED: no release signing |

Found by reading the source: a design adopted after an interrupted run loses its "text fitted" mark and may lack a thumbnail, and `pubspec.lock` is not in Git. Both are handled in the next entry.

### 09 final stabilization · 2026-12-20 (Claude Code)

- Lockfile: root `pubspec.lock` tracked (3c8651b), other `*.lock` files still ignored. All hosted packages come from pub.dev. `flutter pub get --enforce-lockfile` passed here and in a clean local clone, with the file unchanged.
- Recovery, reproduced with real files and a fresh load (`test/campaign_recovery_test.dart`). Cause: what a design should look like was recorded only after it was published. Symptoms after a stop in between: the "text fitted" mark was lost; a missing thumbnail was not redrawn; an edit made before resuming was taken as the generated page, so removing the item deleted the person's work; and after a failed save the item stayed "running" in memory, so the run could not be resumed without reopening the campaign.
- Fix: the queue saves the fingerprint and the mark with the project id reservation, before publishing (same fields, campaign schema 1 unchanged). Adoption keeps them and draws only a missing thumbnail. Edits are also detected on unfinished items. A failed save returns the item to the queue. A design that cannot be prepared fails alone.
- Verification (host): format and analyze clean, 578 tests passed (570 + 8). `project_autosave_test.dart` failed once when two test processes ran at the same time (fixed 120 ms wait); it passed 5 of 5 alone and in the full run.
- APK: `build/manual-09/Lumora-09-arm64-r2.apk`, 22,516,377 bytes, SHA-256 `0bc3a08d472a5a2ced1b2ef7e8aa5f7c8bd4cb35ec2afe122e89a3087b6ab8d9`, debug-signed, for manual QA instead of the first copy. Android stays PENDING_MANUAL_QA.
- Status: PHASE_09 = HOST_COMPLETE, PHASE_09_STABILIZATION = HOST_COMPLETE, ANDROID = PENDING_MANUAL_QA, DEPENDENCY_REPRODUCIBILITY = VERIFIED, PHASE_10 = NOT_STARTED.

## Phase 10A · Multimedia research and foundation · 2026-12-20 (Claude Code)

Started at bd8fb8e with a clean tree, 578 passing tests and the r2 APK checksum verified. Not committed.

- Researched: engines, licenses, formats, storage, preview, export, security and interface direction in [multimedia engine research](MULTIMEDIA_ENGINE_RESEARCH.md). Proposed engine: Media3 1.11.1. The dependency is not added.
- Implemented: `lib/multimedia` (timeline, codec report, export checks, job state, bridge) and `MultimediaChannel.kt`, a read-only codec query on platform APIs. No screen, studio capability, permission, dependency or project schema changed.
- Verification (host): format and analyze clean; 32 new tests. The release ARM64 build succeeded, so the Kotlin code compiles: 22,516,377 bytes, unchanged. Three Dart fixes came after that build; the app does not use those files yet.
- Review found and fixed: a late cancel threw, a failed codec query looked like an unsupported device, and large speed ratios could overflow. It also found that device test commands can uninstall Lumora and erase its projects; the warning is now in [device QA](DEVICE_QA.md).
- Corrected the Phase 09 manual checklist, which still pointed at the APK before the recovery fix.
- Status: PHASE_10A = HOST_COMPLETE, MEDIA3 = PENDING_OWNER_APPROVAL, ANDROID = PENDING_MANUAL_QA, PHASE_10B = NOT_STARTED.

## Phase 10B · Video Studio core · 2026-12-20 (Claude Code)

Started from f6a62ea (the local 10A commit). Not committed: the owner reviews it first.

- Implemented: import, metadata review, playback, trim, split, reorder, duplicate, delete, several clips, crop, quarter turns, canvas, volume, undo and redo, autosave, library integration, MP4 export with verification, gallery saving and sharing. Structure: [project context](PROJECT_CONTEXT.md#phase-10b--video-studio). Choices: [decisions](DECISIONS.md#phase-10b--video-engine). Gaps: [known issues](KNOWN_ISSUES.md).
- Verification (host): format and analyze clean, 725 tests passed in one run (baseline 610). The release build compiles the Kotlin code. **Nothing has run on Android.** The video engine in the tests is a stand-in.
- Trim privacy: the file check refuses a real MP4 whose trim is only an edit list (2.07 s hidden) and accepts the two ordinary fixtures. Lumora's own export has not been checked this way yet (10.6, 10.7).
- Visual QA: 73 Flutter renders (phone, 320 dp, landscape, both tablet orientations, 200% text, light, dark, en, id) reviewed on contact sheets. Fixed: two crop shapes shown as selected, landscape tool panels below the fold, selected chips invisible on the dark panel, empty space around the review picture, weak retry outline. Widget tests also found that the review opened scrolled down and that a file that never finished reading trapped the person; inspection now stops after 30 s.
- APK: `build/manual-10b/Lumora-10b-arm64.apk`, 23,662,582 bytes, **+1,146,205** over Phase 09 r2 (budget +3 MB), SHA-256 `4df41deec367f16def275987e99dd1fcbda57446f83bbc77d1fa80e7772867f5`. Debug-signed with the same key and version code. No new native library. The only permission is AndroidX's own `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. `pubspec.lock` unchanged.
- Not measured: playback smoothness, export speed, memory, heat and battery. They need a phone.
- Status: PHASE_10A = COMMITTED, PHASE_10B = HOST_COMPLETE, ANDROID = PENDING_MANUAL_QA (10.1 to 10.24), PHASE_10C = NOT_STARTED.

## Phase 10B quality gate · 2026-12-20 (Claude Code)

Focused audit of the code above, on the host only. Self-review, not an independent audit. Severity: **high** = lost work, footage that could leak or a feature that stays broken; **medium** = wrong result or wasted resources; **low** = cosmetic or unlikely.

| # | Severity | Finding | Evidence | Fix |
| --- | --- | --- | --- | --- |
| 1 | High | An export record or a rename made from an older copy of the project could overwrite a newer saved edit. Closing then deleted files that edit needed | Failing test | `ProjectStore.update` changes the manifest as it is on disk, in the project's write queue |
| 2 | High | The MP4 check accepted an edit list that claims to run past the end, repeated or still edits, fragments, a second index, media bytes no sample uses, and numbers that overflow | Failing tests with synthetic files | Stricter check; see [decisions](DECISIONS.md#phase-10b--trim-privacy) |
| 3 | High | A file that blocks Android's parser blocked every later import or export until restart | Read in code | `MediaWorker`: timeout, fresh thread, at most three stuck; Dart time limits on frames too |
| 4 | Medium | A second tap on Export or Add clip, while the decoder closes, opened two screens | Failing test | One visit at a time |
| 5 | Medium | Closing the player while it was opening could release the next one | Failing test | Opening waits for the close |
| 6 | Medium | After playback ended, scrubbing back would start playing | Read in code | The player pauses at the end and on every load |
| 7 | Medium | The editor kept decoders while hidden, and the filmstrip kept one during an export | Failing tests | Released when hidden or on another screen, opened again on return |
| 8 | Medium | Duplicating a video project checked no space, showed no progress and could not be stopped | Failing tests | Space check, progress, Cancel, cleanup |
| 9 | Medium | No limit for one project as a whole | Failing tests | 50 files and 8 GiB, checked before copying |
| 10 | Medium | Extra tracks or unknown data in a finished file were accepted | Failing test | Exactly one picture track, one sound track if asked for, nothing else |
| 11 | Low | Dragging a crop edge to its limit could throw, by rounding | Failing test | Tolerance |
| 12 | Low | An import went on copying after the activity was gone; a frame written late could recreate a deleted project's folder | Read in code | Both stop and clean up |
| 13 | Low | Random sample numbers spelling `loci` would reject a good export | Failing test | Location is searched only where metadata can be |
| 14 | Low | "Couldn't save" was cut off on small screens | Render | Two lines for failures |

- Checked without a defect: trims are always re-encoded (no transmux, edit-list or fallback path), split and duplicated clips share one file, schema 1 to 6 reading, newer manifests left alone, interrupted creation, missing files, canonical path checks, size, rate and bitrate asked of the encoder for the exact combination and again before the export, and no source location in the output.
- The Media3 1.11.1 muxer was read in bytecode so the stricter check does not refuse what it writes: `ftyp`, `free`, `moov` and `mdat` only, one normal edit, file cut to size. A real export still has to confirm it (10.6, 10.7).
- Verification (host): format, analyze and `git diff --check` clean; 753 tests passed in one run (baseline 725).
- Visual QA: reviewed the small-screen and landscape renders again and added 18 of error, space, save and copy states.
- APK r2: `build/manual-10b/Lumora-10b-arm64-r2.apk`, 23,728,118 bytes, SHA-256 `37971a6f1bdc77fc39ba0ac80671540c3b8093212cf5f3855e105d96bfa42d51`. Same debug key and permissions, no new dependency, `pubspec.lock` unchanged. The first APK is kept.
- Findings 3, 6 and 12 are native: the code compiles, and no host test covers them. Nothing has run on Android.
- Status: PHASE_10B = HOST_COMPLETE, ANDROID = PENDING_MANUAL_QA (10.1 to 10.28), PHASE_10C = NOT_STARTED. Not committed.

## Phase 10B Home redesign · 2026-12-20 (Claude Code)

The owner found Home odd and asked for the feel of a video editor. Home opened with a headline, a preset banner and studio cards, and put the person's projects last.

- Home now starts with New video and Photo, then Product, Social, Campaign and Presets, recent projects as a grid, and collections last. Studios stay in their tab. The layout is Lumora's own; no other app's assets or branding are used.
- Favorites replaced the app bar's profile icon, which duplicated the Profile tab. Project thumbnails fill their frame, here and in Projects.
- Tests that used the old headline or links now use the new controls. One new test checks the order, the empty state and the create tiles.
- Verification (host): format, analyze and `git diff --check` clean; 754 tests passed in one run (baseline 753). `flutter test tool/capture_home.dart` renders six variants to `build/home`; all were reviewed.
- Run one `flutter test` at a time: parallel runs in this checkout race on `build/native_assets`.
- APK r3: `build/manual-10b/Lumora-10b-arm64-r3.apk`, 23,728,118 bytes, SHA-256 `8a0d9cd4aaf89cd7db9e0d39b06fe502f63492936dfdbcfe130f3405add19d3f`. Same debug key and permissions, `pubspec.lock` unchanged. The earlier APKs are kept.
- Status: ANDROID = PENDING_MANUAL_QA (10.1 to 10.29), PHASE_10C = NOT_STARTED. Not committed.
