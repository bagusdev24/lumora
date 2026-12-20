# Security and privacy review

Last reviewed 2026-12-15 for Phase 06 projects, export, gallery saving, and sharing; Product Studio was reviewed on 2026-12-16 (below). This is a self-review by the implementing agent, not an independent audit. No critical or high-severity findings remain open.

| Area | Mitigation |
| --- | --- |
| Content URIs | Opened read-only through `ContentResolver.openInputStream` on a background thread. They are never converted to paths, persisted, logged, or shown to the user. Native errors return a fixed code and a generic message. |
| Permissions | Unchanged in Phase 06: the release manifest requests no storage, media, camera, or network permission. Gallery saving uses MediaStore on Android 10+ only; it is unavailable on Android 9 and lower rather than requesting `WRITE_EXTERNAL_STORAGE`. No storage, media, or camera permission. The system photo picker and SAF grant temporary access to the selected item only. The `INTERNET` permission appears only in the debug manifest, for Flutter tooling. |
| File boundaries | Working copies use random UUID names in `noBackupFilesDir/session_imports` with owner-only mode. Provider names are sanitized for display only. Deletion canonicalizes the path, requires the imports directory as the direct parent, and accepts only `.media` and `.part` files, so traversal and symlinks cannot reach other files. |
| Source protection | The app never opens a source for writing. The edits are parameters, and the source and the working copy are never re-encoded. Device QA confirmed that the source SHA-256 hashes were unchanged after import, editing, and discard. |
| Malformed media | Bounded EXIF, PNG, and WebP chunk walkers check offsets before reading. Truncated files are rejected structurally. The decoder runs only after the signature, structure, and header dimension checks pass. Imported content is never executed. |
| Resource exhaustion | Limits cover bytes (streamed and declared), pixel count, and edge length, with a lower PNG limit. Free storage is checked with a reserve. One import runs at a time. A bounded preview is decoded once, and history is capped at 100 small snapshots. |
| Cleanup | Partial files are removed on failure or cancellation. Session copies are removed when sessions are discarded, cancelled, or replaced. The launch sweep removes copies abandoned by process termination. |
| Network and tracking | Phases 04 and 05 add no network calls, analytics, advertising, watermark, or uploads. Processing stays on the device. |
| Dependencies | No new Gradle dependency. Phase 05 declares `meta`, which was already in the lock through the Flutter SDK. AndroidX Activity is provided by the Flutter embedding. |
| Preset definitions | Bundled definitions are data only. The parser accepts known keys, finite in-range numbers, and catalog IDs. It rejects LUT references, scripts, and unknown fields, so no code or external file can be loaded from a preset. |
| Custom presets | Stored on the device in app preferences. They contain a random ID, a cleaned name (control and bidirectional characters removed, 40 characters at most), a timestamp, and adjustment values. Images, paths, file names, metadata, and geometry are never stored. Corrupted data is backed up before it is replaced. Unreadable storage and newer versions block writes. |
| Processing | All rendering, thumbnails, the histogram, and Auto Enhance run on the device in a worker isolate. Nothing is uploaded and no model or remote inference is used. Logs record rejected preset entries by index and reason only, never media details. Workloads are bounded by working-image sizes, a 72-entry thumbnail cache, and a 100-entry history. |

| Project storage | Projects live in `noBackupFilesDir/projects` under random 128-bit IDs, excluded from backups. IDs are validated (32 lowercase hex) before any path is built. Titles are cleaned of control and bidirectional characters and capped at 60. Manifests contain no paths; the source is a fixed file name in the project directory. Deletion validates the ID, refuses symlinks (unlinked, never followed), and requires the projects root as the resolved parent. Damaged manifests are never overwritten. |
| Export files | The Kotlin encoder accepts only canonical paths inside `cacheDir/exports` and checks the raw buffer length against the dimensions before mapping it. Export names are cleaned to letters, digits, spaces, and `_-()`, capped at 60 characters, and never contain separators. Encoded files contain only pixels: no EXIF, XMP, GPS, or camera data. Work and partial files are deleted on success, failure, and cancellation. |
| Sharing | A non-exported FileProvider subclass exposes only `cache-path exports/`. Each share grants temporary read access to one URI through `ClipData` and `FLAG_GRANT_READ_URI_PERMISSION`. The chooser leaves the app and recipient to the person. No private path reaches the receiving app or the UI. Nothing is sent automatically. |
| Gallery | MediaStore entries are written with `IS_PENDING` and published only after the copy completes. Failed inserts are deleted. Success is reported only after the platform confirms. Cleanup never touches gallery entries. |

Residual risk: validation holds the file in memory, so the peak is about twice the file size. The export memory estimate excludes decoder and encoder internals. Clearing temporary exports during an open share can break that share. Phase 06 Android runtime behavior is not yet verified on a device. Device automation is a QA safety risk, not an app vulnerability; [device QA](DEVICE_QA.md) defines the controls. See [known issues](KNOWN_ISSUES.md).

## Phase 07 experimental review

The U²-NetP checkpoint, official source checkout, converted ONNX graph, Python environment, and generated masks live only in Git-ignored `.experiments/`. The PoC loads the checkpoint with `torch.load(weights_only=True)` and validates exact ONNX input/output shapes and finite output before writing a mask. This is an implementation self-review; no independent model or dependency audit has occurred. The checkpoint is excluded from app assets and the verified debug APK. Commercial distribution remains blocked by the unresolved DUTS data-rights question.

The host-side mask store validates project IDs, refuses linked project directories and linked target files, verifies binary dimensions and checksum before returning a mask, and never rewrites a corrupt mask during reads. The checksum catches accidental corruption; it is not an authentication mechanism. The compositor validates input lengths and output dimensions.

## Phase 07 manual Product Studio review · 2026-12-16

Self-review by the implementing agent of the product project, mask, background, and export paths. No critical or high-severity findings are open.

| Area | Mitigation |
| --- | --- |
| Model boundary | The app's segmentation provider is `UnavailableSegmentation`. No model, weight, ONNX Runtime, or inference code is in `lib`, assets, or the release APK (archive listing checked). Automatic removal is presented as unavailable, never as AI. |
| Manifest references | Schema 2 product manifests name the mask and the background only by file name. Mask names must match `mask-<32 hex>.lmsk` and backgrounds `background-<32 hex>.media` before any path is built, so a manifest cannot point outside its project directory. Edit values are range checked; unknown studios, versions, and mismatched studio data are rejected without rewriting the file. |
| Mask documents | Reads refuse links and files outside 36 bytes to the size cap, then validate the header, FNV-1a checksum, dimensions (8,192 px edge, 25 MP), at most 100 strokes, and 1–10,000 points per stroke, with no trailing bytes. Writes go to a temporary file and are published by rename; the manifest names the new revision only after it exists. |
| Backgrounds | An imported background goes through the same media validation as a source, then is moved into the project under a generated name. Unreferenced backgrounds are deleted only when they match the generated pattern and are regular files. |
| Resource limits | Canvas edges are 64–4,096 px. Mask working sizes stay under 4 MP; the session history holds 60 states and the mask 100 strokes before flattening. Backgrounds decode at most at cover size. Export uses the Phase 06 memory preflight with the product plan's buffers and asks before reducing size. |
| Privacy | Product editing, previews, thumbnails, and export run on the device. No network call, upload, analytics, or watermark is added. Logs record error types only. |

Residual risk: Product Studio has not run on Android, so file-system behavior under process death and low memory is verified on the host only.

## Phase 07Q review

Mask working and raster dimensions use division before allocation to avoid integer multiplication overflow. Preview caches reject axes above 1024. Reviewed project IDs, linked mask rejection, revision-before-manifest writes, owned export paths, MediaStore pending publication and temporary read grants. No dependency or permission changes. Native runtime, concurrent filesystem changes and low-memory behavior remain unverified. This was a source review and host regression run.

07Q-H static review confirmed canonical export-root checks, a non-exported FileProvider scoped to cache exports and a read URI grant for sharing. Runtime recipient access and native metadata behavior remain unverified.

Phase 08 uses a private brand directory with one randomized, atomically published JSON file per profile. Input names are stripped of unsafe formatting. Embedded brand assets contain PNG snapshots, never external paths. Size and PNG dimensions are checked before decoding. Design exports use an app-owned source, private temporary files and the existing read-only share flow. No new permissions, network services, models or packages were added. Manual device checks remain pending.

## Phase 08 advanced review · 2026-12-19 (self-review)

Manifests are data only; templates are compiled code and never loaded from input. Enumerations, ranges, text and name lengths, canvas edges and pixels, layer count, image count and encoded size are validated on load. Embedded images must be PNG within the dimension limits before decoding. Control and bidirectional characters are stripped from text and names; line breaks are kept in layer text. Export preflights memory and storage and removes partial files on failure or cancel. Favorites are a small capped local file. No network permission, dependency or asset was added. The editor decodes previews at 1024 px (48 MiB for twelve 1600 px squares on the host) and export preflight counts full-size decodes. Open: the project library holds every embedded image as text in memory; see known issues. This is not an independent audit.

## Phase 08C · File-backed assets · 2026-12-19 (self-review)

Asset names are validated against `^[0-9a-f]{32}-[1-9][0-9]{0,4}x[1-9][0-9]{0,4}\.(png|jpg|webp)$` before any path is built, so a manifest cannot name a path outside the project. Any other string is treated as an embedded PNG and fails validation. Files are opened only when `FileSystemEntity.type(followLinks: false)` reports a regular file, so links are rejected. Before a file is accepted its signature, encoded size and header dimensions are checked against the import limits; decoding re-checks that the header matches the size in the name. Writes go to a unique temporary file, are flushed and length-checked, then renamed. A manifest is never published naming a missing file. Cleanup removes only validated asset and preview names inside a project's own folders. Previews are derived data and are rebuilt if damaged. Deleting a project removes its own images only; gallery copies and exports are separate. No permission, network, dependency, model or upload was added. This is not an independent audit; low-storage and process-death behavior on Android remain PENDING_MANUAL_QA.

## Phase 09 · Campaign Studio · 2026-12-19 (self-review)

Campaign manifests are data: ids, asset names, pack ids, sizes, fingerprints and error codes are validated by pattern before any path is built; the manifest is capped at 4 MiB and written atomically. Folders that are links or not campaign ids are ignored. Asset copies go through `AssetVault` checks (signature, size, dimensions, regular files only). CSV cells are plain text: no formula evaluation, no URL fetching, size and row limits, control characters stripped by the model. Export and ZIP names come from `safeSlug` and `safeZipName` (no separators, no `..`, no control characters), files are written inside a new per-run folder under the app's export directory and never overwrite. A ZIP is published only when complete. Exports are re-encoded from rendered pixels, so camera metadata is not carried over. Deleting a campaign removes only its folder: never generated projects, exports or gallery copies. The Android share path still requires files inside `cache/exports/` (subfolders included). No permission, network access, dependency, model or upload was added. This is not an independent audit; runtime sharing and gallery behavior remain PENDING_MANUAL_QA.

## Phase 10A · Multimedia · 2026-12-20 (self-review)

The new `lumora/multimedia` channel lists the device's codecs and asks whether an encoder accepts a size, frame rate and bitrate. It opens no file, media or codec and needs no permission; Dart drops malformed entries of the reply. Threats and planned protections for video and audio are in the [research document](MULTIMEDIA_ENGINE_RESEARCH.md#security). If Media3 is added, remove its `ACCESS_NETWORK_STATE` and `WAKE_LOCK` permissions from the merged manifest unless a device test shows they are needed. Not an independent audit.

## Phase 10B · Video Studio · 2026-12-20 (self-review)

- **Paths**: `VideoChannel` canonicalizes every path and accepts only `projects`, `session_imports` and `cache/exports`. Exports go only to `exports`, frames only to a project's `previews` or beside a file in review. Dart builds paths from validated 32-digit ids.
- **Import**: read-only content URI, no persisted grant, bounded streaming copy, free space checked before and every 16 MiB, atomic publish. A rejected or abandoned copy is deleted. Originals are never written or deleted.
- **Untrusted values**: metadata, player and export events, and manifests are type- and range-checked in Dart. Inspection gives up after 25 seconds and frames after 10; a stuck parser thread is replaced, at most three times. Decoding happens in Android's media services.
- **MP4 check**: reads only the index, at most 16 MiB and 1,024 boxes; overflow, truncation, fragments, second indexes and unusual edits are refused. It reads Lumora's own output and is not a general validator.
- **Space**: checked before import, duplicate and export, with 256 MiB kept free; one project holds at most 50 files and 8 GiB. Partial copies are deleted, and after a crash at the next start.
- **Exports**: re-encoded, source metadata is cleared before writing, and the file is checked for hidden footage, extra tracks or data, location and the requested size before it can be saved or shared. Never overwrites. See [trim privacy](DECISIONS.md#phase-10b--trim-privacy).
- **Permissions**: the merged release manifest has no `INTERNET`, storage, network state, wake lock or service permission. Nothing is uploaded.
- **Logs** hold error codes and exception class names, not paths or file names.

Quality gate on 2026-12-20: the findings and fixes are in [progress](PROGRESS.md#phase-10b-quality-gate--2026-12-20-claude-code). No critical finding is open.

Open: hostile media files were not fuzzed, and platform codecs are only as safe as the phone's Android version. Not an independent audit; device behavior is PENDING_MANUAL_QA.
