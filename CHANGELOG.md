# Changelog

## Unreleased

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
