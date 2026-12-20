# Project context

Lumora Studio is an Android-first creative application for photo, design, video, and audio workflows. The product uses the Glacier Blue identity and prioritizes offline use on low- and mid-range Android devices.

## Architecture

- `lib/main.dart` owns startup routing and applies language and theme. `lib/preferences.dart` reads and writes one versioned local preference record.
- `lib/onboarding` contains startup feedback, language selection, welcome, and the three-page tour. Replay opens a route above the existing shell.
- `lib/guest_profile.dart` presents device-local guest settings, privacy, and tour replay.
- `lib/studio_shell.dart` defines Home, Studios, Projects, and Profile. It retains visited tabs across switches and uses contextual Navigator routes for discovery.
- `lib/discovery` owns the dashboard, unified search, and responsive discovery layouts.
- `lib/presets` defines the typed catalog, collection and preset screens, and favorite state above the Navigator.
- `lib/preferences.dart` stores stable favorite preset IDs in the existing versioned record with theme, language, and onboarding completion.
- `lib/design_system` owns theme roles and reusable presentation components.
- `lib/studios` owns the typed registry, enablement flags, and searchable directory. Availability is separate from planned capabilities. `implementedCapabilities` enables verified workflow capabilities per studio. Photo Studio has media import, media preview, geometry editing, preset processing, project persistence, export, and sharing. Detail processing is declared but not implemented.
- `lib/media` owns typed media models and limits, bounded byte inspection, the importer, and the platform picker interface. It also contains the import and preview screens. `android/.../MediaImportChannel.kt` launches the system pickers and copies selections into private storage.
- `lib/processing` is the pure-Dart photo engine with no Flutter imports: typed adjustments and `RenderRecipe`, tone curves, the reference color pipeline, the shaped 3D LUT renderer with vignette and grain, image analysis and Auto Enhance, preset definition parsing, and `ProcessingEngine`, which runs renders in a worker isolate.
- `lib/presets` also holds custom presets (`custom_presets.dart`) and `PresetServices`, which provides bundled definitions and the custom library to the widget tree.
- `lib/workspace` owns the universal creative workspace. It contains the canonical geometry model, bounded edit history of `EditState` snapshots (geometry, applied look, manual adjustments), `EditorSession` with `WorkspaceProfile`, `PreviewController`, the neutral media canvas with crop overlay and compare, the adjustment controls and panels, the curve editor, the preset panel, and the responsive workspace screen. Processing state stays independent of widgets.
- `lib/projects` owns the project model and manifest codec, `ProjectStore` (directories, atomic writes, scans, deletion), `ProjectLibrary` (app-wide state), `ProjectAutosaver`, thumbnails, `ProjectServices`, and the library, recent projects, recovery, actions, details, and storage screens.
- `lib/export` owns export planning and the pure-Dart full-resolution pipeline, `ExportJob` (stages, isolate render, cancellation, cleanup), the platform bridge, and the export settings and result screens. `android/.../ExportChannel.kt` encodes, saves to MediaStore, and shares through `LumoraFileProvider`.
- `lib/product` is Product Studio. The domain is pure Dart: `product_mask.dart` (vector mask document), `product_mask_codec.dart` (LMSK v2 file format), `product_composition.dart` (real-alpha compositor), `product_templates.dart` (12 templates), `product_edit.dart` (immutable edit and template snapshot), `product_render.dart` (`renderProduct`, the one render contract, and export planning), and `product_segmentation.dart` (the provider boundary; the app binds `UnavailableSegmentation`). Flutter-facing parts: `product_session.dart` (undo history), `product_autosave.dart`, `product_preview.dart` (isolate previews), `product_canvas.dart`, `product_panels.dart`, `product_workspace_screen.dart`, and `product_export_screen.dart`. Product projects are manifest schema 2 and export through `ExportJob.product`. The local U²-NetP/ONNX proof runs only under Git-ignored `.experiments/` with `tool/product_model_poc.py`; no model or runtime ships in the app.
- `lib/l10n` contains the English and Indonesian ARB sources. Generated delegates use the existing `material_ui` package. Studio display strings are mapped from stable registry IDs at the UI boundary.
- `android` contains the Flutter runner (`FlutterFragmentActivity`), the media import channel, the photo picker backport declaration, and the Android 24–30 and Android 31+ splash resources. The app requests no permissions.

```mermaid
flowchart LR
    App[LumoraApp] --> Preferences[Device preferences]
    App --> Shell[StudioShell]
    App --> Sweep[Launch sweep of abandoned imports]
    Shell --> Home[Home and Quick Create]
    Shell --> Directory[Studio directory and details]
    Directory --> Registry[Studio registry and capabilities]
    Home --> Import[Import source screen]
    Directory --> Import
    Import --> Picker[Android photo picker or SAF]
    Picker --> Copy[Private copy in no_backup/session_imports]
    Copy --> Validate[Signature, structure, EXIF, limits]
    Validate --> Preview[Bounded preview and metadata]
    Preview --> Workspace[Creative workspace]
    Workspace --> Session[EditorSession: EditState history and dirty state]
    Workspace --> Canvas[Neutral canvas: zoom, pan, crop, compare]
    Session --> Recipe[RenderRecipe: look x intensity + manual]
    Recipe --> Engine[ProcessingEngine worker isolate: LUT, vignette, grain, histogram]
    Engine --> Canvas
    Definitions[Bundled preset JSON] --> Recipe
    Custom[Custom presets in preferences] --> Recipe
    Session -->|release| Copy
    Session --> Autosave[ProjectAutosaver]
    Autosave --> Projects[no_backup/projects: source, manifest, thumbnail]
    Projects --> Library[Project library and Home]
    Library --> Workspace
    Projects --> Export[ExportJob: decode original, render isolate]
    Export --> Encode[Android Bitmap encoder in cache/exports]
    Encode --> Gallery[MediaStore Pictures/Lumora]
    Encode --> Share[FileProvider and share sheet]
```

## Product constraints

Keep guest access and initial workflows offline-first and free-first. Preserve originals through non-destructive editing. Keep media private and process locally. Enable account integrations only when real authentication exists. Photo import, preview, geometry editing, presets, and Light, Color, and Effects adjustments are implemented and run locally. Projects, export, gallery saving, and Android sharing are implemented; their Android runtime checks are pending. Detail and on-device AI enter in their implementation phases. Ordinary photographic adjustments are deterministic filters and are not described as AI. Enable workflows when the app can report real outcomes. The app currently ships English and Indonesian, including native Material control labels.

See the [roadmap](ROADMAP.md), [design system](DESIGN_SYSTEM.md), [decisions](DECISIONS.md), and [device QA](DEVICE_QA.md).

## Phase 08 · Social design

The Social shortcut and studio detail use the existing local photo import. `lib/design` separates an immutable normalized document, bounded undo history, shared renderer, asset snapshots, profile storage and workspace. The page renders in output coordinates. Selection and viewport transforms stay in the widget. Export opens the original source, checks resources and uses the Phase 06 platform encoder, history and result screen. Projects write schema 3 for Social only. Photo and Product retain schemas 1 and 2. Brand profiles live under private `brands/` beside projects.

Since the 2026-12-19 pass: `design_editor` and `design_geometry` hold selection, layer operations and snapping; `design_templates` the layouts; `design_autosave` serialized saving; `design_start` blank, template and studio-transfer entry. Social autosaves, so leaving no longer prompts unless saving fails. Designs write schema 3 or 4.

Since Phase 08C: `design_assets.dart` (`AssetVault`) stores Social images as original files under `projects/<id>/assets/` with 1024 px previews in `previews/`, and designs that use them write schema 5. The library keeps only `DesignOutline`s; `ProjectLibrary.openDesign` reads a whole page and `upgradeDesign` moves embedded images of schema 3 and 4 into files when a design opens. Export decodes each image from its original at the drawn size. See [decisions](DECISIONS.md).

## Phase 09 · Campaign Studio

`lib/campaign` turns a brief, a product catalog, a brand snapshot, layout packs and sizes into ordinary Social projects. Campaigns live in private `campaigns/<id>/` beside `projects/`: `campaign.json` (campaign schema 1, no image bytes) and an `AssetVault` with the product photos and logo. The domain (`campaign_model`, `campaign_csv`, `campaign_packs`, `campaign_binding`, `campaign_plan`) has no widget state. `campaign_queue` runs one design at a time and persists every transition; `campaign_generator` publishes each design as a Social schema 5 project that owns copies of its images, so deleting a campaign never affects its designs. `campaign_export` and `zip_writer` export sequentially through the Social `exportDesign`. `campaign_session` connects them for the screens (`campaign_screens`, `campaign_choices`, `campaign_catalog`, `campaign_results`). The studio is early access through `StudioCapability.batchDesign`.

```mermaid
flowchart LR
    Brief[Brief and products] --> Plan[Plan: designs, blocked, storage]
    Packs[Layout packs and sizes] --> Plan
    Brand[Brand snapshot] --> Plan
    Plan --> Queue[Queue: one design at a time]
    Queue --> Project[Social schema 5 project with own images]
    Project --> Results[Results and Social editor]
    Results --> Export[Sequential export folder]
    Export --> Zip[Optional stored ZIP]
    Export --> Gallery[Gallery and share]
```

## Phase 10A · Multimedia foundation

`lib/multimedia` is a domain without screens: `timeline` (tracks, clips, gaps, time mapping), `media_codecs`, `video_export` (settings and checks), `media_job` (state of one native job) and `multimedia_platform` (the bridge to `MultimediaChannel.kt`). See [research](MULTIMEDIA_ENGINE_RESEARCH.md).

## Phase 10B · Video Studio

`lib/video` builds on that domain. Data: `video_asset` (limits, metadata checks), `video_project` (schema 6 content), `video_editor` (selection, edits, undo). Files: `video_autosave`, `frame_cache`, `mp4_check`. Device: `video_platform` is the only bridge, `timeline_player` drives the preview, `video_export_job` runs and verifies one export. Screens: `video_import_screen`, `video_workspace` with `video_stage`, `video_timeline`, `video_tools`, and `video_export_screen`.

Kotlin: `VideoChannel` (entry, path checks), `VideoInspector` (metadata, frames), `VideoPlayer` (ExoPlayer into a texture), `VideoExporter` (Transformer), `MediaWorker` (a background thread that survives a stuck parser). `MediaImportChannel` copies videos, `ExportChannel` saves them to Movies/Lumora.

```mermaid
flowchart LR
    Pick[Picker] --> Copy[Private copy] --> Inspect --> Project[Schema 6 project]
    Project --> Editor --> Preview[ExoPlayer texture]
    Editor --> Job[Export job] --> Engine[Transformer] --> Check[File check] --> Save[Gallery or share]
```

Tests use `FakeVideoPlatform`: they prove Lumora's reactions, never that a codec works.
