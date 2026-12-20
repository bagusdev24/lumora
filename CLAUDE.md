# Lumora Studio · Claude Code

[AGENTS.md](AGENTS.md) is the shared instruction file for every coding agent (Codex and Claude Code). Follow it first. This file only adds what Claude Code needs to resume work.

## Start here

1. Read [AGENTS.md](AGENTS.md), then the latest phase and checkpoint in [docs/PROGRESS.md](docs/PROGRESS.md).
2. Run `git status --short` and inspect the diff before editing. The working tree may hold uncommitted work from another agent.
3. Read only the docs relevant to the task: [project context](docs/PROJECT_CONTEXT.md), [decisions](docs/DECISIONS.md), [design system](docs/DESIGN_SYSTEM.md), [security](docs/SECURITY.md), [known issues](docs/KNOWN_ISSUES.md), [roadmap](docs/ROADMAP.md), [skill routing](docs/SKILL_ROUTING.md).

## Commands

Use the pinned SDK: `.fvm/flutter_sdk/bin/flutter` and `.fvm/flutter_sdk/bin/dart`.

```sh
.fvm/flutter_sdk/bin/dart format --set-exit-if-changed lib test tool
.fvm/flutter_sdk/bin/flutter analyze --no-pub
.fvm/flutter_sdk/bin/flutter test --no-pub
.fvm/flutter_sdk/bin/flutter build apk --debug --no-pub
git diff --check
```

On-device suite (follow [device QA](docs/DEVICE_QA.md) first; **it can uninstall Lumora and erase all its projects on that device**): `.fvm/flutter_sdk/bin/flutter test integration_test/photo_studio_test.dart -d <serial>`. Build release artifacts without `--no-pub`, so the dev-only `integration_test` plugin is left out of the generated registrant.

Regenerate localizations with `.fvm/flutter_sdk/bin/flutter gen-l10n` after editing `lib/l10n/*.arb`. Never hand-edit `lib/l10n/generated`.

## Rules that are easy to miss

- Android device work follows [docs/DEVICE_QA.md](docs/DEVICE_QA.md) without exception. Prefer `integration_test` on the device over any `adb shell input`. Never type, tap, or swipe without revalidating the foreground package first.
- Report results as measured. Label host benchmarks as host numbers, and list unverified Android checks separately.
- Do not commit, push, or publish without explicit approval.
- Do not modify global Claude Code configuration.
- Widget tests that touch the processing isolate or real file IO need `tester.runAsync`. See `_settleEngine` in `test/workspace_flow_test.dart`.

Social engine timings: `.fvm/flutter_sdk/bin/flutter test tool/benchmark_design.dart` (host only). Campaign Studio generation, export, ZIP and memory: `.fvm/flutter_sdk/bin/flutter test tool/profile_campaign.dart` (host only; JPEG inputs need macOS `sips`). Library and editor memory (host only): `tool/profile_design_library.dart` with `--dart-define=SCENARIO=embedded|files --dart-define=COUNT=50`, one scenario per run, and `tool/profile_design_memory.dart`.

Phase 07Q handover: run the AOT product benchmark with `--cache` for worker timings. Recheck the [open device gate](docs/DEVICE_QA.md) before any runtime work.

**Device policy (permanent):** the owner does all Android QA by hand. Never connect to, install on, clear, or run `integration_test` against a personal phone, and never download emulators. `--no-uninstall` does not make project data safe.

Video Studio (Phase 10B): screenshots for visual QA with `flutter test tool/capture_video_screens.dart` (output in `build/manual-10b/visual`); check an exported MP4 with `dart run tool/check_video_export.dart <file>`. Fast Kotlin check: `./gradlew :app:compileDebugKotlin` in `android/`.
