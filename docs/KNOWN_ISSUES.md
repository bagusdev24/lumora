# Known issues and open verification

- Phase 07 model research is preliminary. U²-NetP checkpoint code and weights have an Apache-2.0 maintainer statement, but commercial redistribution questions around DUTS training data remain unresolved. No model is bundled, and automatic background removal is unavailable. Product Studio is manual: Erase and Restore brushes over the source's own transparency.
- Product Studio is verified on the host only (widget tests, Flutter renders, AOT benchmarks). Brush feel, pinch zoom, autosave across process death, export through the Bitmap encoder, gallery, share, TalkBack, and device timings are pending on Android.
- Long mask histories still cost a full replay on undo or invalidation. Consolidation temporarily blocks workspace input while a worker runs. Device latency and repeated-session memory remain unknown.
- Undo history is kept in memory for the session. Reopening a product project restores the saved mask strokes and composition, but not the undo stack.
- Imported backgrounds use nearest-neighbor sampling. The drop shadow is a flat, blurred copy of the product outline with no scale or perspective.
- Compare in the product workspace is a toggle, not press-and-hold.
- The export preview renders from the 1,024 px working source, so a product scaled far beyond its working size looks softer than the exported file.

- Android runtime verification used a physical Android 13 phone. System edge gestures and a TalkBack session remain open. See [progress](PROGRESS.md) for detailed verification.
- Studio metadata describes planned capabilities. Device minimums require measurements after local processing is implemented.
- English and Indonesian are supported in the app. New screens must provide both translations in `lib/l10n` and regenerate delegates with `flutter gen-l10n`.
- Photo import supports JPEG, PNG, and WebP. HEIC, AVIF, GIF, and BMP are rejected with a localized message until decoding is verified on target devices. Camera capture is not implemented.
- Photo picker results report the provider's display name. On the tested Android 13 phone this is a numeric media ID, not the original file name. The document picker reports the original name.
- Edits are saved to projects after each committed change. A slider drag in progress when the process dies is lost; recovery reopens the last saved state.
- If Android terminates the process while a system picker is open, the selection is discarded. Activity recreation and process death during picking were not reproduced on the test device.
- Validation reads the whole working copy into memory, so peak memory during import is roughly twice the file size (at most about 128 MB for the 64 MB limit). Available memory is not checked.
- Actual size is relative to the source pixels, but the canvas draws a preview capped at 3072 px on the long edge. Large photos are upsampled beyond that resolution.
- Detail (sharpening and noise reduction) is visible but disabled.
- Phase 05 had no Android device attached. Preset application, sliders, compare, custom preset persistence after restart, TalkBack, and frame pacing are verified only in widget tests and Flutter renders. Device profiling and `integration_test` runs remain open.
- Performance numbers come from an AOT benchmark on the development Mac. Android timings, isolate transfer, and image upload costs are not measured yet.
- Previews render 8-bit RGBA at 720 px while dragging and 1,600 px when settled, so fine detail, grain, and banding can differ from a full-resolution render. Grain keeps its size relative to the output frame, but pixel identity across resolutions is not guaranteed.
- The pipeline assumes sRGB input. Embedded ICC profiles, wide-gamut, HDR, and RAW sources are not color managed. Images are decoded to 8 bits per channel.
- The LUT approximates the reference pipeline within the tested contract (maximum error below 8 code values). Extreme combinations near the gamut boundary show the largest differences.
- Custom presets live in one preferences document with a 50-preset limit. A write that fails keeps the previous list; it is reported but not retried.
- The histogram and Auto Enhance read the settled 1,600 px preview, not the full-resolution source.
- Phase 06 Android runtime checks are pending: on-device export through the Bitmap encoder, Save to gallery, the share sheet, process-death recovery, offline export, TalkBack, and device timings. The device suite is `integration_test/photo_studio_test.dart`. Gallery and share need manual verification.
- Save to gallery needs Android 10 or later. On Android 7–9 the action is unavailable and sharing is the way out.
- Export offers JPEG and PNG. WebP export is not offered.
- Exports are 8-bit sRGB without an embedded ICC profile. JPEG quality uses Android's encoder semantics.
- The export memory estimate counts Lumora's pixel buffers, not decoder or encoder internals. Very large originals near the budget may still fail on low-memory devices; the job reports the failure and removes partial files.
- Thumbnails come from the processed preview and can lag one render behind the saved edit; they refresh when the matching preview arrives.
- The library reads every manifest at launch (about 34 ms for 50 projects on the host). Very large libraries are not paged. Since 08C, schema 5 designs keep images as files and load in about 80 ms for 50 (host). Designs still on schema 3 or 4 are parsed in full at each launch until they are opened once (about 2.4 s for 50 designs with about 10 MiB of embedded images each on the host); their images are not kept in memory.
- Temporary exports are removed a day after export or when cleared from Storage, which can break a share that is still open.
- Export records keep the latest 20 per project and do not follow the file after it leaves the app.

07Q-H preflight found no attached Android target or local emulator image. Native JPEG pixel checks and process-death recovery remain unverified.

Social Studio limits: Plus Jakarta Sans only (italic is synthesized); no curved text, per-layer photo adjustments or blend modes. A page holds 100 layers including 12 images. Since 08C, images are kept as original files within the photo import limits (64 MiB, 50 MP, 24 MP for PNG); larger images are refused by the importer. An export from another studio that is larger (possible for PNG above 24 MP) is kept as a smaller PNG copy only after the person confirms the sizes shown. Images stored at 1600 px or less before 08C stay at that resolution after the upgrade. A design with a missing or damaged image opens with a gray box and cannot be saved or exported until that image is replaced or deleted. A design whose upgrade failed keeps working as schema 3 or 4 and is retried on the next open. Each image is a full copy per project, so duplicates use the same space again. Brand items remain 1024 px and 512 KiB, embedded in the brand record. Applying a template replaces the page (undo restores it). A template chosen from the landing screen is saved only after the first edit or Save. A design autosaves after about one second of quiet, so a change made just before the process dies can be lost. Opening a design decodes up to twelve 1024 px previews (48 MiB); the first open after import or "Clear previews" decodes each original once to rebuild them. PNG originals are decoded whole before scaling (up to about 92 MiB for a 24 MP PNG, one at a time); device decoder memory is a Phase 09 concern and is unverified on Android. Controls scroll horizontally. Verify mobile gestures, font rendering, resource pressure and native output manually. A malformed brand record can prevent the profile list from loading. No corrupted record is replaced automatically.
