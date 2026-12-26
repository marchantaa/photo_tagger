---
description: Review and safely QA Photo Tagger's Keep on top floating-panel toggle
allowed-tools: Read, Grep, Glob, Bash(git diff:*), Bash(git status:*), Bash(git log:*), Bash(defaults read:*), Bash(defaults delete:*), Bash(open:*), Bash(osascript:*), Bash(screencapture:*), mcp__xcode-tools__BuildProject, mcp__xcode-tools__XcodeRefreshCodeIssuesInFile, mcp__xcode-tools__XcodeRead, mcp__xcode-tools__XcodeGrep
---

Review and QA the Photo Tagger `Keep on top` toggle. Optional focus from the user: $ARGUMENTS

## Safety rules
- Do NOT tag, untag, edit, or otherwise modify photos, keywords, or albums.
- Do NOT click keyword tiles, Add, Clear, chip remove buttons, Work queue items, or Undo.
- Interact only with the gear menu, section tabs, and window focus.
- Record the original `keepOnTop` preference exactly (including whether it is unset). If changed, restore the original preference before finishing. Leave the app running/closed as found.
- Do not open Choose Library during the focus test; use source review to assess whether it would be affected.

## 1. Review source
Read `PhotoTaggerApp/PhotoTaggerApp.swift` and `PhotoTaggerApp/KeywordPanelView.swift`.
1. Confirm applying the setting updates both `NSWindow.level` (`.floating` / `.normal`) and `NSPanel.isFloatingPanel`.
2. Confirm the operation targets only Photo Tagger's own main panel. Flag iteration over all `NSApp.windows` panels because it can include an open file chooser (`NSOpenPanel`).
3. Confirm launch uses `UserDefaults.standard.object(forKey:) as? Bool ?? true` and matches `@AppStorage(...)=true`.
4. Review actor isolation: `applyKeepOnTop` is main-actor isolated; a key used by `@AppStorage` can be `nonisolated`.
5. Review the bound `Toggle` in the gear `Menu`, its `.onChange`, and whether the menu should show the stored checkmark.

## 2. Build and diagnostics
- Run `BuildProject`.
- Run `XcodeRefreshCodeIssuesInFile` for the two files above.
- Report compiler errors/warnings and any concurrency diagnostics.

## 3. Runtime checks
Use the already-running app if possible. The app may be on a secondary display: get its window ID with `CGWindowListCopyWindowInfo` and capture it with `screencapture -x -l <id> <path>`. Use `osascript` and System Events only for the permitted controls.
1. Verify gear menu shows Keep on top checked by default when the preference key is unset.
2. With it on, focus Finder and confirm the panel stays above Finder.
3. Toggle off, focus Finder, confirm Finder comes in front.
4. Toggle on and confirm the panel floats again immediately without relaunch.
5. Relaunch with it off and verify it stays off and unchecked.
6. Restore the exact original preference state (delete the key if originally unset); fresh-launch default should be on.
7. Verify other tabs still work, and the toggle leaves panel size and position unchanged.

Never claim a runtime check passed without observable evidence. If Accessibility or screenshot limitations prevent a check, mark it not verified and report the exact limitation. Do not attempt to work around permissions by interacting with unapproved controls.

## 4. Report
Give PASS/FAIL/NOT VERIFIED for every source and runtime check. Include command output or screenshot evidence where available, list bugs ordered by severity with `file:line`, state whether the change is ready to keep, and end by confirming the original preference/app-running state is restored and no photos were modified.
