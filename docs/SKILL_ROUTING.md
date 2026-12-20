# Skill routing

Select one primary workflow. Use supporting skills for distinct concerns.

| Task | Installed identifier | Invocation |
| --- | --- | --- |
| UI design | `ui-ux-pro-max` | Establish hierarchy and responsive design. The project specifies brand colors and typography. |
| Visual review | `impeccable` | Inspect rendered layout and interaction using native/mobile criteria. Read the product brief as design authority. |
| Editorial composition | `design-taste-frontend` | Apply photo-led layout guidance when relevant. The installed skill's web automation and Claude hooks do not apply to Flutter. |
| Regression-sensitive implementation | `mattpocock-skills:tdd` | Test observable behavior at app and widget boundaries. |
| Major product decisions | `bmad-method:bmad-agent-pm` | Refine an unclear product requirement. |
| Milestone delivery | `gsd-execute-phase` | Execute the current phase when a GSD plan exists. |
| Debugging | `mattpocock-skills:diagnosing-bugs` | Investigate a reproducible failure. |
| Architecture | `graphify`, `archify` | Investigate nontrivial dependencies or document an implemented boundary. |
| Research | `mattpocock-skills:research`, `agent-reach` | Research an unfamiliar integration using official sources first. |
| Simplification | `ponytail:ponytail`, `karpathy-guidelines` | Reduce duplication or speculative implementation. |
| Context management | `mcp__headroom__headroom_compress`, `caveman` | Compress long tool output or concise, non-critical communication. Headroom is exposed as a tool. |

Superpowers and REA were absent from the available catalog and local skill roots consulted in Phase 01. Use the local TDD and official-source research workflows. `ecc:taste` is a music-video skill. The relevant photo-led design guidance is in `design-taste-frontend`. Repo docs carry persistent context.

Phase 04 session (2026-12-15): `ui-ux-pro-max`, `impeccable`, `design-taste-frontend`, `mattpocock-skills:*`, Ponytail, Karpathy, GSD, Headroom, and REA were not in the available catalog. `superpowers:test-driven-development` and `frontend-design:frontend-design` were used. Visual critique was done manually against rendered captures and device screenshots. Graphify required authorization and was not used.

Phase 05 session (2026-12-15): `superpowers:test-driven-development` and `frontend-design:frontend-design` were invoked. The engine, custom presets, and later fixes were written test first; the unreadable-storage fix was watched failing before implementation. The other skills listed above were not in the available catalog and were not reinstalled. Graphify still required authorization and was not used. Visual critique was done manually against Flutter renders. No device skill or automation ran because no device was attached. Device work must follow [device QA](DEVICE_QA.md).

Phase 06 session (2026-12-15, Claude Code handover): `superpowers:test-driven-development` and `frontend-design:frontend-design` were used. Persistence, autosave, and the export pipeline and job were written test first; later fixes (a rename overwritten by autosave, an export failing when the resources query fails) were watched failing before the fix. The other skills listed above were not in the available catalog and were not installed. Visual critique was done manually against Flutter renders. Official Android documentation on MediaStore, FileProvider, and sharing was read through a web-fetch agent. Device automation stopped at the read-only preflight because the phone was in use.

Phase 07 session (2026-12-15, Codex handover): `mattpocock-skills:research` guided primary-source model and runtime investigation; `mattpocock-skills:tdd` guided red/green tests for the mask, composition, templates, and mask files. Current PyTorch, ONNX Runtime, and Pillow APIs were checked through Context7 before writing the host PoC. No UI design skill has been applied yet because no Product Studio screen is implemented. No device skill or automation has run.

Phase 07 continuation (2026-12-16, Claude Code): `superpowers:test-driven-development` guided red/green tests for every new domain behavior and each defect found in review (stale thumbnails, the export preview, the library studio label). `frontend-design:frontend-design` guided the workspace, panels, and export layouts within the Glacier Blue system. The final gate (format, analyze, tests, builds, APK inspection) was run directly; no separate verification skill was invoked. No device skill or automation ran.

Phase 07Q used `ecc:flutter-dart-code-review` and `ecc:accessibility` for targeted review, with project-specific pixel and layout tests.

Phase 07Q-H and 08 used Flutter integration-test guidance, Matt Pocock TDD, ECC design direction, coding standards and Flutter review, and Flutter architecture guidance. Public UX references were checked with web search after reviewing the ECC research workflow. Archify was inspected only. No architecture diagram was needed.

Phase 08 advanced (2026-12-19, Claude Code): `superpowers:writing-plans` was consulted; the owner asked for autonomous execution, so the plan was not held for review. Domain tests were written before implementation but were not all watched failing; the autosave race was proven by restoring the old loop. No subagents, device skills or web research; editor patterns already recorded in Phase 08 were reused.

Phase 08 final gate used `superpowers:test-driven-development` (each review fix watched failing first), the `code-review` skill (medium), and `superpowers:verification-before-completion`.

Phase 08C (2026-12-19, Claude Code): `superpowers:test-driven-development` for the review fixes and the missing-image state (each watched failing first). The storage architecture itself was implemented before its tests; key guards were then removed one at a time to confirm the tests catch them. Also `code-review` (medium; four findings, all fixed) and `superpowers:verification-before-completion`. `superpowers:writing-plans` was available but not used; the plan stayed in the session. Matt Pocock skills, Karpathy guidelines and Ponytail are not installed in this session. Graphify is a connector that needs authorization and was not used. No subagents beyond the forked review.

Phase 09 (2026-12-19, Claude Code): `superpowers:writing-plans` was consulted and the plan recorded in progress; the owner asked for autonomous execution. `superpowers:test-driven-development` guided the domain and the UI tests: model, binding, CSV, generation, export and ZIP tests were watched failing first; store tests were written alongside and checked by removing guards; UI and overhead tests found six defects, each watched failing before the fix. `frontend-design:frontend-design` guided the campaign screens within Glacier Blue. `superpowers:verification-before-completion` governed the final gate. BMAD, GSD, Matt Pocock, Karpathy, Ponytail, UI UX Pro Max, Design Taste, Impeccable, REA, Archify, diagram design, GStack and Headroom are not installed in this session. Graphify needs authorization and was not used. claude-mem was unavailable (its observer was failing) and was not relied on. No subagents, device skills or automation.

Phase 10A (2026-12-20, Claude Code): `superpowers:test-driven-development` (domain and channel tests written and run before the modules existed). Research used web search and direct reads of official pages, Maven metadata, the pub.dev API and the published Media3 classes. Media3's library files were inspected outside the repository and not added. Agent Reach is installed but was not needed. BMAD, GSD, Matt Pocock, Karpathy, Ponytail, UI UX Pro Max, Design Taste, Impeccable, REA, Archify, diagram design, GStack and Headroom are not installed in this session; Graphify needs authorization. No subagents or device automation.

Phase 10B (2026-12-20, Claude Code): `superpowers:test-driven-development` (domain, storage, player, export job written against failing tests; the screens were written first and tested after), `superpowers:systematic-debugging`, `superpowers:verification-before-completion`. Media3 behavior was checked in its published classes. No subagents, device or emulator.
