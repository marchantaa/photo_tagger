---
description: QA the AppleScript (osascript) tagging path by tagging the last two Photos items with a test keyword, then restoring them
allowed-tools: Read, Grep, Glob, Bash(osascript:*), Bash(scripts/check_test_keyword.sh:*), Bash(git status:*), Bash(git diff:*), mcp__xcode-tools__XcodeRead, mcp__xcode-tools__XcodeGrep
---

QA the osascript keyword read/write path against the real Photos library. Optional focus from the user: $ARGUMENTS

## Authorization and safety rules
- The user has authorized tagging ONLY the last two media items in the library (the two highest indexes of `media items`). Touch no other item.
- Use ONLY the test keyword `PhotoTaggerOSATest`. Never alter, remove, or reorder any other keyword.
- Before writing, record each item's id and exact original keywords. Cleanup must remove only the test keyword and leave each item's other keywords unchanged.
- Always run cleanup, even if a check fails. Never leave the test keyword on an item.
- Do NOT quit, launch, or close Photos or Photo Tagger, and do NOT touch albums, titles, captions, or favorites.
- Do NOT write to `Photos.sqlite` or any file inside the `.photoslibrary`.

## 1. Record the baseline (read-only)
Run via `osascript`: count `media items`, then for the last two (indexes n-1 and n) print index, `id`, date, and `keywords` (treat `missing value` as empty). Save the ids and original keywords for later steps.

## 2. Tag
For each of the two ids, set `keywords of media item id <id>` to the original keywords plus `PhotoTaggerOSATest`.

## 3. Verify the add
Read both items back by id. PASS only if each has its original keywords plus the test keyword.

## 4. Clean up
For each id, set keywords to the original list with only the test keyword filtered out. Read both back. PASS only if each exactly equals its recorded original keywords.

## 5. Check for a leftover library keyword
Photos keeps an unused keyword in its list after it is removed from photos. AppleScript cannot delete it.
- Run `scripts/check_test_keyword.sh`.
- Exit 0: PASS. Exit 1: FAIL, then tell the user to delete `PhotoTaggerOSATest` in Photos > Window > Keyword Manager (Option-Cmd-K), and re-run to confirm. Exit 2: NOT VERIFIED, report the exact reason (usually Full Disk Access).
- Do not try to bypass the permission block or edit the database.

## 6. Report
Give PASS/FAIL/NOT VERIFIED for steps 1 to 5, with the command output as evidence. Confirm the final state: both items back to their original keywords, no app quit or launched, and whether the leftover keyword is cleared or still needs manual removal.
