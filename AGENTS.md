# Lumora Studio

Start with [project context](docs/PROJECT_CONTEXT.md), [progress](docs/PROGRESS.md), and `git status --short`. Check the [roadmap](docs/ROADMAP.md) before expanding a phase and consult [skill routing](docs/SKILL_ROUTING.md) for applicable workflows.

- Preserve the exact Glacier Blue palette. Read the [design system](docs/DESIGN_SYSTEM.md) for accessible foregrounds and layout rules.
- Use the pinned Flutter SDK and existing Material package. Centralize design roles in `lib/design_system`.
- Keep processing local, non-destructive, and independent from widgets. Keep guest access free of account, backend, and network requirements.
- Store Social layer images as project-owned files referenced by validated names, never as bytes in project manifests or preferences. Brand Kit logos remain small embedded snapshots.
- Campaign Studio generates ordinary Social projects that own copies of their images. Never make a project depend on a campaign, never describe layout filling as AI, and treat CSV cells as text.
- Video Studio never copies compressed samples on export and refuses a file that hides footage. Keep both protections, keep codec fallbacks off, and never call a fake-platform test proof that a codec works.
- Enable studios when their real workflows can be reached and verified. Protect source media and report actual native outcomes.
- Use English for code and technical docs and Indonesian for developer-facing communication by default.
- Run formatting, analysis, and relevant tests. Record actual build and rendered-screen verification in progress.

## Android device automation safety

A Phase 04 ADB sequence sent test text into a messaging app. Follow [device QA](docs/DEVICE_QA.md) for every device interaction:

- Before any interaction, identify the device serial, verify the `com.example.lumora` package, the foreground activity, and the UI state, and confirm the target is a permitted test surface.
- Before every text entry, key event, tap, swipe, or gesture, revalidate the foreground app, the screen, and the target. Never send blind input.
- Allow only the identified system picker activities, verify their hierarchy each time, and never screenshot picker grids that show personal photos.
- If the foreground state is unexpected, stop immediately: no typing, tapping, or Enter. Report the state.
- Never interact with messaging, email, social, or banking apps, personal photos or documents, notifications, or contacts. Never change system settings, including navigation mode, without approval.
- Prefer widget and Flutter integration tests over global ADB input. If safety cannot be guaranteed, run those tests only and request manual runtime verification.
- Do not start device runs while a personal phone is in use (another app in the foreground). Never automate Save to gallery or the share sheet on a personal device; request manual verification.

For Product Studio changes, preserve pixel parity between cached previews and full mask replay. See [Phase 07Q](docs/PROGRESS.md#phase-07q).
