# Implementation Plan: Group 1 — Extract Heavy Procedural UI Scripts into `.tscn`

**Date:** 2026-12-02  
**Scope:** Refactor the 3 largest procedural UI systems in `game_client/` into editor-editable `.tscn` scenes (ordered from lowest risk to highest risk) while obeying all guardrails in `AGENTS.md`.

---

## Strict Guardrails
- **NEVER modify** `game_client/ui/os_simulation/notebook_screen.tscn`.
- **DO NOT** rewrite or break existing node hierarchies/overrides in `Scene_01_Intro.tscn`, `Scene_03_Incident.tscn`, `ms_word.tscn`, or `Puzzle_Typing_Game.tscn`'s existing `PassageLabel`/`TextEdit` nodes.
- **Keep exact file names & root node names** checked by tests/scripts:
  - `game_client/ui/puzzles/Puzzle_Typing_Game.tscn` (`tests/test_analytics_contract.py:64`, `ms_word.tscn:9`)
  - `game_client/ui/puzzles/Puzzle_Last_Boss_Summary.tscn` (`tests/test_analytics_contract.py:196`, `inventory_bar.gd:34`)
- **Preserve Telemetry Contracts** (`T04` / `P00` and `T14` / `P09`) — keep scoring and `TelemetryManager` payload building untouched.
- **Viewport target:** All layouts must fit cleanly inside `480×270` (`stretch/mode="canvas_items"`, `scale_mode="integer"`).

---

## Pre-requisite (Step 0): Fix Pre-existing Parse Error
- [ ] **Fix `game_client/ui/puzzles/incident_report_puzzle.gd:405-416`**
  - Remove the leftover duplicate lines referencing undeclared `page_margin.add_child(paper_panel)` (already added to `desk_panel` at L404).
  - **Test Gate:** `godot --headless --path game_client --script <verify>` compiles both `incident_report_puzzle.gd` and `Scene_07_Recovery.gd` with 0 parse/compile errors.

---

## Phase 1 (Lowest Risk): `cutscene_01_intro.gd` → Dialogue & Incoming Call `.tscn`
**Current state:** `cutscene_01_intro.gd` (741 lines) builds 22 UI nodes inside `_setup_ui()` on top of empty shell `PanelContainer`s (`Incoming_Call_UI`, `Dialogue_Box`) in `Scene_01_Intro.tscn`.

- [ ] Create reusable `game_client/ui/overlays/incoming_call_modal.tscn` + `.gd`
  - Preserve `190×50` size at `(145, 36)`, green border style, 3 labels, `mouse_filter = STOP`, pointing-hand cursor, and `signal answered`.
- [ ] Create reusable `game_client/ui/overlays/cutscene_dialogue_box.tscn` + `.gd`
  - Preserve `452×72` size at `(14, 190)`, navy/beige style, left `ProfileSection` (`AvatarPanel` `48×48`, `AvatarRect` `44×44`, speaker name), right dialogue text & continue prompt, and `signal advance_requested`.
- [ ] Update `cutscene_01_intro.gd` `_setup_ui()` to instantiate/bind those scenes instead of constructing child nodes manually (replacing/removing empty shell children safely to avoid duplicates).
- [ ] **Test Gate:**
  - Headless instantiate `Scene_01_Intro.tscn` → verify `Incoming_Call_UI` and `Dialogue_Box` rects stay inside `480×270`, zero duplicate children, click/signal flow works.
  - `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` passes.

---

## Phase 2 (Medium Risk): `Scene_03_Incident.gd` → Live Cutscene & Card Templates `.tscn`
**Current state:** `Scene_03_Incident.gd` (1,271 lines) builds 51 UI nodes + 11 `StyleBoxFlat`s in `_build_live_cutscene_ui()`, `_create_pastel_card()`, `_create_figure_frame()`, `_create_flow_arrow()`, `_create_figure_for_section()`.

- [ ] Do **NOT** restructure `Scene_03_Incident.tscn` (inherits `desktop_screen.tscn` and overrides `MsWord`/`TypingPuzzle` + `RansomNote`).
- [ ] Create standalone templates under `game_client/ui/os_simulation/Application/` or `game_client/ui/overlays/`:
  - `cutscene_report_view.tscn` + `.gd` (Status bar + `ProgressBar` + `CutscenePaperScroll` + `DeskBackground` + paper container)
  - `pastel_info_card.tscn` + `.gd` (replaces `_create_pastel_card`)
  - `report_figure_frame.tscn` + `.gd` (replaces `_create_figure_frame` + caption label)
- [ ] Wire `Scene_03_Incident.gd` to instantiate `cutscene_report_view.tscn` inside `_get_workspace_margin()` and instantiate card/figure templates for each dynamic step.
- [ ] Guard blinking/fade Tweens with `is_instance_valid()` on cleanup when transitioning to the ransomware phase.
- [ ] **Test Gate:**
  - Headless load `Scene_03_Incident.tscn`, trigger `_build_live_cutscene_ui()` and sample card/figure instantiation, verify rects fit within `MsWord` workspace and `z_index` does not overlap `RansomNote` (`z_index = 35`).
  - `pytest tests/test_analytics_contract.py -v` passes.

---

## Phase 3 (Highest Impact / Highest Risk): `typing_game.gd` & `incident_report_puzzle.gd` → Shared Word Assessment `.tscn`
**Current state:**
- `typing_game.gd` (1,957 lines, 96 UI nodes, 22 `StyleBoxFlat`s) — Pretest (`T04`/`P00`), attached to `Puzzle_Typing_Game.tscn` (embedded in `ms_word.tscn` & overridden in `Scene_03_Incident.tscn`).
- `incident_report_puzzle.gd` (1,620 lines, 74 UI nodes, 21 `StyleBoxFlat`s) — Posttest (`T14`/`P09`), attached to nearly-empty `Puzzle_Last_Boss_Summary.tscn`.
- Both duplicate `_build_doc_header`, `_build_paragraph_1..3`, `_build_figure_1_checkbox_visual`, `_build_figure_2_dragdrop_visual`, `_build_submit_footer`, plus identical Drag/Drop inner classes.

- [ ] **Step 3.1 — Promote inner Drag/Drop classes to standalone scripts:**
  - Extract `PretestDragPoolBtn`/`PosttestDragPoolBtn` → `game_client/ui/puzzles/components/drag_pool_button.gd`
  - Extract `PretestDropSlotBtn`/`PosttestDropSlotBtn` → `game_client/ui/puzzles/components/drop_slot_button.gd`
- [ ] **Step 3.2 — Create modular `.tscn` components (all previewable at `480×270`):**
  - `word_assessment_document.tscn` + `.gd` (ScrollContainer + DeskPanel + `348px` white PaperPanel + Document Header + Paragraph slots + Submit Footer)
  - `figure_1_checkbox_card.tscn` + `.gd` (Checkbox visual section)
  - `figure_2_flowchart_dragdrop.tscn` + `.gd` (4-step drag-and-drop flowchart using `drag_pool_button.gd` & `drop_slot_button.gd`)
- [ ] **Step 3.3 — Wire into `incident_report_puzzle.gd` FIRST (lower coupling, standalone in Scene 07):**
  - Keep `Puzzle_Last_Boss_Summary.tscn` root node name & script intact; instantiate `word_assessment_document.tscn` as child.
  - Keep all `T14` / `P09` scoring & telemetry code intact.
- [ ] **Step 3.4 — Wire into `typing_game.gd` SECOND (higher coupling with `ms_word.tscn` & `Scene_03_Incident.tscn`):**
  - **DO NOT** delete `PassageLabel` or `TextEdit` from `Puzzle_Typing_Game.tscn` (required by `Scene_03_Incident.tscn` overrides).
  - Instantiate `word_assessment_document.tscn` dynamically inside `typing_game.gd` when entering Pretest mode.
  - Keep all `T04` / `P00` scoring & telemetry code intact.
- [ ] **Test Gate:**
  - Headless instantiate `Puzzle_Last_Boss_Summary.tscn`, `Puzzle_Typing_Game.tscn`, `ms_word.tscn`, `Scene_03_Incident.tscn`, and `Scene_07_Recovery.tscn`.
  - Verify 0 missing node overrides, 0 compile errors, drag/drop + checkbox + dropdown bindings work, and widths stay ≤ `480px`.
  - `PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v` passes 11/11.

---

## Key Gotchas Checklist (จุดที่ต้องระวัง)
1. **Pre-existing compile error:** `incident_report_puzzle.gd:416` (`page_margin`) must be fixed before testing Phase 3 or `Scene_07_Recovery`.
2. **Inherited scene overrides (`parent_id_path` / `unique_id`):** `Scene_03_Incident.tscn` overrides `PassageLabel` and `TextEdit` inside `Puzzle_Typing_Game.tscn` via `ms_word.tscn` — never delete/rename those nodes.
3. **Inner classes cannot be attached in `.tscn`:** Drag-and-drop `Button` subclasses must become standalone `.gd` files first.
4. **Hardcoded paths & node names:** `Puzzle_Typing_Game.tscn`, `Puzzle_Last_Boss_Summary.tscn`, `Incoming_Call_UI`, `Dialogue_Box` are referenced by tests or other scripts.
5. **Telemetry contract separation:** Pretest (`T04`/`P00`) and Posttest (`T14`/`P09`) share UI layout, NOT telemetry IDs/metrics — keep telemetry logic in the parent puzzle controllers.
6. **`ScrollContainer` + `Label` autowrap at `480×270`:** Always set `size_flags_horizontal = SIZE_EXPAND_FILL` on wrapped labels inside `ScrollContainer` and verify `custom_minimum_size.x <= 480` so horizontal scroll/clipping doesn't appear.
7. **Tweens & signals on dynamic nodes:** Guard Tweens with `is_instance_valid()` and avoid double-connecting signals if a build function can be called more than once.
