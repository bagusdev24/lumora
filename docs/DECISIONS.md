# Engineering decisions

## 2026-12-15 · Keep Phase 07 model proof separate from the app

The official U²-NetP model has an author statement that released weights share the repository Apache-2.0 license, but the maintainer directs users to review the DUTS training-data license separately. The official dataset source does not grant clear commercial redistribution rights for this use. With explicit user approval, a technical proof uses the author-linked checkpoint, official source at a pinned commit, PyTorch for safe state-dictionary loading and ONNX export, and ONNX Runtime CPU for host inference. Model weights, converted graphs, dependencies, and generated masks stay in Git-ignored `.experiments/`, outside assets and all APKs. Product Studio remains disabled. See [research](PRODUCT_STUDIO_MODEL_RESEARCH.md) and [progress](PROGRESS.md) for measured results.

The app-side mask, composition, and template types are independent of that model. A later approved runtime can implement the inference boundary without changing their pixel contract. Model distribution and Android integration remain separate decisions after rights and device evidence.

## 2026-12-15 · Keep the existing Material dependency

The pinned SDK flags `package:flutter/material.dart` as deprecated. Keep the existing `material_ui` dependency and remove the scaffold's unused direct Cupertino icons dependency. Theme overrides define app colors and components. Offline dependency resolution and analysis validate the selected setup.

## 2026-12-15 · Scope navigation to the guest shell

Share destination definitions and selection between the compact bar and the rail. System Back from a secondary destination returns to Workspace. Appearance selection applies to the current session. Declarative routing and localized onboarding enter in Phase 02.

## 2026-12-15 · Separate brand colors from readable actions

Glacier Primary remains the color-scheme primary. Filled buttons use Ocean Blue with Frost White in light mode and Ice Blue with Deep Glacier in dark mode. Focus, selection, navigation, and secondary text roles live in a theme extension.

References verified 2026-12-15. [Flutter ThemeExtension](https://api.flutter.dev/flutter/material/ThemeExtension-class.html), [adaptive layouts](https://docs.flutter.dev/ui/adaptive-responsive/general).

## 2026-12-15 · Gate planned studios in one registry

Use stable identifiers and an empty enablement set until real studio workflows are ready. Record planned inputs, outputs, engines, and preset categories. Record device minimums when they are verified with actual processing.


## 2026-12-15 · Native splash with one Flutter startup flow

Retain the existing activity and Flutter embedding. Use a centered rendering of the provisional mountain motif in the legacy launch drawable and API 31+ system splash theme. The normal window shares the Deep Glacier background. Flutter only shows initialization feedback while reading preferences, then resolves to language selection, the guest workspace, or recovery. Splash assets use the existing motif and no splash library.

Verified against the Android API 24 minimum and SDK 36 compile target on 2026-12-15. [Android splash screens](https://developer.android.com/develop/ui/views/launch/splash-screen), [Flutter Android splash integration](https://docs.flutter.dev/platform-integration/android/splash-screen).

## 2026-12-15 · One versioned local guest preference record

Use Flutter's maintained `shared_preferences` package with `SharedPreferencesAsync` and the default Android DataStore backend. This keeps a single Dart implementation and avoids custom Kotlin storage code or a database. A single write saves appearance, language, and completion together. Defaults cover missing and invalid fields. Malformed data, unsupported schema versions, and read failures show Retry and a session-only choice. Recovery preserves the stored record. New schema versions must add explicit decoding or migration and retain recovery behavior for records from newer builds.

Verified against the package API on 2026-12-15. [SharedPreferencesAsync](https://pub.dev/packages/shared_preferences#sharedpreferencesasync).

## 2026-12-15 · Localize with Flutter ARB and Material delegates

Use Flutter's generated localizations with the pinned SDK's standalone Material delegate support. Keep names and descriptions in translation files and retain studio IDs and capability metadata in Dart. An explicit language wins. The supported device locale is used before selection, with English as the fallback. Replay reuses the onboarding screen from Settings and writes no preferences.

Verified against Flutter 3.50.3 generation on 2026-12-15. [Flutter internationalization](https://docs.flutter.dev/ui/internationalization), [Standalone Material localization](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui#apps-that-use-gen-l10n).


## 2026-12-15 · Typed discovery catalog and local matching

Use a constant catalog with stable enum IDs for presets and collections, one collection reference per preset, and typed studio and engine references. Each preset has a schema version, category, artwork with license metadata, and development status. Its category inherits from the collection unless the preset supplies an override. Collection membership is derived from preset entries. Catalog descriptions live in ARB. Use a single studio registry for categories, media, and studio illustrations.

Search applies case folding and whitespace normalization. Every query term must match the concatenated localized fields for a result. Global search groups studios, presets, collections, and categories. A catalog entry is independent of any future executable preset definition.

Use slivers to build result rows when visible. Row text flows without fixed thumbnail-card heights. Decode grid artwork at 320px and reuse local 512px WebP artwork for previews. Draw text on themed surfaces.

Verified Flutter documentation on 2026-12-15. [Image.asset decode sizing](https://api.flutter.dev/flutter/widgets/Image/Image.asset.html), [sliver layout](https://api.flutter.dev/flutter/widgets/SliverGrid-class.html), [accessible semantics](https://api.flutter.dev/flutter/widgets/Semantics-class.html).

## 2026-12-15 · Reuse the guest preference record for favorites

Store only recognized preset IDs. Missing, retired, duplicate, and invalid IDs are handled when preferences load. Preserve theme, language, and onboarding completion in the same save. A shared inherited state makes detail, grid, and favorite routes update after the write succeeds. No new dependency or database is required. Compact and wide navigation share the same tab state.

## 2026-12-15 · Native system pickers through a small platform channel

Use `MainActivity` as a `FlutterFragmentActivity` and the AndroidX Activity Result contracts `PickVisualMedia` and `OpenDocument`. The contracts select the system photo picker on Android 11+ with SDK extension 2, the Google Play services backport on older devices, and a document picker fallback. The manifest declares the backport module and no storage or media permission. AndroidX Activity is already on the classpath through the Flutter embedding, so Phase 04 adds no Dart or Gradle dependency. `image_picker` and `file_picker` were evaluated and not adopted. Copy, size, and error classification must happen before Dart sees a file path. A typed channel keeps URIs out of Dart and out of user-facing text.

Verified on 2026-12-15 against [Android photo picker](https://developer.android.com/training/data-storage/shared/photopicker), [MediaStore.ACTION_PICK_IMAGES](https://developer.android.com/reference/android/provider/MediaStore#ACTION_PICK_IMAGES), [Storage Access Framework](https://developer.android.com/training/data-storage/shared/documents-files), and [data storage overview](https://developer.android.com/training/data-storage). The photo picker grants temporary read access that lasts until the app stops or the device restarts. SAF needs no permission, and `OpenableColumns.SIZE` may be null.

## 2026-12-15 · Copy once into private, non-backed-up storage

Copy the selected URI on a background thread into `noBackupFilesDir/session_imports/<uuid>.part`, `fsync`, and rename it to `<uuid>.media`. The copy uses the temporary grant immediately, so no persistable permission is taken. One working copy exists per import, and replacing a photo deletes the previous copy. Pre-copy checks reject declared sizes above the limit, provider image types other than JPEG, PNG, and WebP, video, audio, and insufficient free space (with a 32 MB reserve). The stream is capped at the byte limit even when the provider does not report a size. Cancellation stops the copy and deletes the partial file. `noBackupFilesDir` is private, excluded from backup, and not cleared under storage pressure the way the cache directory can be.

Ownership moves from the preview screen to the workspace. The final owner releases the preview image and deletes the copy. Project storage in Phase 06 will use a separate directory, so the launch sweep of `session_imports` cannot delete project media. Process termination leaves at most one abandoned copy, which the next launch removes.

## 2026-12-15 · Validate content and decode a bounded preview

Detect JPEG, PNG, and WebP from signatures and name HEIF, AVIF, GIF, and BMP as unsupported. Reject truncated files with structural checks: JPEG EOI, PNG IEND, and the WebP RIFF length. A tolerant decoder would otherwise render a partial image. Read EXIF orientation with bounded parsers for JPEG APP1, WebP EXIF, and PNG eXIf. Read dimensions from `ImageDescriptor` before decoding. The limits are 64 MB, 50 MP (24 MP for PNG, which cannot downscale while decoding), and 16,384 px per side. Decode one preview with a 3,072 px long edge through `ImageDescriptor.instantiateCodec`, off the UI thread in the engine. The engine applies EXIF orientation to the reported dimensions and decoded pixels. This was verified with an orientation 6 fixture in tests and on the Android 13 phone. The preview is held in memory and released with the session. The source copy is never re-encoded.

## 2026-12-15 · Geometry as canonical parameters with source mapping

Store geometry as quarter turns, a horizontal flip, a crop normalized to the transformed frame, and an aspect choice. The operation order is rotate, mirror, and then crop. Vertical flips and rotations after a flip are reduced to this canonical form, so equal results compare equal. Every rotation and flip transforms the crop, so it covers the same source pixels. `sourceRegion` maps the crop back to oriented source pixels for full-resolution rendering in Phase 06. Fixed, non-square ratios turn with the image. Original follows the rotated frame, and Free has no constraint. The minimum crop edge is 16 source pixels. Pixel tests check that `GeometryPainter` matches these semantics.

## 2026-12-15 · Session state and history

`EditorSession` owns the imported media, a bounded `EditHistory` of at most 100 geometry snapshots, the active tool, and dirty state. Snapshots are a few doubles, never bitmaps. Crop drags update a local draft and commit once at drag end. Zoom and pan live in the canvas `TransformationController` and never enter history. A new edit after undo clears the redo branch. Reset is a single undoable entry and is disabled at the identity. Dirty state compares the current geometry with the session baseline. Tool availability is derived from studio capabilities in the existing registry. `WorkspaceProfile` describes each studio's tools.

## 2026-12-15 · CPU reference pipeline baked into a 3D LUT

Phase 05 adds no native engine, shader, or dependency. A pure-Dart reference pipeline (`lib/processing/color_pipeline.dart`) defines every color operation. For rendering, the pipeline is baked into a 33³ LUT whose grid uses a power-1.6 shaper, so dark tones get denser sampling, and pixels use tetrahedral interpolation. Vignette and grain depend on position, so they run per pixel after the lookup. Rust, OpenCV, ONNX, and fragment shaders were considered and not adopted: the LUT meets the interactive budget on the host benchmark, runs identically in tests and on devices, and a shader path would need a second implementation with its own conformance tests.

Conformance contract, enforced by tests against the reference pipeline over a dense color grid: maximum error below 8 code values for every look, 99th percentile below 3 for realistic looks (an intentionally extreme stress look is exempt from the percentile only), and mean below 0.5.

Renders run in one long-lived worker isolate on bounded working images: 720 px long edge while dragging, 1,600 px when settled, and 192 px for thumbnails. Requests are coalesced per quality lane and tagged with a generation, so a stale result never replaces a newer one. Thumbnails are lazy, cancellable, and held in a 72-entry LRU cache. Pixels cross the isolate boundary as `TransferableTypedData`. `decodeImageFromPixels` treats RGBA8888 as premultiplied, verified by probe, so the worker premultiplies before upload. The processing library imports no Flutter code, so it also runs in a command-line benchmark (`tool/benchmark_pipeline.dart`). `package:meta`, already in the SDK lock, replaces the Flutter annotations.

## 2026-12-15 · Color contract

Input is sRGB-encoded with straight alpha. White balance and exposure (±4 EV) operate in linear light and clip per channel. The tone curve is defined on Rec. 709 luma and built from contrast, highlights, shadows, whites, and blacks as a monotone 4,096-entry table. It scales RGB by a ratio capped so no channel leaves gamut, which keeps hue. Then point curves (monotone Fritsch–Carlson cubic, master then per channel), vibrance, saturation, an eight-band color mix in the scaled Cb/Cr plane with cos² partition-of-unity weights, and fade follow. Out-of-gamut colors clip per channel. Measurements of three gamut strategies showed per-channel clipping keeps LUT error lowest (maximum about 5.7 versus 37 for luma-preserving fitting). The full contract is documented at the top of `color_pipeline.dart`.

Grain is deterministic: hash noise keyed by output-frame cell and a fixed seed, with a cell size tied to the output short edge, so the preview and a future export agree in character. Pixel identity is not guaranteed across resolutions.

## 2026-12-15 · Looks and manual adjustments are separate layers

`RenderRecipe` combines a look (a bundled or custom preset scaled by intensity) with the manual layer. Scalars sum and clamp to each control's range. Color mix values sum. Look curves blend toward identity by intensity, and manual curves apply after them. Switching looks keeps manual edits. Saving a custom preset flattens both layers into one `Adjustments` value. `EditState` (geometry, applied look, manual layer) is the history snapshot, so undo and redo cover geometry, looks, intensity, and adjustments in one timeline. Slider drags create a transient draft and commit one entry at drag end.

## 2026-12-15 · Data-only preset definitions

Bundled presets live in `assets/presets/photo_presets.json` (schema version 1, image engine version 1). The parser accepts only known keys and validates the preset ID against the catalog, the engine version, studios, required capabilities, the intensity range, a license string, and non-neutral adjustments. Unknown keys, out-of-range values, non-finite numbers, and LUT references are rejected. Bad entries are skipped and logged by index and reason, and a malformed document fails as a whole. Definitions cannot carry code or scripts. All 15 parameter sets are original to this project and are not derived from third-party preset files. A catalog preset is marked available only when its required engine is implemented: 15 image presets are executable in Photo Studio, and 9 design, video, and audio presets remain unavailable.

## 2026-12-15 · Custom presets in device preferences

Custom presets are stored as one versioned JSON document in `SharedPreferencesAsync`: a random 128-bit ID, a cleaned name (no control or bidirectional characters, at most 40 characters), a creation time, and adjustments. Images, paths, file names, metadata, and geometry are never stored. The limit is 50 presets. Writes replace the whole document, and a failed write keeps the previous in-memory list. Before overwriting a document with invalid entries, the previous document is copied to a backup key. Newer document versions and unreadable storage both block writes, so presets that could not be read are never overwritten.

## 2026-12-15 · Auto Enhance is a local heuristic

Auto Enhance reads the settled preview histogram inside the crop and suggests Light and Color values: exposure only when the median luma leaves a 0.36–0.62 tolerance band, contrast and clipping recovery from percentiles, and temperature and tint from near-neutral pixels. It replaces only the Light and Color groups as one undoable step. It is labeled Auto Enhance and is not described as AI.

## 2026-12-15 · Projects are directories with an atomic manifest

Each project lives in `noBackupFilesDir/projects/<32 hex>/`: `source.media` (the private copy of the original, moved from the session import on the first save, never re-encoded), `project.json` (schema version 1), `thumbnail.png`, and an `editing` marker while it is open. A new project is assembled in a `.staging-<id>` directory and published by one rename, so a crash never leaves a half-made project. The manifest is written to `project.json.tmp`, flushed, and renamed. The manifest stores the complete `EditState`, including the applied look's adjustments and intensity, so a later preset update never changes a saved edit. Reading is strict: an unreadable, invalid, or newer manifest is reported and left untouched, never rewritten. Deletion unlinks symlinks without following them and only renames real directories whose parent is the projects root before deleting them. Projects use `noBackupFilesDir` so device backups never copy private photos.

## 2026-12-15 · Autosave saves committed states only

`ProjectAutosaver` listens to the session and ignores drafts, so a slider drag saves once at its end. Saves are debounced (800 ms) and serialized: a change made during a save is written by the next pass. Saved is shown only after the manifest for exactly the current state is in place. Failures retry after 2, 5, and 15 seconds and show Couldn't save with a retry action. An untouched import creates no project. The first edit, or Export, creates one. Leaving the editor saves first, and a failed save asks before leaving. Recovery reopens the last saved state; an in-progress drag at process death is lost.

## 2026-12-15 · Export renders from the original with the preview's engine

The export decodes the private original at the smallest size that still covers the output (`decodeScale = min(1, scale × 1.5)`), applies rotation, mirror, and crop as an exact pixel permutation, resizes with alpha-weighted area averaging (bilinear when enlarging for social sizes), and renders in place with the same `PixelRenderer`, LUT, vignette, and grain as the preview, using a full-frame `EffectFrame` for the crop. At full scale the result is byte-identical to the preview path (tested). Rendering runs in its own isolate so cancellation can kill it. The canvas is premultiplied and written to a raw file that Android maps into a `Bitmap` and compresses. The encoder writes no EXIF, XMP, or location, and orientation is baked into the pixels. Output files are published by rename after encoding; work files are always removed.

## 2026-12-15 · Memory preflight asks before reducing size

`ExportPlan.estimatedPeakBytes` sums the largest set of pixel buffers held at once. The budget is half of the memory Android reports as available, clamped to 64 MB–1.5 GB (512 MB when unknown). An export over budget shows the needed and available memory and offers the largest long edge that fits, which the person must confirm. Social sizes have no smaller option and explain that instead. The size is never reduced silently.

## 2026-12-15 · Gallery and sharing use scoped platform APIs

Save to gallery inserts into `MediaStore.Images` under `Pictures/Lumora` with `IS_PENDING = 1`, copies the bytes, and clears `IS_PENDING`; it reports success only when that update affects the row, and deletes the row on failure. Android 9 and lower would need `WRITE_EXTERNAL_STORAGE`, so the gallery action is unavailable there and the app requests no storage permission. Sharing grants read access to one file from `cacheDir/exports` through a non-exported FileProvider subclass and opens `ACTION_SEND` through the system chooser. Lumora never picks a recipient and reports only that the share sheet opened. Sources: Android developer documentation on shared media storage, FileProvider, and sending content, read 2026-12-15.

## 2026-12-15 · No WebP export yet

Android's lossless and lossy WebP compress formats need API 30, and the result was not verified on a device. Phase 06 offers JPEG and PNG only. WebP can be added when it is verified across the supported API range.

## 2026-12-15 · Temporary exports live in the cache

Encoded files go to `cacheDir/exports`, the only directory the FileProvider exposes. Launch removes files older than a day and any leftover work directory. The storage screen can clear them on request. Gallery copies are separate MediaStore entries and are never touched by cleanup.

## 2026-12-16 · Product Studio ships manual, behind a replaceable segmentation boundary

Product Studio works without any model: the foreground starts as full coverage, or as the source's own alpha for a transparent PNG, and the person refines it with Erase and Restore. `SegmentationProvider` is the only seam for automatic removal, and the app binds `UnavailableSegmentation`. A future provider must pass licensing review before it replaces that binding; the UI already states that automatic removal is unavailable. Model status: technical experimental, commercial license pending, distribution blocked, production feature disabled.

## 2026-12-16 · Coverage is separate from source alpha

Effective alpha is `sourceAlpha × coverage / 255`. Coverage never contains source alpha, so transparency is applied once, and Restore returns to the original coverage without revealing pixels that the source itself made transparent.

## 2026-12-16 · Masks are vector documents, flattened when history is full

The mask stores the original coverage, normalized strokes, and an optional flattened base. It rasterizes at any size, so export renders from the strokes at output resolution instead of upscaling a preview bitmap. Each stroke visits only its padded bounds. When 100 strokes are reached, the older half is flattened into the base at the session's working size (under 4 MP), so editing never stops at a history limit.

## 2026-12-16 · Product projects use manifest schema 2

Product manifests are schema 2 with `studio: product` and a `product` object: the immutable `ProductEdit` (canvas, background, transform, shadow, adjustments, and a template snapshot), the mask file and format, and the initialization. Photo manifests are still written as schema 1 so older builds keep reading them. Masks are written as revisioned files, `mask-<id>.lmsk`; autosave writes the new revision, then the manifest, then deletes old revisions, so a crash leaves a consistent pair. Backgrounds are adopted into the project under generated names and removed when no saved state or session history references them.

## 2026-12-16 · One render contract for preview, thumbnails, and export

`renderProduct` produces every product image: the workspace preview (720 px), template previews (240 px), the export preview (1,280 px), project thumbnails, and the export. The export decodes the original only at the drawn size, renders the mask at output resolution in the existing worker isolate, and encodes through the Phase 06 platform encoder, gallery, and share path. JPEG flattens transparency onto a chosen white or black.

## Phase 07Q · Interactive coverage

Keep one Float64 checkpoint per preview controller, up to 1024² samples (8 MiB plus transient worker copies). Rounding only at output preserves soft brush edges. Reuse requires matching dimensions, original, consolidated base and identical applied stroke prefix. Undo, branching before that prefix, consolidation and reload replay as needed. Reset cannot reuse a longer prefix. Source alpha enters once during cutout or composition (source alpha × coverage / 255). Export and persistence remain independent of this cache. The workspace blocks input during worker consolidation and rejects stale commits.

07Q-H keeps the single preview checkpoint until Android undo latency and retained memory are measured. No new cache policy follows from host timing alone.

**Current owner decision · PENDING_MANUAL_QA.** Follow the [manual checklist](MANUAL_ANDROID_QA.md). No personal device ADB access or emulator downloads. Automated device instructions are deferred. Phase 08 may proceed independently.

## Phase 08 · Mobile design references

- [Canva Brand Kits](https://www.canva.com/help/using-brand-templates/) group logos, colors and type. Keep the brand switcher close to the selected design and store resolved styles with the page.
- [Adobe Express mobile styles](https://helpx.adobe.com/in/express/mobile/add-images-and-visuals/apply-styles.html) apply coordinated colors and fonts. Make style application one undoable action and keep logo insertion explicit.
- [Procreate Pocket transforms](https://help.procreate.com/pocket/handbook/4.0/transform/transform-interface-gestures) group transform actions and support precision changes. Keep viewport movement separate from layer movement. Commit one history entry per gesture.

Use original Glacier Blue controls, project-owned fixtures and local Plus Jakarta Sans. Keep normalized page geometry independent of viewport scale and paint selection outside exported pixels.

## Phase 08 · Design schema 4

A design stays schema 3 while the first release could read all of it, and becomes 4 when any newer property, format or limit is used. Old readers ignore unknown keys and would otherwise drop them on save.

## Phase 08 · One painter, embedded images

`DesignRenderer` paints preview, thumbnails, template previews and export in page pixels. Layer images are PNG copies inside the manifest (2 MiB and 2048 px each, 12 per page, 12 MiB encoded together), so deleting a brand or source project never breaks a design. Photos are downscaled to at most 1600 px to fit, in 10% steps, and the app states the stored size; the project's own photo layer still exports from the original. The editor decodes previews at 1024 px. Export decodes the full stored pixels once, inside the memory preflight, and frees them. Superseded by Phase 08C below.

## Phase 08 · Color roles

A Brand Kit recolors layers by role. Picking a color by hand marks the layer `custom` and brands leave it alone. Locked layers are never changed. Layers without a role follow the original text and shape rules.

## Phase 08 · Templates are code

Templates are typed definitions built from ordinary layers. The composed document is the project's snapshot. Designs without a photo get a neutral placeholder as their project source, which keeps the existing project layout.

## Phase 08C · File-backed Social images (schema 5)

Layer and background images are stored as the original encoded bytes in `projects/<id>/assets/`, named `<32 hex>-<width>x<height>.<png|jpg|webp>`. The manifest names the file. The name carries the stored size, so export planning and the upscale warning need no IO, and a file whose header no longer matches its name is rejected. The limits are the photo import limits (64 MiB, 16,384 px edge, 50 MP, 24 MP for PNG), so anything the importer accepts is kept at full resolution and nothing is silently reduced. Nothing is re-encoded: JPEG keeps its EXIF orientation (the engine applies it), PNG keeps alpha.

Alternatives rejected: a global content-addressed store (deduplication makes deletion need reference counting across projects), and embedding with a larger budget (the library would still hold every image). Each project owns independent copies: duplicates copy files, transfers and brand logos are copied in.

A design with any image file is schema 5; designs that still embed images keep schema 3 or 4 so earlier builds can open them. Schema 3 and 4 manifests that name files are rejected.

## Phase 08C · Lazy upgrade, outline-only library

The library parses manifests but keeps only an outline of each Social page (size, layer count, whether images are still embedded) and does not decode embedded images. The page is read when a design opens. Saving a project whose page is not loaded (rename, export record) rewrites only title, dates and exports and leaves the stored page and schema exactly as they are; `Project.toJson` refuses to write an unloaded page.

Opening a schema 3 or 4 design moves its embedded images into files, then publishes a schema 5 manifest. Files first, manifest last: the old manifest stays the only truth until the atomic rename, so an interruption leaves a readable project, a failed attempt removes its own files and a retry starts over. The bytes are the same PNGs that were embedded; resolution lost before 08C is not recovered. If the upgrade fails (for example no free storage) the design opens as before with a notice. Startup never upgrades projects.

## Phase 08C · Previews and export decoding

The editor shows 1024 px previews cached in `previews/` (derived, deleted by "Clear previews" and rebuilt on open). Images up to 1024 px are decoded directly. Export decodes each image from its original, one at a time, at the size it is drawn in the output (`exportDecodeEdges`), never above the stored size. The memory preflight counts those images, the largest original (a decoder may hold it while scaling) and the output buffers. Tiled rendering was not needed.

The preflight adds one whole original only for PNG and WebP images that are decoded smaller than stored: on the host, a 6000 × 6000 PNG decoded to 500 px raised peak RSS by 223 MiB, the same JPEG by 41 MiB (about its file size), so JPEG is decoded at scale. Device decoders may differ; this is PENDING_MANUAL_QA.

Images added before a design is first saved go to `projects/.pending-<id>/` and move into the project with the first save. Files that only the closed session's undo history used are removed when the design closes. Pending folders of designs never saved are removed at close or swept at the next launch. The first save checks every named file before moving anything and moves the folders back if publishing fails. A vault runs its file work one task at a time, so an image picked while the first save moves the folders is written to the project afterwards.

A transfer from another studio larger than the limits is stored as a smaller PNG only after the person confirms a dialog that shows both sizes; the stored size is in the file name. Imports through the picker never need this because the asset limits equal the import limits.

## Phase 09 · Campaign storage and generation

A campaign is a folder beside projects with its own manifest and asset vault, not a project type. Generated designs are plain Social schema 5 projects with copied images, so they open in the existing editor, appear in Projects and survive campaign deletion. Social schema 5 is unchanged. Copies cost storage; sharing image files between projects was rejected because deleting one project could break another.

Each output's id is product, pack and size. Its project id is reserved and saved before work starts, and `ProjectStore.create` accepts it, so a retry after an interruption adopts the published project instead of making a second one. Generation runs one design at a time while the screen is open. On reopen, a running design returns to the queue and the job is marked interrupted; nothing resumes on its own. Background generation was rejected for now: it needs a foreground service and device verification.

Edits are detected by a fingerprint of the generated page. Regenerating an edited design asks first; removing it from the campaign keeps the project.

## Phase 09 · Binding, copy and packs

Packs are code (`TemplatePage` with named slots), never loaded from input. Text that does not fit shrinks to at most 70% of its size and the design is marked "text fitted"; it is never cut. The discount is floored and shown only from 1%. A product's own badge text or call to action wins over computed values and the brief. Template filling is described as layout automation, never as AI.

## Phase 09 · CSV, export and storage estimate

CSV is pasted text with a preview, not a file: a document picker for CSV needs a native change that cannot be verified on a device in this phase. Cells are data only; nothing is evaluated or fetched. Export reuses `exportDesign` sequentially into a new folder per run, then renames each file to a safe unique name; existing files are never overwritten. The ZIP is stored rather than deflated (PNG and JPEG barely compress) and streamed with CRC-32, so memory stays at one file. ZIP sharing reuses the native share method with `application/zip`. Multi-file share was deferred.

The plan's storage estimate is an upper bound: each design counts its image and preview files plus 640 KiB, the size of an incompressible 384 px RGBA thumbnail plus 64 KiB for manifest and placeholder source. The first estimate (160 KiB) was unverified; the host benchmark measured 52–62 KiB for photo designs and a test measured 181 KiB for random pixels.

## Phase 10A · Multimedia engine and timeline

Media3 1.11.1 is the proposed engine for playback, editing and export: Apache-2.0, no native binaries, and it fits minSdk 24 and compileSdk 36 as they are. The dependency is **not added** and waits for the owner. FFmpeg was rejected for its size and distribution duties, a hand-written MediaCodec pipeline for its maintenance cost, and Flutter player packages because they do not export. Details and sources: [research](MULTIMEDIA_ENGINE_RESEARCH.md).

The timeline uses integer microseconds and exact speed ratios. Tracks are ordered lists of clips and gaps rather than clips with start times, so overlaps and contradictory positions cannot be stored, and the model maps directly to Media3 sequences.

Export settings report problems and never change what the person chose. Edit-list trimming stays off because it leaves removed footage in the file.

The codec bridge uses only platform APIs and reads nothing but the device's codec list. No studio capability was enabled.

## Phase 10B · Video engine

- **Media3 1.11.1**, approved by the owner, is the only new dependency: `media3-exoplayer`, `media3-transformer`, `media3-effect`. Their `ACCESS_NETWORK_STATE` and `WAKE_LOCK` permissions are removed in the manifest.
- **Preview** is an ExoPlayer playlist of clipped files in a Flutter texture, not `CompositionPlayer`, which is still experimental. Flutter draws crop, turns and canvas over the texture with the same numbers the export uses. Cost: a short pause between clips can appear in the preview; the Format panel says so.
- **Events** come back as method calls on `lumora/video` instead of an `EventChannel` (the research proposed one). Each carries a session and a seek number, so late events are dropped.
- **No silent changes**: encoder and format fallbacks are off. An encoder that refuses the settings fails the export with advice.
- Files shot in portrait may be stored as landscape plus a rotation flag, in the source and in the export. Lumora reads and compares upright sizes.

## Phase 10B · Trim privacy

A trimmed export must not contain the discarded footage.

1. Encoder settings are always requested. In Media3 1.11.1 that makes `DefaultEncoderFactory` report that video and audio need encoding, read in the library's bytecode, so compressed samples are never copied. Edit-list trimming and trim optimization stay off.
2. After each export Lumora reads the MP4 index (`mp4_check.dart`). The file is deleted and the export fails if a track stores over 0.25 s more than it shows, more than 64 KiB of media belongs to no sample, or the file has a location, an unexpected track or data Lumora does not write. Structures that could disguise hidden media (fragments, two indexes, repeated or still edits) are refused.

The check was tested on the host against a real file trimmed by edit list, which it refuses. The exporter itself has not run on a phone (10.6, 10.7). The check cannot see footage that is shown on purpose or less than 0.25 s of hidden media. The project keeps the full private copy of each video so trims can be undone.

## Phase 10B · Project format

Video projects write manifest **schema 6**. Schemas 1 to 5 and campaign schema 1 are unchanged, and a newer schema is never overwritten. `Project.video` holds assets, one track and the canvas; there is no placeholder image. Files are `assets/<id>.media`, named by validated ids. Filmstrip frames in `previews/` can always be rebuilt. Each clip stores its crop in the upright, unturned picture, quarter turns, volume (0 to 100%, no boost) and mute.

Limits are Lumora's own, not device promises: 2 GiB and 30 minutes per video and per timeline, 50 clips, 4096 × 2304, clips of at least 0.1 s, 256 MiB kept free. One project holds at most 50 files, as many as clips, and 8 GiB: enough for 30 minutes of 4K at about 38 Mbps, and a bound on what one undo history can keep. The limit applies when adding; larger projects still open.

Changes made outside the editor (rename, export record) go through `ProjectLibrary.update`, which reads the manifest on disk first. `save` would write back an older edit.
