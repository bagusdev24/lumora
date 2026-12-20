# Multimedia engine research · Phase 10A

> **After Phase 10B (2026-12-20):** Media3 was approved and is in use. Two choices differ from this document: the preview uses an ExoPlayer playlist instead of `CompositionPlayer`, and events are method calls instead of an `EventChannel`. Stills and metadata use platform classes, so `media3-inspector` was not added. Measured APK increase: see [progress](PROGRESS.md). Decisions: [10B](DECISIONS.md#phase-10b--video-engine).

Researched 2026-12-20. Nothing here is a user-facing feature: Video Studio and Audio Studio stay "in development". No dependency was added. This is engineering research, not legal advice.

Labels: **SOURCE** (official page or published artifact), **MEASURED** (here, on the host), **ESTIMATE**, **NOT VERIFIED**. Everything that needs a device is PENDING_MANUAL_QA.

## Recommendation

Use **AndroidX Media3 1.11.1** through a small Kotlin bridge owned by Lumora:

| Job | Component |
| --- | --- |
| Preview, one clip | ExoPlayer with `setVideoEffects` (stable) |
| Preview, several clips plus one audio track | `CompositionPlayer` (experimental API) |
| Export | `Transformer` with the same `Composition` |
| Metadata and stills | Media3 Inspector, with platform `MediaMetadataRetriever` as the alternative |
| Codec questions | Platform `MediaCodecList` (bridge exists, see proof of concept) |

Fallbacks, in order: a smaller size or frame rate that the person picks; stream copy when nothing but the container changes; a clear refusal. A software codec is used when the device offers one through `MediaCodecList`. If `CompositionPlayer` proves unreliable on devices, preview clip by clip with ExoPlayer and keep `Transformer` for export. FFmpeg is not a fallback now.

**Needs owner approval before 10B:** adding the Media3 dependencies listed under "Dependency impact".

## Decision matrix

| | A. Media3 | B. Own MediaCodec pipeline | C. FFmpeg | D. Flutter packages |
| --- | --- | --- | --- | --- |
| License | Apache-2.0 | Platform API | LGPL 2.1+, GPL if built with GPL parts | Mixed: BSD-3 (`video_player`), MIT (`just_audio`, `media_kit`) |
| Offline | Yes | Yes | Yes | Yes |
| minSdk | 23 (project: 24) | 24 works | Depends on the build | 24 for `video_player_android` |
| Hardware codecs | Yes, through MediaCodec | Yes | Not by default | Playback only |
| Playback | Yes | All custom | Custom | Yes |
| Trim, join, effects, export | Yes | All custom | Yes | No for the packages above |
| Audio mixing | Yes, sequences are mixed | All custom | Yes | No rendered export |
| Timeline model | `Composition`, sequences, gaps | Custom | Filter graphs as text | No |
| Native code shipped | None in the seven AARs inspected | None | Large `.so` per ABI | `media_kit`: libmpv |
| Size | 4.5 MB of AARs before shrinking | 0 | 24.5–71.9 MB AAR, all ABIs | Low to high |
| Memory, battery | Hardware path, surfaces stay native | Same, if done right | CPU work, hotter (ESTIMATE) | Not applicable to export |
| Maintenance | Google, active, releases through December 2026 | Lumora owns every device bug | `ffmpeg-kit` is archived; a community fork exists | Varies |
| Testability | Domain on the host; native needs a device | Same, with far more native code | Same | Same |

A wins because it is the only option with playback, editing and export in one model, no native binaries, a permissive license, and no SDK change. B repeats what Media3 already solves. C adds distribution duties and size. D cannot export: `video_player_android` uses ExoPlayer 1.9.2 for playback only, and combining it with Transformer 1.11.1 would force one shared Media3 version.

Packages that wrap export (for example `pro_video_editor` 2.62.0) exist. They would put a third party between Lumora and the engine, and were not audited.

## What Media3 supports

| Need | Status | Note |
| --- | --- | --- |
| Trim, join, reorder, gaps, remove audio | Supported | `setStartPositionUs` and `addGap` exist in the 1.11.1 classes |
| Crop, rotate, flip, scale, aspect ratio | Supported | `Crop`, `ScaleAndRotateTransformation`, `Presentation` |
| Speed | Supported | Takes a floating-point factor; Lumora stores an exact ratio |
| Text and image overlays | Supported | Bitmap overlays; text layout must match Lumora's own renderer |
| Color, LUT, brightness, contrast, HSL | Supported | GL shaders |
| Blur, vignette, grain | Blur supported; vignette and grain need custom shaders | |
| Background music and volume | Supported | Second audio sequence; gain through `AudioProcessor` |
| Transitions (crossfade) | Requires custom work | Overlapping sequences; preview of several video sequences is documented as "in active development" |
| Preview of several clips | Experimental | Single asset, single sequence, and one video plus one audio sequence are the documented supported cases |
| Picture in picture preview | Not ready | Same documented limit |
| HDR | Limited | Editing from API 33, tone mapping to SDR from API 29 with device support |
| Parallel exports | Not planned | One job at a time by design |
| WAV output | Limited | `WavMuxer` exists since 1.11.0 but needs a custom `Muxer.Factory`. With audio processors, raw output stayed compressed until a fix in the 1.12 line, so 10C should write WAV itself or wait for stable 1.12 |
| Edit-list trimming | **Do not enable** | The documentation warns that "deleted" footage stays hidden in the file: a privacy risk |

1.12.0 was at rc01 on the research date. Stay on 1.11.1 until 1.12 is stable; it also raises minSdk to 24, which the project already meets.

## Other candidates

- `AudioTrack`: playback of rendered PCM; only needed if Media3 preview is not enough. `AudioRecord`: recording, outside Phase 10, and needs a microphone permission.
- OpenGL ES: used through Media3 effects. No separate GL engine.
- `just_audio`, `audioplayers`, `flutter_soloud`: playback, no rendered export. Not needed.
- Oboe (Apache-2.0): low-latency audio. No need in an editor.
- RNNoise (BSD-3-Clause, last pushed February 2025): a small neural noise suppressor. Deferred. Needs an NDK build, 48 kHz mono frames, and a check of where its trained weights come from, the same question that blocks the Phase 07 model.
- Rust: no measured reason.

## Licensing

| Component | License | Duties |
| --- | --- | --- |
| Media3 | Apache-2.0 (POM) | Keep the license and notices in the app's license page |
| FFmpeg | LGPL 2.1+, GPL with `--enable-gpl` | Dynamic linking, matching source, notices. Many common filters (`eq`, `boxblur`, `hqdn3d`) are GPL |
| `ffmpeg_kit_flutter` | LGPL-3.0, discontinued; repository archived | Not usable long term |
| `ffmpeg_kit_flutter_new` | LGPL-3.0, with separate GPL variants | One community maintainer; enabled components must be checked per artifact |

**Codec patents are a separate matter from software licenses.**

- Via LA's AAC FAQ says a license is needed by makers of end-user encoder or decoder products, that Google does not pay for Android manufacturers, and that distributing AAC files carries no fee. Entry fee 15,000 USD, or 1,000 USD for small entities.
- Lumora would call the codecs already on the phone and ship none. Whether an app that only calls platform codecs owes anything is **unresolved** and needs a lawyer before commercial release.
- H.264 terms could not be read from Via LA's pages on the research date: **NOT VERIFIED**. HEVC has several pools; do not offer HEVC export in the first version.
- VP8, VP9, AV1, Opus, FLAC and WAV avoid most of these pools, but MP4 with H.264 and AAC is what other apps accept.

Security history: the OSV database listed no advisories for `media3-exoplayer` on the research date. That covers the library, not the phone's codecs, whose fixes arrive with system updates.

## Android compatibility

| | Project | Media3 1.11.1 |
| --- | --- | --- |
| minSdk | 24 | 23 |
| compileSdk | 36 | 36 or higher |
| targetSdk | 36 | |
| AGP / Gradle / Kotlin | 9.3.1 / 9.5.0 / 2.4.20 | No change needed (metadata only; not compiled together yet) |
| Java target | 17 | |
| Flutter / Dart | 3.50.3 / 3.14.3 | |
| ABIs | arm64-v8a, armeabi-v7a, x86_64 | No native libraries, so none is excluded |

No upgrade is required. Media3's AARs declare `ACCESS_NETWORK_STATE` and `WAKE_LOCK`. Neither allows network access, but Lumora requests no such permission today: remove both with `tools:node="remove"` unless a device test shows a need.

Devices differ in sizes, frame rates, profiles and how many codecs can be open. `isHardwareAccelerated` is known only from API 29. `MediaCodecList` is the device's claim; only an export proves it.

## Format matrix

Platform support on phones (SOURCE: Android supported media formats). "Import" is the plan, not a feature.

| Format | Import plan | Decode | Encode | Export plan |
| --- | --- | --- | --- | --- |
| H.264 | 10B | Yes | Baseline: yes. Main: recommended from 6.0 | 10B, MP4 |
| HEVC | 10B if the device decodes it | 5.0+ | Device-dependent | No |
| VP8 | Later | Yes | 4.3+ | No |
| VP9 | Later | 4.4+ | Device-dependent | No |
| AV1 | Later, if decodable | 10+ | 14+ | No |
| AAC-LC | 10B | Yes | Yes | 10B in MP4, 10C as M4A |
| MP3 | 10C | Yes | No platform encoder | No |
| WAV (PCM) | 10C | Yes | Yes | 10C |
| FLAC | 10C | Yes | Yes | Later |
| Opus | 10C | 5.0+ | 10+ | No |

| Container | Read | Write |
| --- | --- | --- |
| MP4, M4A | Yes | Yes |
| MOV | Often works as an MP4 relative; NOT VERIFIED, not promised | No |
| WebM | Yes | `WebmMuxer`, not planned |
| MKV | Yes | No |

A container never proves its codecs: inspect the tracks, then ask the device. First workflow: **MP4, H.264 + AAC, SDR, up to 1080p, 24/30 fps, 60 fps when the device accepts it.** No 4K promise.

## Timeline

Implemented as a pure domain in `lib/multimedia/timeline.dart` (HOST_TESTED):

- Integer microseconds. **Source time** counts from the start of an asset, **timeline time** from the start of the project. Ranges exclude their end.
- A track is an ordered list of clips and gaps. A position is the sum of the durations before it, so overlaps inside a track cannot be represented. This matches Media3's `EditedMediaItemSequence`.
- Speed is an exact ratio from 1/4 to 4, with terms up to 1000. Clip duration = trimmed source ÷ speed, rounded once per clip, so error does not accumulate inside a clip.
- Splitting gives two clips that meet at one source time. At uneven speeds the total can move by 1 µs.
- The project lasts as long as its longest track.
- Edits return new values. Undo keeps the previous document, bounded like the other studios.
- Minimum clip length 100 ms.

Overlays (text, image, brand) come in 10D as timed items that reuse Social's normalized layer geometry. Transitions also wait for 10D.

## Playback

- Kotlin owns the player. Dart sends commands and receives state changes plus a position at about 10 Hz; Dart never receives frames.
- Prefer Flutter's `TextureRegistry.SurfaceProducer`: it composes with Flutter UI and handles surface loss. Platform views are the fallback. Surface recreation after backgrounding is a manual test.
- `CompositionPlayer` accepts calls from one thread only and has a scrubbing mode.
- One player at a time. Release it when the app goes to the background or an export starts, then restore position from Dart.
- Thumbnail strips cover fast scrubbing; the player seeks when the finger slows.

## Preview and export contract

One Kotlin function turns a validated timeline into one `Composition`; preview and export both use it. That makes order, trim, gain and effects the same by construction, not the pixels.

| Aspect | Expected | Planned check |
| --- | --- | --- |
| Duration | Within one frame | Read the exported file |
| Trim boundary | Within one frame | Fixture with a numbered frame counter |
| Audio and video sync | Within 40 ms | Fixture with flash and beep |
| Color, SDR | Mean difference at most 3/255, encoder loss included | Decode chosen frames |
| Overlay position | Within 1% of the frame | Corner markers |

The numbers are proposals. Known differences: preview can drop frames and use a smaller surface; H.264 output uses 4:2:0 color; the encoder may change the bitrate.

## Audio

- Media3 decodes to PCM and runs `AudioProcessor`s in preview and export, so gain, fades and later an equalizer are rendered, not only heard.
- Mix at 48 kHz stereo. Resampling and mono to stereo happen before mixing.
- Gains in dB; fades as envelopes on clip edges; a limiter after the mix to prevent clipping.
- Peak normalization needs one analysis pass, streamed. It is not loudness normalization, and the UI must say so.
- Equalizer: biquad filters in an `AudioProcessor` (10C). Nothing here is AI and it is not labelled as such.
- Output: M4A (AAC-LC) and WAV (16-bit PCM). WAV is limited to 4 GiB by its header, about 6 hours of 48 kHz stereo.

## Video effects and presets

Photo Studio's CPU renderer is not used per frame. At 1080p30 it would have to process 62 million pixels each second while decoding and encoding.

Reusable: the typed `Adjustments` values, and the idea of baking the color pipeline into a 33³ table (`Lut3D.bake`). Media3 takes a 3D LUT. The existing table uses a non-linear shaper (exponent 1.6) that a standard LUT does not have, so either bake a separate table without it or write a small custom shader; compare both with the photo renderer first. Vignette and grain depend on position and are not in the table.

Color stays SDR BT.709. HDR input is tone-mapped to SDR where the device supports it (API 29+); otherwise the import says the clip is not supported. "Interpret HDR as SDR" looks washed out and is not used.

Presets (10E) are versioned data: typed adjustments, gains and filter settings with the capabilities they need. No scripts, shader text or native commands in a preset. A preset whose operation is missing is shown disabled.

## Native bridge

`lumora/multimedia` is a `MethodChannel`, like the two existing channels. Pigeon is not justified for this number of calls. 10B adds an `EventChannel` for job and player events.

| Command (planned unless noted) | Payload |
| --- | --- |
| `codecs`, `videoEncoderFor` (**implemented**) | None; size, frame rate and bitrate |
| `inspect` | Project id and asset name → duration, tracks, rotation, HDR flag |
| `player.*` | Timeline JSON, position |
| `export.start`, `export.cancel` | Job id, timeline JSON, settings |

Rules: media is named by project id and asset name, and Kotlin builds the path and checks that it stays inside the project; each event carries the job id and late events are dropped; errors are stable codes; Kotlin owns player, codecs, surfaces and the temporary file, and releases them in `onDestroy` and on cancel.

## Storage and project format

- Media lives in `projects/<id>/assets/`, copied as a stream with the same staging, size, free-space and cancel rules as image import. Never in JSON, never read whole into Dart. Gallery originals are not touched.
- The photo importer's 64 MiB limit and Dart-side whole-file validation do not fit video. Video needs its own native path: photo picker with `VideoOnly`, or the document picker, then inspection in Kotlin.
- Proposed manifest: **schema 6**, studio `video` or `audio`, with a `timeline` object (version 1), assets with name, size, duration and tracks, and export history. Schemas 1–5 and campaign schema 1 do not change. Not written yet: the format should be fixed together with the first saved project in 10B. `Project` requires an image `source`; 10B must make that optional for schema 6 or keep video outside it. Decide this first.
- Autosave, recovery, duplicate, delete and damaged-manifest handling follow the Phase 06 and 08C rules. A missing asset keeps its clip with a warning and blocks export.

Proposed limits, to be confirmed on devices:

| | Limit |
| --- | --- |
| Imported video | 2 GiB, 30 minutes, 3840 × 2160 decode if the device accepts it |
| Imported audio | 1 GiB, 3 hours |
| Timeline | 30 minutes, 50 clips, 1 video and 2 audio tracks in 10B–10C |
| Free space before import | File size + 256 MiB |
| Free space before export | Estimated output + 256 MiB |

## Thumbnails and waveforms

- Thumbnails: 160 px on the long edge, at most 60 per clip, taken at sync frames, stored in `previews/` as derived files.
- Waveform: decode in chunks, keep minimum and maximum per 10 ms, 16-bit: about 1.4 MB per hour. PCM is never held whole.
- Cache key: asset name and settings version. Assets never change, so nothing else invalidates it. Both jobs are cancellable and stop for playback or export.

## Memory and resources

One 1080p frame is about 3 MB as YUV 4:2:0 and 8 MB as RGBA; 4K is four times that. Decoder, encoder and GL queues each hold several (ESTIMATE: 100–250 MB native at 1080p; NOT VERIFIED).

- One player **or** one export, never both, and never beside a Social export or campaign run.
- No frame queue of our own. Overlay images decode at drawn size; the PNG whole-decode risk from 08C applies here too.
- Refuse to start when the system reports low memory. Watch `PowerManager` thermal status (API 29+) and pause offers, not silent quality cuts.
- Output goes to a temporary file in the exports folder and is renamed when finished; cancel, failure and the next launch remove leftovers.
- Exports stop when the app closes. Surviving that needs a foreground service and is not in 10B.

## Export

- Settings and checks are implemented in `lib/multimedia/video_export.dart` (HOST_TESTED): 24/30/60 fps, up to 1920 × 1080 either way round. Odd sides, upscaling, raised frame rate, unsupported rate and bitrate are reported, never corrected silently.
- `Transformer` can fall back to another size or format by itself. Turn that off (`setEnableFallback(false)` on the encoder factory), so the file always matches what the person chose.
- Starting bitrates 5 Mbps (720p) and 10 Mbps (1080p), ×1.5 at 60 fps: Lumora's choice, above Android's 2 Mbps recommendation for 720p, to be tuned on devices.
- Progress is polled from Transformer. Finished files use the existing share sheet. Save to gallery needs a video branch: `ExportChannel` accepts only JPEG and PNG today.
- Location and camera metadata of sources must not reach the output: check the exported file.

## Dependency impact

Proposed for 10B, all `1.11.1`, Apache-2.0, from Google's Maven repository:

| Artifact | AAR bytes |
| --- | --- |
| media3-transformer | 506,251 |
| media3-exoplayer | 1,703,377 |
| media3-effect | 402,882 |
| media3-common | 644,502 |
| media3-extractor | 823,954 |
| media3-muxer | 109,910 |
| media3-inspector | 39,855 |
| container, datasource, database, decoder | 262,548 |
| **Sum** | **4,493,279** |

Plus Guava, and smaller AndroidX and Kotlin libraries, some already present. The sum is download size of the libraries **before** R8 removes unused code. The APK increase is **not measured**: that needs the dependency. Budget for approval: at most +3 MB on the ARM64 APK, measured in the first 10B build. `pubspec.lock` is unaffected, because this is a Gradle dependency.

For comparison, the FFmpeg fork's 3.0.0 AARs: min 24.5 MB, video 39.0 MB, full 62.5 MB, full-gpl 71.9 MB, for all ABIs.

## Security

| Threat | Protection |
| --- | --- |
| Malformed containers, hostile metadata | Inspect in Kotlin with a time limit, range-check every number in Dart, never show raw metadata as markup |
| Excessive size, duration, dimensions | Limits above, before decoding |
| Codec exhaustion | One job, always released, errors mapped to codes |
| Path traversal, links | Validated ids and asset names, canonical path check, regular files only |
| Full disk | Check before, handle `ENOSPC` during, delete partial files |
| URI permissions | Read once during import; no persisted grants |
| Private data in exports | No source metadata; no edit-list trimming |
| Playing from the network | Accept only local files; no `INTERNET` permission |

Platform codecs parse untrusted data in a separate system process; patches come from the phone vendor. This is a self-review, not an audit.

## Interface direction

Patterns in mobile editors (CapCut, VN, LumaFusion, Premiere) were checked through public reviews and one design article from IMG.LY; the apps were not opened, so details are limited. Useful points: the timeline maps time to space and stays left to right in every language; keep the preview large and let the timeline collapse; show common tools instead of hiding them in menus; keep a ruler visible when zooming.

Lumora's own direction, within Glacier Blue, Plus Jakarta Sans and `material_ui`:

- **Phone:** neutral preview, transport row, timeline, contextual bottom toolbar that changes with the selection. Fixed playhead in the center; the timeline moves under it.
- **Tablet:** preview and timeline on the left, inspector panel on the right. **Landscape phone:** timeline across the full width, tools as a side rail.
- Trim handles are at least 48 dp to touch, even if drawn thinner, and have step buttons of one frame, since dragging is not accessible to everyone. Clips are announced with name, position and length.
- Waveforms use one color with clear contrast in both themes; clipping is marked with an icon as well as color.
- At 200% text the tools scroll and the timeline keeps its height.
- Landing, library, import, export settings, progress, result and recovery reuse the Photo and Campaign screens. Audio workspace: waveform first, mixer as a second tab.

No screen was designed in detail or built.

## Testing

| Level | Covers |
| --- | --- |
| HOST_TESTED | Timeline, settings, codec report parsing, job states |
| TESTED_MOCK | The channel contract. Not evidence of codec behavior |
| NATIVE_COMPILE_VERIFIED | `MultimediaChannel.kt` |
| PENDING_MANUAL_QA | Every codec, playback and export result |

10B fixtures: short synthetic clips (frame counter, flash and beep, portrait rotation, truncated file), generated by a script and small enough to commit.

## Proof of concept

Built without new dependencies:

| Part | State |
| --- | --- |
| A. Timeline domain | IMPLEMENTED, HOST_TESTED |
| B. Codec and container model, export settings | IMPLEMENTED, HOST_TESTED |
| C. Bridge `lumora/multimedia`, read-only codec queries | IMPLEMENTED, TESTED_MOCK, NATIVE_COMPILE_VERIFIED |
| D. Media3 integration | BLOCKED: waiting for approval of the dependency |
| E. Time mapping, validation and job tests | HOST_TESTED, 32 tests |
| F. Device probe `integration_test/multimedia_probe_test.dart` | Prepared, not run. It can erase Lumora's data on that phone, see [device QA](DEVICE_QA.md) |

No screen uses any of it. Studio capabilities are unchanged. The ARM64 release build with the bridge is 22,516,377 bytes, the same as before (MEASURED; `classes.dex` grew by 1.5 kB uncompressed and alignment absorbed it).

## Unresolved

1. Codec patent position for an app that calls platform encoders (lawyer).
2. Real APK increase from Media3 (measure after approval).
3. `CompositionPlayer` stability on real phones, especially low-end.
4. How `Project` represents a project without an image source.
5. LUT shaper: separate table or custom shader.
6. Limits and bitrates above.

## Sources

- Media3 [release notes](https://developer.android.com/jetpack/androidx/releases/media3), [supported formats](https://developer.android.com/media/media3/transformer/supported-formats), [transformations](https://developer.android.com/media/media3/transformer/transformations), [Composition](https://developer.android.com/media/media3/transformer/composition), [CompositionPlayer](https://developer.android.com/media/media3/transformer/compositionplayer) and its [reference](https://developer.android.com/reference/androidx/media3/transformer/CompositionPlayer), [tone mapping](https://developer.android.com/media/media3/transformer/tone-mapping)
- Media3 1.11.1 POM, module and AAR metadata from [Google Maven](https://dl.google.com/android/maven2/androidx/media3/media3-transformer/1.11.1/media3-transformer-1.11.1.pom)
- Android [supported media formats](https://developer.android.com/media/platform/supported-formats)
- FFmpeg [license](https://github.com/FFmpeg/FFmpeg/blob/master/LICENSE.md) and [legal page](https://www.ffmpeg.org/legal.html); [ffmpeg-kit](https://github.com/arthenica/ffmpeg-kit) (archived); [fork artifacts](https://repo1.maven.org/maven2/com/antonkarpenko/)
- Via LA [AAC license fees and FAQ](https://www.via-la.com/licensing-2/aac/aac-license-fees/)
- pub.dev entries for `video_player_android` 2.13.0, `just_audio` 0.10.6, `audioplayers` 6.8.1, `media_kit` 1.2.6, `flutter_soloud` 5.6.1, `pro_video_editor` 2.62.0
- [RNNoise](https://github.com/xiph/rnnoise), [Oboe](https://github.com/google/oboe), [OSV](https://osv.dev)
- IMG.LY, [Designing a timeline for mobile video editing](https://img.ly/blog/designing-a-timeline-for-mobile-video-editing/)
