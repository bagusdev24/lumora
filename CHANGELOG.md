# Changelog

## Unreleased

### Phase 10B · Video Studio (early access)

- Added Video Studio: import a video from the gallery or files, check its details, trim, split, reorder, duplicate and delete clips, and add more videos.
- Crop, turn, set the volume or mute each clip, and choose a format (original, 16:9, 9:16, 1:1, 4:5) with fit or fill. Undo and redo cover every edit.
- Video projects save by themselves and appear in Projects with a thumbnail and their length.
- Export MP4 (H.264, AAC) in 720p or 1080p with real progress and cancel. Each file is checked before it can be saved or shared, so trimmed footage and the recording location stay out.
- Duplicating a video project checks the free space, shows progress and can be cancelled. A project holds up to 50 files and 8 GB of video.
- Home now starts with New video and Photo, then tools, your recent projects in a larger grid, and preset collections last. Favorites moved to the app bar.
- Added Open source licenses to Profile.
- Everything runs on the device. No permission was added. Android runtime checks are PENDING_MANUAL_QA.

### Phase 09 · Campaign Studio (early access)

- Added Campaign Studio: a campaign brief, a product catalog, a brand snapshot, 12 layout packs and sizes produce many editable Social designs in one run. Layouts are filled from your data on the device; this is not generative AI.
- Products can be added by hand or pasted as CSV. Values are read as plain text: formulas are not calculated and links are not opened. Rows with problems are listed with the reason before anything is added.
- A plan shows how many designs will be made, which product and pack combinations are missing a photo or price, and the storage needed. Large runs ask for confirmation.
- Designs are generated one at a time with real progress, pause and stop. If the app closes, finished designs are kept and the campaign offers to resume.
- Every design is an ordinary Social project: edit it in Social Studio, make an independent copy, or keep it after deleting the campaign. Regenerating or removing an edited design asks first.
- Export saves PNG or JPEG files into one folder per run with readable names, never overwriting, and can also make a ZIP. Save to gallery and Share ZIP use the existing flows; Lumora opens the share sheet and does not post anything.
- Android runtime checks are PENDING_MANUAL_QA.

### Phase 08C · Asset storage

- Social images are now stored as the original files inside the project (schema 5) instead of embedded text, so imported photos keep their full resolution, orientation and transparency.
- Designs from earlier builds move their images into files the first time they open. If that fails, the design opens as before and the upgrade is retried.
- The project library no longer keeps design pages or images in memory. Pages load when a design opens.
- Export reads each image from its original at the size it is drawn, and the export sheet's memory estimate includes images.
- A missing or damaged image is shown as a gray box with an explanation, and saving and export wait until it is replaced or deleted.
- Storage shows design images and previews separately, and previews can be cleared.

### Phase 08 · Advanced Social Media Studio

- Added layer names, opacity, lock, hide, flip, multi-select, groups, front/back ordering, alignment, spacing and snapping guides.
- Added typography controls with wrapping, eight procedural shapes, image fit, crop and clipping, gradient, picture and transparent backgrounds, and landscape, marketplace, poster and custom canvas sizes.
- Added 26 original bilingual templates with search, filters, favorites and recents, and blank or template designs without a photo.
- Added Brand Kit description, mark, color roles and search, autosave with recovery, PNG and JPEG export with size, progress and cancel, and "Use in a Social design" from any export result.
- Added a notice when an added image is stored smaller, and an export warning when images would be enlarged. Export now uses full stored resolution.
- Fixed Brand Kit reload and logo replacement, pinch release jumping a layer, double Back, aspect lock while typing and newer designs being written with the old schema.
- Fixed a save that could be lost when it arrived while the thumbnail was rendering.
- Designs using the new features are saved as schema 4. Earlier builds report them as made by a newer version.

### Phase 08 · Early access

- Added local Social designs for Post, Portrait, Story and Thumbnail with layers, editable typography, transforms, Brand Kit profiles and PNG export. Projects use schema 3. Photo and Product schemas remain unchanged.
- Android runtime checks for Phases 05–08 remain PENDING_MANUAL_QA. See [manual QA](docs/MANUAL_ANDROID_QA.md).

### Phase 07 · In progress

- Added an Android-only Product Studio encoder integration test for transparent PNG and JPEG mattes. Device execution is pending.

- Cached unrounded brush coverage for interactive previews, moved history consolidation off the UI isolate and guarded preview publication and resource cleanup.
- Reserved canvas space for compare and zoom. Indonesian now distinguishes “Area gelap” from “Bayangan produk”.

- Audited and pushed the Phase 01–06 baseline before new work. Researched local segmentation licenses and Android runtimes.
- Ran a local U²-NetP to ONNX technical proof on project-owned illustrations. The checkpoint and converted graph remain outside Git and the app; commercial distribution and the user feature remain blocked.
- Added host-side mask refinement, versioned mask files, real-alpha product composition with backgrounds, transforms, and shadows, and 12 typed executable template definitions.
- Opened Product Studio from Home, the studio directory, and Quick Create as a manual editor: Erase and Restore brushes with size and softness, pinch zoom and pan, and a cutout view on a transparency pattern. Transparent PNGs start from their own transparency. Automatic background removal is shown as unavailable.
- Added backgrounds (transparent, 14 colors or any hex, two-color gradients, an imported photo with position and scale), position, size, and rotation with center snapping, a flat drop shadow, product-only Light and Color adjustments, and 12 templates with previews rendered from the person's product.
- Product projects save automatically with a revisioned mask file, reopen with their composition, duplicate with their files, and show a Product label in the library.
- Added product export to PNG or JPEG at canvas, double, or a custom size, rendered from the original and the mask at full resolution, with a rendered preview, a memory check, Save to gallery, and sharing.

### Phase 06

- Added local projects with the full edit snapshot, atomic saves, and damaged-file protection.
- Added autosave with visible save status and retry, saving on leave, and recovery of projects that were open when the app stopped.
- Added the project library: thumbnails, search, sort, grid and list views, rename, duplicate, details, and delete with confirmation. Home shows recent projects.
- Added full-resolution JPEG and PNG export from the original, with size choices, social sizes with fill or padding, a scale preview, and a memory check that asks before using a smaller size.
- Added export progress with cancellation, a result screen, Save to gallery on Android 10+, and the Android share sheet. Exports contain no location or camera metadata.
- Added a storage screen that clears temporary exports only.
- Added an on-device integration suite for projects and export.

### Phase 05

- Added a local, deterministic photo engine: a pure-Dart color pipeline baked into a 3D LUT, rendered in a worker isolate with vignette and deterministic grain.
- Added 15 original, versioned preset definitions with validation. Presets apply with one tap, adjust from 0 to 100%, and show thumbnails rendered from the user's photo.
- Added Light (exposure, contrast, highlights, shadows, whites, blacks, point curves, histogram), Color (temperature, tint, vibrance, saturation, eight-band color mix), and Effects (vignette, fade, grain).
- Added Auto Enhance, a local histogram heuristic.
- Added hold-to-compare, an accessible compare toggle, and a draggable split view.
- Added one undo history for geometry, looks, and adjustments, with per-control, per-group, and full resets.
- Added custom presets that stay on the device: save, apply, rename, duplicate, and delete. They never store photos, paths, or crop.
- Image presets are available in Photo Studio. Detail and export remain disabled.
- Documented Android device automation safety rules in `AGENTS.md` and `docs/DEVICE_QA.md`.

### Phase 04

- Added real photo import through the Android photo picker and the system document picker, with no storage or media permission.
- Added non-destructive ingestion into private app storage, content-based validation of JPEG, PNG, and WebP, resource limits, and cleanup of abandoned imports.
- Added a metadata preview with orientation-correct rendering and the universal creative workspace with zoom, pan, crop, rotation, flips, aspect ratios, undo, redo, and discard protection.
- Marked Photo Studio as early access for import, preview, and geometry. Presets, adjustments, saving, and export remain disabled.

### Phase 03

- Added the editorial Home dashboard, Quick Create, and real empty states for Projects and Favorites.
- Added local search, studio categories and details, a 12-collection and 24-preset catalog, and persistent favorites.
- Added offline English and Indonesian discovery with illustrated previews and a disabled Apply Preset action.

### Phase 02

- Branded the Android launch theme and added first-launch language selection, an editorial welcome, and a skippable three-page tour.
- Added a local guest profile with persistent appearance and language, privacy and media-access education, and onboarding replay.
- Localized the app and all 13 studio entries in English and Indonesian.
- Added recovery for unreadable preferences and an option to use the workspace for the current session when preferences cannot be saved.

### Phase 01

- Added an offline guest workspace, a searchable studio directory, and session appearance settings.
- Added the Glacier Blue design system, local Plus Jakarta Sans, and adaptive navigation.
- Registered 13 planned studios with availability flags, planned capabilities, and engine metadata.
