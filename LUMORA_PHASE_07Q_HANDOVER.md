# Lumora Studio · Phase 07Q host quality gate

**16 December 2026 · Manual Product Studio · Host verification passed**

The host stabilization milestone is complete. Android runtime readiness, production distribution and full Phase 07 remain open. Phase 08 may proceed independently by owner request. The changes are local and uncommitted on top of c31e51e. This report summarizes the recorded run in docs/PROGRESS.md. It contains no source code, APKs or screenshots.

## Handover scope

Acknowledge the host results and keep the remaining gates separate. 07Q-H is PENDING_MANUAL_QA for Phase 05–07. The owner will test manually with synthetic fixtures. Do not access the phone via ADB or download emulators or system images. Follow AGENTS.md and docs/DEVICE_QA.md. Never send blind input or automate gallery publication or sharing on a personal device.

Keep Photo schema 1 and Product schema 2 compatible. Preserve local processing, original media, Glacier Blue and the manual workflow. Automatic segmentation must stay disabled while licensing and production inference remain unresolved.

## Phase 07Q-H · PENDING_MANUAL_QA

The owner chose manual personal-phone QA and authorized Phase 08 in parallel. No ADB access to personal devices, emulator downloads or system image installation. Initial device inventory was empty. No Android interaction, device measurements, new screen captures or Android pass claims. See [manual checklist](docs/MANUAL_ANDROID_QA.md). No confirmed Android defects yet. Runtime memory, frame timing, 100-stroke undo, native codecs, persistence under process death and system flows remain open. No production readiness claim.

Before the manual-only decision, the pinned SDK host regression run passed 402 tests. Format, analyzer, host tests, debug and split release builds, signature checks and whitespace check exited 0. A separate host-only PNG fixture check passed. The new Android product encoder integration test was analyzed but not run on Android. SHA-256 checks passed for all ten host media fixtures. The release archives contained no experimental paths, Python scripts, ONNX runtime or model files and requested no network permission. All four rebuilt APKs use debug certificates.

Under build/app/outputs/flutter-apk the debug, ARMv7, ARM64 and x86_64 split artifacts remain 166,689,914 / 18,888,169 / 20,940,445 / 22,241,733 bytes respectively. The manual package is a copy of the ARM64 split under build/manual-07Q/Lumora-07Q-arm64.apk, SHA-256 212d8194207a9bd960c1a3a7571fef0f32a04c85f3e59deef6682683d3fcbbed. The same ignored directory contains fixtures.zip and SHA256SUMS. These local artifacts are not included in Git.

Model technical status remains EXPERIMENTAL, commercial license PENDING, distribution BLOCKED and production feature DISABLED.

## Earlier host evidence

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

No device interaction. The owner will handle runtime verification manually. Phase 05–07 device QA remains pending, including native gallery, sharing, TalkBack, process death and mobile profiling. Model status remains EXPERIMENTAL, commercial license PENDING, distribution BLOCKED and production feature DISABLED.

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
