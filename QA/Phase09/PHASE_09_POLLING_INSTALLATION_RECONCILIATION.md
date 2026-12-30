# Phase 09 polling update and installation reconciliation

**Disposition:** Installed executable provenance is resolved. Personal-use Phase 09 acceptance remains in force with documented deferrals. Post-correction live selection latency is not measured.

## Artifact identity

- Installed app: /Applications/Photo TaggerV4/Photo Tagger.app
- Version/build: 4 / 1
- Bundle identifier: devplaceholder.HTFF6JVN.Photo-Tagger
- Installed executable SHA-256: 2ad09f4f2bf421a6a7e237119556463d5e190cb406317fdd19cdce555cdac105
- Retained signed Release candidate executable SHA-256: the same 2ad09f4f2bf421a6a7e237119556463d5e190cb406317fdd19cdce555cdac105
- Retained candidate path: /Users/andymarchant/Documents/Codex/2026-12-29/ai-handoff-implementation-prompt-photo-tagger/work/signed-candidate-derived/Build/Products/Release/Photo Tagger.app
- Prior Phase 09 executable SHA-256: 265fc8ccf97302343273cd19efce9bba8c81e633749b7793f991ba5ed5d51de9
- Prior executable backup: /Applications/Photo TaggerV4/.PhotoTagger-pre-polling-20261229-212409-183d1a33.app

This reconciliation independently confirmed the installed and retained candidate executable hashes match. The installation report records strict signature verification and a successful Photos connection with 139 keywords. A read-only signature verification in this reconciliation returned CSSMERR_TP_NOT_TRUSTED; the installed artifact is Apple Development signed and Gatekeeper/public distribution acceptance is not established.

## Polling correction and verification

PhotoTaggerApp/TaggerModel.swift now backs unchanged selection probes off from 50 ms through 150 ms and 400 ms to a maximum of one second. Input events, changed selection IDs and pending previews restore the faster cadence. Unstable selections retain a 150 ms retry. PhotoTaggerTests/SelectionPollCadenceTests.swift covers progression, cap, activity reset and retries.

The isolated host regression passed 223 tests across 26 suites with zero failures or skips. The clean Release build passed. The verification copy's edited source and test files matched the repository files. No live Photos metadata writes were performed.

## Previously completed latency checks

Codex performed several separate checks before this reconciliation. They measured live selection-ID detection and preview updates, with command, UI automation, accessibility observation, capture delivery and clock uncertainty. They are useful approximate timings, not physical input-to-display measurements.

- Corrected live selection-ID diagnostic: four changes were detected 1,402 ms, 589 ms, 639 ms and 949 ms from click-command start. The 41.1-second sample had 62 reads, median read time 178.2 ms, no failures, and restored the original selection. Command-start values are upper bounds because command start precedes the actual click. They do not measure preview rendering.
- Corrected preview validation: four video changes reached updated accessibility previews in 1,291 ms, 424 ms, 1,088 ms and 852 ms from click-command start. The session recorded 47 identity reads with 165.7 ms median, 187 full-selection reads with 181.5 ms median, and four thumbnail preparations with 7.3 ms median. No input-to-submission markers were available.
- Timed preview capture: four command-start-to-detected-change intervals were 1,459 ms, 311 ms, 945 ms and 989 ms. ScreenCaptureKit delivered 2,443 frames over 45.013 seconds. No blank preview appeared in the reviewed detected-change crops. These checks do not exclude flicker between delivered frames.
- Extended navigation: 21 positions forward and backward were observed, with return to the original selection. A 2,514-frame capture over 45.383 seconds had 11 detected preview changes. No blank thumbnail was observed in the reviewed changes. The capture did not establish that every intermediate selection rendered.
- Submission/capture correlation: 11 detected changes had nearest SwiftUI submission markers 6–18 ms before capture callback delivery, median 13 ms. This is not compositor presentation time and does not establish physical input-to-display latency.
- Poll cadence simulation: reads fell from 73 to 37 over 13 seconds, about 49%. Simulated detection delays were 389 ms and 39 ms with the correction, compared with 35 ms and 152 ms before it. This is a simulation, not a live before/after read comparison.

The prior Codex latency checks are complete and should not be repeated as if they had not been done. Remaining limits are exact physical input-to-display latency, flicker between sampled frames, and proving every intermediate frame or selection during sustained rapid navigation. The one-second polling fallback may delay detection when input events are missed.



## User-reported live run

After the compile-only build, the user reported that the app was currently running smoothly. This is a qualitative observation. The specific photo/video transitions, empty-selection checks, observation duration, and measured update times were not provided. No numeric latency or full polling acceptance is claimed from this report.

## Current project state and limits

- The personal-use release decision is recorded in QA/Phase09/PHASE_09_RELEASE_READINESS.md. Detailed acceptance evidence is retained in the Codex work folder listed below.
- The user reports the app is currently running smoothly after a manual run. The specific scenarios in this current run were not reported. Earlier Codex latency checks are summarized above.
- Branch main and origin/main are at e24838e. Later Phase 04–09 and polling changes remain in the dirty worktree. Existing staged entries and all other work were preserved. No commit or push was made.
- VoiceOver, automated UI tests, representative multi-asset analysis accuracy, live metadata write/Undo acceptance, notarization and public distribution remain deferred or unverified.
- The installation report noted a missing cached thumbnail derivative that subsequently fell back, and AppKit geometry warnings. The standalone geometry probe reproduced the warning; no app-specific fix was established.

Detailed source-session evidence is retained under /Users/andymarchant/Documents/Codex/2026-12-29/ai-handoff-implementation-prompt-photo-tagger/outputs/, including PHASE_09_POLLING_CORRECTION.md, PHASE_09_POLLING_BENCHMARK.md, PHASE_09_SIGNED_INSTALLATION_REPORT.md, and PHASE_09_RELEASE_ACCEPTANCE.md.
