---
description: QA the Smart Filter core (FilterExpression + previewFilter) and decide if it is ready for UI work
allowed-tools: Read, Grep, Glob, Bash(git diff:*), Bash(git status:*), Bash(git log:*), mcp__xcode-tools__BuildProject, mcp__xcode-tools__RunCodeSnippet, mcp__xcode-tools__XcodeRefreshCodeIssuesInFile, mcp__xcode-tools__XcodeRead, mcp__xcode-tools__XcodeGrep
---

You are QA for the PhotoTagger Smart Filter core (Phase 3 in `MD/DEVELOPMENT_ROADMAP.md`).
Decide whether it is ready for a filter builder UI. Do NOT modify source files and do NOT
write to Photos. Report findings only.

Scope: `PhotoTaggerApp/SmartFilter.swift` and `PhotosLibraryReader.previewFilter`
in `PhotoTaggerApp/PhotosLibraryReader.swift`. Optional focus from the user: $ARGUMENTS

## 1. Build and diagnostics
- Run `BuildProject`. Any error or new warning is a blocker.
- Run `XcodeRefreshCodeIssuesInFile` on both files above.

## 2. Semantics (use `RunCodeSnippet` with `SmartFilter.swift` as the context file; print results)
Check each case against the contract in the header comment of `SmartFilter.swift`:
- `has`: match, no match, photo with no keywords, case-sensitivity (`"Dog"` vs `"dog"`), keywords with spaces/unicode/" - " group separators.
- `missing`: true for photos lacking the keyword, including untagged photos.
- `and` / `or`: all-true, all-false, mixed, single child equals the child.
- `not`: double negation, `not(and)`, `not(or)` (check De Morgan equivalence on several keyword sets).
- Nesting: at least 3 levels deep; depth exactly `maxDepth` is valid, `maxDepth + 1` yields `.tooDeep`.
- Validation: empty `and`/`or`, nested empty group, blank and whitespace-only keyword, multiple issues reported once each in first-seen order, valid filters return `[]`.
- Gaps: a keyword that is only a tab/newline, very large filters (1,000+ children) for speed, `Codable` round-trip (encode then decode equals the original, for every case).
- `summary`: readable, parentheses correct for nested groups, no ambiguity between `A AND (B OR C)` and `(A AND B) OR C`.

## 3. Library query review (read the code; do not run against the user's library unless they ask)
- Read-only: confirm only SELECT/PRAGMA and `SQLITE_OPEN_READONLY`; the DB handle is always closed.
- Invalid filters return `nil` and never touch the database.
- Universe is non-trashed assets including untagged photos; keywords are not duplicated per asset; matches are consistent with `readLibrary` counts (a `.has(k)` preview should equal `counts[k]`).
- Failure paths (missing DB, unrecognized layout) return `nil`, distinguishable from a zero-match result. Flag if the UI cannot tell them apart.
- `sampleIDs` ordering and cap are as documented; empty-UUID rows are skipped.
- Performance: note memory and time for a large library (100k+ assets) and whether it must run off the main thread (`nonisolated`, detached task).

## 4. UI readiness checklist
Answer yes/no with one line of evidence each:
1. Filter type is `Equatable`, `Codable`, `Sendable`, so it can be edited, saved, and passed to background tasks.
2. Invalid states are all reportable with user-facing messages.
3. The UI can build a filter incrementally (can an in-progress, invalid filter be represented and shown?).
4. Preview errors are distinguishable from "0 matches".
5. No code path in this feature can modify Photos metadata or albums.
6. Documented behavior matches actual behavior; `MD/` docs are accurate.

## 5. Report
Output exactly:
- **Verdict:** READY / READY WITH CONDITIONS / NOT READY
- **Blockers** (must fix before UI), **Should fix**, **Nice to have**: each with `file:line`, what is wrong, and a concrete failing input where possible.
- **Tests run:** list of cases executed and pass/fail counts.
- **Not verified:** anything you could not check (e.g. real-library results).
