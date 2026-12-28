# Phase 01 Final Visual Evidence Collection Report

- Date: 2026-12-28 (second run; supersedes the earlier BLOCKED report, which was due to the app not running)
- Result: **COMPLETE — 30 current-build screenshots captured; ready for Grok.**
- Manifest: [`SCREENSHOT_MANIFEST.md`](SCREENSHOT_MANIFEST.md). Screenshots: `Screenshots/`.

## Method

Already-running Xcode-hosted Debug app (no launch, no tests, no source edits). Window geometry/size via System Events accessibility; navigation and menu-opening via pointer clicks / accessibility menu actions; capture via `screencapture`. Cursor position was restored after each synthetic click.

## Coverage

- All handoff items captured: six workspaces x Light/Dark at normal size; toolbar Appearance menu; native View > Appearance menu; status tooltip; compact navigation, Intelligence and Dashboard at minimum width (600); large window (1920x1050); Tag and Filters at compact width; Filters at normal width.
- Historical comparison: historical Filters evidence exists at 1143x874 (Light and Dark) and 600x700 (Dark). Current captures match each size. Same-state comparison is Grok's job; I did not diff them.

## Observations for Grok (not conclusions)

1. **Native menu checkmark not visible.** In both native View > Appearance captures (Light selected via toolbar; Dark selected via the menu itself) no checkmark appears beside the active item, and the accessibility mark attribute was empty. This conflicts with the accepted D4 "checkmarks: PASS" and needs human eyes (the menu may render the mark differently than the AX query reports).
2. **Filters clipping at 600 wide** is visible in `current_*_min600_filters_*` and `current_dark_filters_600x700.png` (Saved pane and Preview pane clipped; keyword picker truncated to "Ch…"). Consistent with known D7.
3. At 600 wide the status pill wraps to two lines ("139 / keywords") — see compact Dashboard/Tag captures.

## Restoration

Original state recorded before changes: Tag workspace, Dark, 809x1050 at (1920,30), Keep on Top off. Restored and verified: Tag, Dark (`appearancePreference = dark`), 809x1050 at (1920,30). Keep on Top was never touched. Transient change: the Filters-field focus ring from my first activation click; no text was typed.

## Not done / safety

No Photos metadata, saved filter, alias, or personalization modification. No source edits, direct launches, automated UI tests, commit, push, or install. Historical 55 screenshots untouched (55 files remain). Temporary helper scripts and a scratch capture live in `/tmp`, outside the repo.
