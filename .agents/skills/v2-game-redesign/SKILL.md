---
name: v2-game-redesign
description: >-
  Runbook and task workflow for implementing the Cybersecurity Story Game v2.0
  redesign (Flashback Framing, Minimal Controls WASD/Space/Tab, Unified 3-Tab
  Panel with Items, Mood Lighting & Breather Props, Non-Linear Scene 6 Case
  Board with On-Demand Hints, Scene 7A Hands-on Safe Mode Cleanup, and Visual
  Circuit Breaker Post-test). Use this skill whenever a developer or AI agent
  picks up any v2.0 redesign task (V2-01 through V2-14) or modifies story
  triggers, controls, hints, persistence, or post-test flows.
---

# Cybersecurity Story Game v2.0 — Team AI Execution Skill

Use this skill to execute any phase or task of the v2.0 redesign safely, consistently, and without merge conflicts across teammates.

## 1. Read Before Editing

1. Read the master design & trigger spec in [README.md](../../../README.md).
2. Read the task checklist and file-ownership map in [2026-12-18-v2-redesign-master-tasks.md](../../../docs/superpowers/plans/2026-12-18-v2-redesign-master-tasks.md).
3. Follow all strict guardrails in [AGENTS.md](../../../AGENTS.md):
   - **Sensitive Scene:** `game_client/ui/os_simulation/notebook_screen.tscn` may only receive surgical styling/sizing/`theme_type_variation` edits. Never restructure nodes, rename nodes, change `unique_id`s, or break existing signals.
   - **Lowercase `res://` Paths:** Always use lowercase directory names (`res://scenes/...`, never `res://Scenes/...`).
   - **Single Source of Truth (OOP State):** Store all cross-scene chat, story flags, flashback triage state, and item state in `InventoryManager.playground_state` (`game_client/scripts/core/playground_session_state.gd`). Never reset state on scene re-entry.
   - **Telemetry Contract:** Preserve canonical `T01`–`T15` / `P00`–`P10` schema compatibility with `tests/test_analytics_contract.py`.

## 2. Core v2.0 Design Invariants (Do Not Violate)

- **Controls:** Support **`W A S D`** (move), **`Space`** (interact / advance / toggle room props), and **`Tab`** (toggle unified right-side Panel). Keep legacy `[C]`/`[T]`/`[E]` bindings working silently as aliases only if needed, never as required prompts.
- **Unified Right Panel:** 3 tabs only — **`Task`** | **`Chat`** | **`Items`**. Remove bottom `InventoryBar` clutter once `Items` tab is live.
- **No Spoon-Feeding:** Do NOT add idle auto-hints or auto-blinking icons. All guidance uses:
  - Short dialogue beats (2–4 lines per exchange) separated from quiet exploration/gameplay.
  - Reference cards in the `Items` tab (`Forensic Field Manual`).
  - **On-Demand 3-Tier Hints** (`Tier 1: Concept` → `Tier 2: Source` → `Tier 3: Direct Method`) triggered only when the player clicks the hint button, logging `hint_tier_reached`.
- **No Written Pre/Post Exam Screens:**
  - Pre-test baseline is captured silently via Flashback self-triage actions (`self_initiated_actions`).
  - Post-test is replaced by the interactive **Visual Circuit Breaker** (`T14`/`T15`).
  - Never display numeric scores to the player in End Credit.

## 3. Standard Execution Procedure (Per Task `V2-XX`)

1. **Claim Scope:** Confirm the specific Task ID (`V2-01`..`V2-14`) from the task plan and verify which files it owns to avoid overlapping edits with teammates.
2. **Inspect Existing Code:** Read the target `.gd` / `.tscn` files and check signal connections and `@onready` references before editing.
3. **Implement Surgically:** Prefer modular GDScript components (`ui/puzzles/components/`, `scripts/core/`) over rewriting large `.tscn` files.
4. **Update Task Checklist:** Mark the completed task `[x]` in `docs/superpowers/plans/2026-12-18-v2-redesign-master-tasks.md`.
5. **Run Verification Gates (Mandatory):**
   - Run Python analytics contract tests:
     ```bash
     PYTHONPATH=. .venv/bin/pytest tests/test_analytics_contract.py -v
     ```
   - Verify modified Godot scenes/scripts parse cleanly and run a focused scene test or visual screenshot check verifying:
     - All task entry triggers, in-scene triggers, and exit/transition triggers fire as specified in `README.md`.
     - No Thai text clipping, no overlapping UI, and no broken `@onready` / signal references.
6. **Report Clearly:** Summarize changed files, verified triggers, and test command output.
