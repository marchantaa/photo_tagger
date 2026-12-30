# Photo Tagger — Graphical Update Roadmap (Darkroom Atelier)

Status: **In Progress — Section 1 applied**  
Baseline commit: `df1ac8c` (`main`)  
Reference: `Photo_Tagger_Redesign_Spec.md` + `01-tag-dark.png` through `12-settings-light.png`

## Standing Safety & UX Guardrails
- Never write directly to Apple Photos SQLite; keep Intelligence strictly read-only and never auto-expand the keyword vocabulary.
- Keep the existing **`System / Light / Dark`** appearance selector in the toolbar (do not replace with a 2-state Light/Dark toggle).
- Do not duplicate already-built features (`⌘1–⌘6` workspace shortcuts, Review ready badge, Filters `Open in Tag Queue` + `Create Album in Photos…`).
- Every section must pass `PhotoTaggerTests`, build Release cleanly, and undergo a Dark + Light visual check before committing.

---

## Section 1 — Design Tokens, Button Roles & Quick Wins (Active)
**Goal:** Ship the core **Darkroom Atelier** palette (*Obsidian Darkroom* dark / *Gallery Proofing Table* light), explicit button roles, readable keyword tiles, balanced Dashboard actions, Settings Danger Zone, and calm empty-filter guidance with zero backend risk.

- [x] `FrameWorkDesignSystem.swift`: Update dark/light `FrameWorkPalette` hex tokens (`#13161B` / `#F1F4F8` window, `#191D24` / `#E8ECF3` toolbar, `#161A20` / `#E6EBF2` sidebar, `#1D2129` / `#FFFFFF` surface, `#242933` / `#F4F7FB` inset surface, `#4C8BFF` / `#2563EB` Cobalt accent, `#F0A83C` / `#C4760A` Amber, `#34C785` / `#127B4E` Emerald, `#F25C5C` / `#C92A2A` Crimson). Refine `FrameWorkButtonStyle` with crisp disabled/hover/pressed borders for Primary, Secondary, and Destructive roles.
- [x] `KeywordViews.swift`: Tactile Cobalt applied tiles, rounded tabular count pills, and 3-line wrapping on `M` tiles so long keywords (`Album Art (Music/Book/Movie/TV Show)`, `Sports - Basketball - Men's`) read cleanly without truncating.
- [x] `DashboardView.swift`: Side-by-side `Open Review` / `Open Intelligence` + isolated Crimson `Clear Batch` action bar, plus proportional horizontal bar charts for `Top library keywords` so counts align tightly near each bar instead of floating across wide screens.
- [x] `SettingsView.swift`: Crisp `FrameWorkCard` surfaces for Personalization, Aliases, Learned Signals, and the isolated Crimson `Danger Zone · Reset Learned Signals` card (`Reset All…` using `FrameWorkButtonStyle(role: .destructive)`).
- [x] `FiltersModeView.swift`: Calm neutral validation guidance when a condition row is waiting for a keyword choice.
- [x] Host verification: aligned `KeywordPresentationTests` with 3-line `M` tile targets; ready for Release build & install.

---

## Section 2 — Tag Workspace & Selection Loupe Polish (Active)
**Goal:** Bring the main tagging screen closer to `01-tag-dark.png` and `02-tag-light.png`.

- [x] Deepen the right-pane Selection Loupe canvas (`#0C0E12` in dark mode, `#191D24` darkroom proofing frame in light mode).
- [x] Add compact `Asset Details` key-value readout card below `On Selection`.
- [x] Add subtle category dot indicators and tabular count pills in the left Keyword Categories sidebar.
- [x] Tighten `Recent` section header and `Clear Recent` control alignment.

---

## Section 3 — Filters Workspace Spatial Polish (Active)
**Goal:** Eliminate the wide empty gap in the Filters builder and elevate match cards (`03-filters-dark.png` / `04-filters-light.png`).

- [x] Group the Condition Builder tip callout directly beneath the rule card and pin the `Live Filter Query` + `Run Preview` footer card cleanly to the bottom of the builder pane.
- [x] Add `Read-Only` status pill on Condition Builder header.
- [x] Upgrade sample match thumbnails with crisp `#N` corner index badge and bottom filename/tag metadata strip.

---

## Section 4 — Intelligence & Review Center Visual Hierarchy (Active)
**Goal:** Sharpen scanability and safety signifiers (`05-intelligence-*` through `08-review-*`).

- [x] Intelligence: styled `ProposalCard` with horizontal confidence meters, provenance captions, darkroom loupe frame, and cleaner `Not in your Photos keywords` rows.
- [x] Review Center: Emerald `Approved` state pills, confidence bars, outcome pills, darkroom loupe frame, and pinned **Explicit Review Safeguard** footer strip.

---

## Section 5 — Responsive, Accessibility & Docs Pass (Active)
**Goal:** Close remaining verification gaps and bring project docs current.

- [ ] Compact (`600 pt`) width sweep across all 6 workspaces.
- [ ] System accessibility toggle check (Increase Contrast, Reduce Motion, Dynamic Type).
- [x] Refresh `MD/CURRENT_STATUS.md` and `MD/GRAPHICAL_UPDATE_ROADMAP.md` from `e24838e` through `df1ac8c` + Darkroom Atelier pass.
- [x] Add outlined pill thumb `PreviewHeightSlider` in `TagWorkspaceView.swift` (Light Mode contrast fix).
