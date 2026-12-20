# Device QA and automation safety

**Current owner decision · PENDING_MANUAL_QA.** Follow the [manual checklist](MANUAL_ANDROID_QA.md). No personal device ADB access or emulator downloads. Automated device instructions are deferred. Host work may proceed independently. The owner alone connects, installs on and tests personal phones.

These rules apply to every Android interaction: manual sessions, ADB commands, scripts, and agents. They exist because an automated text sequence in Phase 04 reached a messaging app instead of Lumora. That must never happen again.

## Before any interaction

1. Identify the intended device by serial (`adb devices -l`) and pass `-s <serial>` to every command.
2. Verify that the expected package is installed: `com.example.lumora`.
3. Verify the foreground activity: `adb -s <serial> shell dumpsys activity activities | grep topResumedActivity`.
4. Verify the intended UI state from the accessibility hierarchy (`uiautomator dump`), not from assumptions.
5. Confirm that the target is a permitted test surface: Lumora itself, or an explicitly allowed system picker showing QA fixtures.

## Before every input event

Revalidate the foreground package, the expected screen, and the intended target before each text entry, key event, tap, swipe, or gesture. A sequence of inputs is never sent blind. Revalidate between steps, not once per sequence.

## System pickers

- Allowed picker activities: `com.google.android.photopicker` (photo picker) and `com.android.documentsui` / `com.google.android.documentsui` (document picker).
- Confirm the picker activity and its UI hierarchy before each interaction. Never assume the picker is still in the foreground.
- Use only the dedicated QA album with approved fixtures. Never capture screenshots of the picker's main grids, because they show personal photos.

## When state is unexpected

Stop immediately. Do not type, tap, or press Enter, and do not continue the sequence. Report the observed package, activity, and screen.

## Never interact with

WhatsApp, Telegram, or any messaging app; email; social media accounts; banking apps; personal photos or documents; notifications; and contacts. Do not open, delete, or modify personal messages. Do not use the user's real accounts as automation targets.

## Device settings

Do not change system settings, including the navigation mode, without explicit approval. Restore any approved temporary setting and record it in [progress](PROGRESS.md).

## Preferred tools

1. Widget tests and Flutter integration tests drive the app through its own input pipeline and cannot reach other apps. Prefer them.
2. Scoped instrumentation that targets the Lumora package.
3. Global ADB input only when 1 and 2 cannot cover the check, and only under the rules above.

If safe automation cannot be guaranteed, run widget and integration tests only and request manual runtime verification. Report unverified checks separately from verified ones.

## Fixtures

Use project-owned fixtures from `test/fixtures` and `tool/generate_media_fixtures.py`. Record SHA-256 hashes before and after a session to confirm sources are unchanged.

## Device suites delete Lumora's data

**Never run `flutter test integration_test/...` on a phone whose Lumora projects matter.** Checked in the pinned Flutter 3.50.3 tool on 2026-12-20:

- It uninstalls the app when the tests end, unless `--no-uninstall` is given.
- If the test build cannot be installed over the existing app, it uninstalls that app first. `--no-uninstall` does not prevent this. The ARM64 release APKs have version code 2001 and the test build has 1, which Android normally refuses as a downgrade.

Uninstalling removes all projects, campaigns, brands and presets, because they exist only in the app's private storage. Use a phone without Lumora, or one whose Lumora data can be lost. Save wanted exports to the gallery first.

## Phase 06 on-device suite

`integration_test/photo_studio_test.dart` checks autosave, reopening after a fresh app instance, JPEG and PNG export through Android's encoder, EXIF orientation, a 12 MP export, and cancellation. It runs inside Lumora through Flutter's input pipeline, so it cannot reach other apps. It uses fixtures embedded from `test/fixtures/media`, writes to `qa_projects` and `exports/qa` in Lumora's private storage, and deletes them when it finishes.

1. Run the read-only preflight above: serial, package, and foreground activity. Run only when the device is idle or a dedicated test device. If another app is in the foreground because someone is using the phone, do not start.
2. Run `.fvm/flutter_sdk/bin/flutter test integration_test/photo_studio_test.dart -d <serial>` and record the `QA:` timing lines with the device model and build mode (debug unless stated).
3. Verify these manually, by a person, on the device: Save to gallery (Android 10+, the photo appears in Pictures/Lumora), the share sheet (opens, the person chooses, nothing is sent automatically), process-death recovery (force stop while editing, then reopen), export in airplane mode, and TalkBack on the library and export screens.

The suite never opens the system picker, the gallery, or the share sheet. Those surfaces show personal photos and contacts.

## Phase 07 Product Studio checks (pending)

No device run has covered Product Studio. When a dedicated or idle device is available and the person confirms, verify by hand inside Lumora only: brush feel and pinch zoom on the mask, a background photo picked through the system picker from a test album, autosave after force stop and reopen, PNG and JPEG export through Android's encoder, Save to gallery, the share sheet (the person chooses; nothing is sent automatically), and TalkBack on the workspace and export screens. Use the synthetic `product_alpha.png` fixture or project-owned images only.

Phase 07Q still needs an authorized session. Include strokes 100–101, undo during long histories, repeated open/close and background replacement, cancellation, process recovery, TalkBack and measured peak memory. Keep personal gallery and sharing checks manual.

### 07Q-H · Android product encoder

After the safety preflight, use the pinned Flutter SDK to run `flutter test integration_test/product_export_test.dart -d <serial>` on an authorized Android target. This input-free check uses an embedded copy of the 64 × 48 synthetic product fixture and a unique private QA directory. It requests native PNG and JPEG encodes at 128 × 96, decodes the results and checks color, erase coverage, the translucent ring, black and white mattes, EXIF signature absence, unchanged source bytes and work-file cleanup. It does not exercise the picker, interactive editing, gallery or sharing. Run the Phase 06 suite separately. Record device, OS, memory, build mode and results before closing the gate.
