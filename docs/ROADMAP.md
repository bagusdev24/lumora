# Roadmap

| Phase | Deliverable |
| --- | --- |
| 01 | Project foundation and Glacier Blue design system |
| 02 | Android splash, first-launch tour, offline guest profile, persistent preferences, and English/Indonesian localization |
| 03 | Home, studio details, Projects, unified local search, 12 preset collections, 24 presets, and favorites |
| 04 | Media import and universal creative workspace |
| 05 | Universal Preset Engine and Photo Studio |
| 06 | Project management, local export, and Android sharing |
| 07 | Product Studio and local background removal |
| 08 | Social Media Studio and brand kit |
| 09 | Campaign Studio and batch content generation |
| 10 | Video Studio and Audio Studio |
| 11 | Remaining creative studios |
| 12 | Advanced on-device AI, optimization, and release |

See [progress](PROGRESS.md) for implementation and runtime verification. Phase 04 delivered photo import, the workspace foundation, and geometry editing. Phase 05 delivered the local preset engine, Light, Color, and Effects adjustments, compare, histogram, Auto Enhance, and custom presets on the same session and geometry model. Sharpening and noise reduction (Detail) and device performance profiling carry forward. Phase 06 delivered local projects with autosave and recovery, the project library, full-resolution JPEG and PNG export through the same `RenderRecipe` contract, social sizes, Save to gallery, and the Android share sheet. Its Android runtime checks carry forward. Phase 07 delivers a manual Product Studio: brush-based background removal, backgrounds, position, shadow, product-only adjustments, 12 templates, product projects, and full-resolution export. Automatic background removal stays disabled until a model's commercial license is resolved, and Android runtime checks carry forward.

Phase 07Q host stabilization is complete. Android remains PENDING_MANUAL_QA under the [manual checklist](MANUAL_ANDROID_QA.md). The owner authorized Phase 08 to proceed independently. Model distribution remains blocked.

## Phase 08 · Social Media Studio

| Step | Deliverable |
| --- | --- |
| 08A | Normalized design document, layer order, history and shared canvas renderer |
| 08B | Local Brand Kit profiles, colors, typography, logos and assets |
| 08C | Post and Story import, layer selection and viewport gestures |
| 08D | Editable text, photo and shape layers, background and transforms |
| 08E | Save, reopen and duplicate using the project library |
| 08F | Full-size PNG, export history and result screen |
| 08G | Apply brand snapshots and manage profiles from the editor |
| 08H | Portrait and YouTube thumbnail formats |
| 08I | Layer arrangement and precise controls |
| 08J | Responsive layout, accessibility and bilingual copy |
| 08K | Offline regression, storage and rendering review |
| 08L | Manual Android verification and handover |

Deliver the Post and Story workflow through export before expanding formats. Keep the design engine independent of studio navigation.

## Phase 09 · Campaign Studio

| Step | Deliverable | Status |
| --- | --- | --- |
| 09A | Audit, research, campaign domain model | Host verified |
| 09B | Brief and product catalog | Host verified |
| 09C | CSV paste import with row preview | Host verified; file picker deferred |
| 09D | Data binding and brand snapshot | Host verified |
| 09E | 12 layout packs and multi-size generation | Host verified |
| 09F | Review, preview and editing in Social Studio | Host verified |
| 09G | Sequential queue, pause, cancel and recovery | Host verified |
| 09H | File-backed campaign storage | Host verified |
| 09I | Batch export, ZIP, gallery and share | Host verified; gallery and share on device pending |
| 09J | Responsive bilingual UI and accessibility | Host verified; TalkBack pending |
| 09K | Benchmarks, security self-review, visual QA | Host only |
| 09L | Verification, docs and APK | Android PENDING_MANUAL_QA |

### Phase 09 backlog

Deferred, not scheduled:

| Item | Today | Needs |
| --- | --- | --- |
| CSV and XLSX file picker | CSV is pasted text | A native document picker and device checks; an XLSX parser |
| Direct import from Photo or Product projects | Export to the gallery, then use the photo picker | A transfer that copies the image into the campaign |
| Multi-file share | One file or one ZIP | A native multiple-file share and device checks |
| Background generation | Runs only while the progress screen is open | A foreground service and device checks |
| Per-product copy variations | One copy set per product | Design work |

Phase 10A (research) and 10B (Video Studio core) are done on the host.

## Phase 10 · Video Studio and Audio Studio

Engine, evidence and limits: [multimedia engine research](MULTIMEDIA_ENGINE_RESEARCH.md).

| Step | Deliverable | Done when | Needs |
| --- | --- | --- | --- |
| 10A | Research, timeline domain, codec probe | Document reviewed; host tests pass | Done on the host |
| 10B | Video core, one vertical slice first: import one video, play, trim, export MP4, save, reopen | The slice works on a real phone; limits and cancel tested; APK increase measured. Then several clips, split, reorder | Built, with several clips, split, reorder, crop, turn, canvas and volume. Owner device tests are open |
| 10C | Audio core: import, waveform, trim, gain, fades, two-track mix, peak normalization, M4A and WAV | Export matches preview; no full PCM in memory | 10B bridge and storage |
| 10D | Speed, color, text and image overlays, transitions | Preview and export within the documented tolerances | Device evidence for `CompositionPlayer` |
| 10E | Video and audio presets, Brand Kit overlays, transfer from other studios | Presets are data; missing capabilities are disabled | 10C, 10D |
| 10F | Performance, security, accessibility, visual QA, APK | Manual checklist passed on at least one low-end and one mid-range phone | All of the above |

10B is host-complete and waits for the manual checks 10.1 to 10.28. 10C has not started.

## Phase 08C · Asset storage and memory (2026-12-19)

A milestone after the Phase 08 quality gate, separate from step 08C above. Host-complete: file-backed Social images (schema 5), lazy upgrade of schema 3 and 4 designs, an outline-only project library, original-quality import with bounded previews, export decoding at drawn size, ownership and cleanup, and storage categories. Android checks 08c.1–08c.11 in the [manual checklist](MANUAL_ANDROID_QA.md) remain PENDING_MANUAL_QA.

Carried into Phase 09 as a specific concern: PNG decoder peak memory. A PNG (and possibly WebP) is decoded whole before it is scaled, so a large PNG costs its full pixel size at preview rebuild and export, even when drawn small (host: +223 MiB peak for 36 MP to 500 px; JPEG +41 MiB). Up to the 24 MP PNG limit this is about 92 MiB per image, held one at a time and counted by the export preflight. Measure on low-memory Android devices before raising any limit. The 12-image limit per design stays for now.

The advanced pass of 2026-12-19 extends 08A–K on the host with layer management, typography, shapes, backgrounds, snapping, templates, autosave, studio transfer and JPEG. 08A–I first shipped as early access. 08J–K have focused host evidence for Post and Story. Remaining coverage includes the extra formats and Android runtime. 08L is PENDING_MANUAL_QA. See [progress](PROGRESS.md#phase-08--social-media-studio-early-access).
