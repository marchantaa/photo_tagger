# Phase 01 Startup Crash Investigation

Date: 2026-12-27

## Finding

**Disposition: closed as a direct-launch environment limitation.** Andy completed five independent cold launches from Xcode using Command-R: 5 passed, 0 failed, 0 crashes. The two Codex direct-executable aborts occurred during AppKit/LaunchServices registration before `PhotoTaggerApp` or SwiftUI scene initialization, and the same failure was reproduced with an isolated Phase 00 build. Evidence supports the direct-launch path as the limitation; the exact underlying system failure mechanism remains unconfirmed. No source change is indicated.

## Confirmed evidence

- Original report: `QA/Phase01/Incidents/Photo-Tagger-9120BBDC-4DA0-4397-9596-854B5E19959E.ips`. SHA-256 matches the original at `/Users/andymarchant/Library/Logs/DiagnosticReports/Photo Tagger-2026-12-27-232249.ips` (`1cf635561587132484b6587591393dafe18e5e320b541c05d8ef1efa6b9503c6`). The original remains in place.
- Incident `9120BBDC-4DA0-4397-9596-854B5E19959E`: Photo Tagger 4 (1), macOS 27.4 (26D5036l), 2026-12-27 23:22:47, `EXC_CRASH (SIGABRT)`, main thread, approximately 143 ms after launch. Parent and responsible process are `codex`.
- The first process path is the Xcode Debug app executable under `.../DerivedData/Phototagger-.../Build/Products/Debug/Photo Tagger.app/Contents/MacOS/Photo Tagger`.
- Unified log evidence is preserved in `QA/Phase01/Incidents/unified-log-2026-12-27-232230-to-232310.txt`. At 23:22:47.874 it states: `_RegisterApplication(), unable to get application ASN from launchservicesd, and this application requires an ASN, so aborting.`
- Phase 00 source and tests were exported from `HEAD` into `/private/tmp/PhotoTagger-Phase00-GitArchive`, outside the working tree. Its isolated Debug build passed. Directly executing that baseline app with the same arguments exited 134 and produced preserved report `QA/Phase01/Incidents/Photo-Tagger-Phase00-baseline-direct-launch-2026-12-27.ips` (incident `36DF2381-BB67-4167-83AE-A0DCA47C57CE`).
- `open -na` against both built app bundles returned `kLSNoExecutableErr` before an app launch. This is evidence that LaunchServices launching was unavailable/unsuccessful in this environment, not a successful comparison launch.
- Andy's independent human verification: five cold launches using Xcode Command-R, **5 passed, 0 failed, 0 crashes**. Normal Xcode startup is verified as passing.
- Xcode Device Interaction did not offer My Mac, and `screencapture -x` could not create an image from the display. The environment therefore has no usable graphical capture session. The unified log directly confirms failed LaunchServices ASN acquisition for the crashed process. Whether the underlying cause is sandbox policy, absence of a graphical login session, or both is not established.

## Exact automated launch commands

First crash, issued by Codex through `exec_command` against the current Xcode Debug product:

```sh
"/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app/Contents/MacOS/Photo Tagger" -uiTesting YES -uiAppearance light
```

Second crash, issued by Codex against the isolated Phase 00 Debug product from the Git archive:

```sh
"/private/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-Phase00-GitArchive-DerivedData/Build/Products/Debug/Photo Tagger.app/Contents/MacOS/Photo Tagger" -uiTesting YES -uiAppearance light
```

Both were direct executable invocations, not manual launches by Andy and not LaunchServices launches. Both used the UI-test fake-data arguments, so no production Photos writes were intended. Do not repeat either command.

## Comparison and impact

| Launch path | Result | Interpretation |
| --- | --- | --- |
| Codex direct executable, Phase 01 | Reproduced; abort 134 in AppKit registration | Fails before app-specific SwiftUI initialization |
| Codex direct executable, Phase 00 isolated build | Reproduced; abort 134 in AppKit registration | Phase 01 is not required to trigger the failure |
| LaunchServices `open -na`, both builds | `kLSNoExecutableErr` | No successful LaunchServices launch to compare |
| Normal Xcode Run / Command-R | Andy performed five independent cold launches; 5 passed, 0 failed, 0 crashes | Normal Xcode startup passes; direct-launch limitation is closed |
| Automated full test suite | Previously passed 196/196 before this incident restriction; includes UI tests | Automated functional result only, not human launch or visual acceptance |

Phase 00 is affected by the same direct-launch environment failure. Phase 01 source is not implicated by the comparison. Andy's five successful normal Xcode launches close the startup incident. The exact system-level cause of the failed ASN acquisition remains unknown. No speculative source, signing, identifier, deployment target, permission, preference, Photos, or saved-data changes were made.

## Verification state and next action

Automated GUI launches and UI tests are suspended. A compile-only Xcode build can still verify source compilation. Do not invoke the executable or open a temporary app copy.

For manual verification, Andy should:

1. **Completed:** opened `/Users/andymarchant/Documents/Phototagger/Phototagger.xcodeproj`, selected `Photo Tagger` / `My Mac`, and used Command-R for five independent cold launches without UI-test arguments. Result: 5 passed, 0 failed, 0 crashes.
2. Continue with the Phase 01 visual acceptance and requested screenshots from Xcode's GUI session. Record that separately from automated test results.

Recommended prevention: automated agents must not directly execute this app binary or launch temporary copies. Use compile-only build verification and isolated non-GUI unit checks where the test host does not require launching Photo Tagger. Resume automated UI tests only after Andy confirms normal Xcode Run works and the UI-test launch path is explicitly judged safe.

## Recommendation

**Startup incident closed.** The crash evidence supports a direct-launch environment limitation and does not warrant a Phase 01 source repair. The five successful human Xcode launches verify normal startup. Keep automated UI tests suspended until a supported UI-test launch path is verified. Phase 01 remains open for independent visual/manual acceptance; do not begin Phase 02.
