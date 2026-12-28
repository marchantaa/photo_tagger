# Photo Tagger — FrameWork Studio
## Consolidated design review • December 27, 2026

This is a visual direction for approval, not an implementation or a claim of live Photos integration. The companion HTML includes twelve screen concepts (six sections × two appearances) and an interactive Tag workspace. It combines Darkroom Atelier's top-level toolbar, contextual navigation, photographic panes, full-tile checkmark treatment and metrics dashboard with FrameWork's adaptive density, compact evidence organization and semantic states. The Photo Tagger name remains unchanged; “FrameWork Studio” is a working design label.

### Decisions to validate
- Entire keyword tile is the sole click target. The checkbox is an indicator, never a separate control. A click on the name, count, empty tile area or mark must invoke exactly the same operation once.
- Applied to all = blue fill plus check. Applied to some = tinted blue with dashed border and minus. None = neutral tile and empty square. Disabled = subdued with no action; no selection disables all tag operations. Hover and keyboard focus are independently visible.
- Proposed mixed behavior: add to missing photos first; once all selected photos have the keyword, another click removes from all. Validate against existing manual multi-select behavior and obtain approval if it changes semantics. A preview thumbnail changes only the displayed photo, not the selected batch.
- All instances refer to the canonical keyword ID; Recent and category copies must agree instantly. The demo uses a name mapping for a few captured display labels; production must use actual IDs, never infer identity from text.
- Undo targets the exact affected assets and prior values, not the next selection. Demo undo is an in-memory snapshot; preserve real application's undo contract and error handling.
- Long labels wrap, never silently truncate; category counts and library keyword counts remain distinct. Visual mock includes only representative audit keywords. Counts remain frozen in demo, not falsely updated as live counts.
- Density S/M/L, category search, collapsible categorization/inspector, adjustable photo preview and results thumbnail size. Persist those preferences only after explicitly approving native behavior. Native contextual split panes should be user-resizable (the HTML only demonstrates collapse and preview sizing).
- Keyboard activation and VoiceOver: one semantic toggle button per tile, mixed state announced separately, VoiceOver label contains full keyword and count. Prefer a native SwiftUI Button style and contentShape(Rectangle()) enclosing the entire row, not nested CheckBox or a separate gesture. Use an accessibility value such as “Applied to 2 of 3 selected photos.” Keep focus stable as counts and state change.
- Keep existing manual direct tagging separate from AI proposal review. No AI-driven writes without explicit review/apply. Do not change filter preview, saved filter, album creation, alias, personalization, or batch-reset semantics.
- Photos are actual thumbnail samples from supplied screenshots, enlarged for layout and therefore low resolution. Initial sample keyword states and three-photo set are illustrative. No Apple Photos connection, source modifications, or new app capability implied.

### Appearance control (approved placement)
- Always-visible application toolbar selector beside library totals: System / Light / Dark. System follows the Mac appearance without modifying system-wide settings.
- Switching appearance must preserve workspace, selected assets, keywords, filters, review decisions, search and density. Store the app preference (native implementation recommendation). The prototype remembers appearance locally when browser storage is available.
- Also expose the same preference in the native macOS View > Appearance menu (recommended), with exactly one active choice. Use a shared appearance preference, not separate toolbar/menu states.

### Screen direction
| Section | Consolidated decision |
| --- | --- |
| Tag | Navigation across top; category rail, flexible tile grid, resizable native selection inspector; current selection states and explicit scope. |
| Filters | Saved filters / conditions / large contact sheet; query summary and Run Preview grouped immediately beneath rules; adjustable result thumbnails; separate explicit album creation. |
| Intelligence | Large selected image plus compact evidence, results vs ready/analyzing, separately labeled matched example; distinguish detection confidence, learned adjustment and proposal score. No inference of correctness from OCR. |
| Review | Queue / photo / proposal actions; captured and hypothetical matched examples are separate screens, never associate proposal with wrong asset. Explicit safeguard footer. |
| Dashboard | Library context, audit photo strip, active review next action, six scope-specific metrics, observed top keyword counts; possible coverage metrics deferred until reliable data exists. |
| Settings | Contextual preference navigation, learned adjustment meters, aliases, reset separated as destructive; do not alter stored rules. |

### Shared tokens
| Role | Dark | Light |
| --- | --- | --- |
| Background | #141820 | #EDF0F5 |
| Sidebar/chrome | #1B202A | #E3E8F0 |
| Panel | #242A35 | #FFFFFF |
| Inset | #1C222C | #F2F5F9 |
| Control | #2C3442 | #EAF0F7 |
| Divider | #3C4655 | #C8D0DC |
| Main text | #F4F6FA | #182536 |
| Secondary text | #B4BDCD | #4C6077 |
| Accent text | #91B8FF | #2456AB |
| Primary fill | #3475E8 | #245DD8 |
| Selected tint | #263C61 | #DCE7FC |
| Pending | #F3C177 | #89510C |
| Pending background | #413324 | #FFF0DC |
| Positive | #7CDCB3 | #176848 |
| Positive background | #203C33 | #E1F2E8 |
| Destructive | #FF9F9F | #AA2636 |
| Brand only | #E6B777 | #8D5C24 |

Typography: system SF Pro, titles 26 pt semibold/bold, section headings 15 pt semibold, base 13 pt, tile 11/12/14 pt with density changes; tabular numbers, non-decorative SF Symbols. Spacing: 4, 8, 12, 16, 24 pt rhythm. Tile minimum targets 38/50/66 pt, width adaptive to content approximately 164/200/250 pt. Panel radii 9–11 pt, tile 7 pt. Native view must verify contrast, high-contrast Increase Contrast, Reduce Motion, keyboard focus, VoiceOver, large text and resize. Top tabs remain recognizable at narrower width, contextual rail/inspector collapsible, main area grows. Use native semantic materials/toolbar styles where appropriate. Avoid gradients and decorative badges.

### Implementation gate
Do not edit source until Andy approves the combined graphical direction and behavior. Then:
1. Read project instructions and inspect current tag, selection, undo, filtering, analysis and write workflows. Record baseline tests and backup; no production writes during design QA.
2. Implement semantic tokens, SF Symbols and shared top navigation. Keep all existing model/services and saved data.
3. Implement reusable keyword tile and native split layout behind a reversible change. Test S/M/L, all/some/none, no selection disabled, every part of tile activation, duplicates synchronized, selection changes, rapid clicks/undo/error handling and keyboard behavior. Verify on test fixtures, not primary library.
4. Filters and Intelligence: preserve existing query operators and preview-only semantics; don't invent confidence data; retain actual recognition provenance.
5. Review: exactly scoped proposals, approval independent of Apply; explicit confirmation and result handling. Test zero proposals and failures without writing user data.
6. Dashboard and Settings: use verified counts and persisted configurations; validate reset scope. Separate proposed new metrics and UI options.
7. Visual QA across both appearances and desktop/small windows, accessibility, regressions and user's acceptance before release.

### Prototype walkthrough
Open Safari, Explore → Tag. Click the far-right count of Sports - Football: the Recent and Sports copies change together. Switch to 3 photos: mixed states become visible; click a mixed tile to apply to all sample assets. Try Undo, None, S/M/L, search, category, preview filmstrip, preview size, Categories/Inspector controls. Switch Light using the appearance selector in the upper-right application toolbar; state should persist. Other views are visual layouts with state selectors, adjustable result thumbnails and navigation; app-mutating actions disabled. 12 concepts shows paired screen mockups. The demo's Refresh resets the sample state, not an actual library refresh.
