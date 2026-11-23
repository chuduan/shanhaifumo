# 角色秘技选择框 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let players choose a configured role secret technique from the RoleSelect screen and use the selected technique in combat.

**Architecture:** Add a typed `UltimateDefinition` resource and a list on `RoleDefinition`, keeping the established `ultimate_*` internal field names. `GameSession` stores the chosen ultimate ID per role; RoleSelect opens a settings-driven popup and updates the selection; Battle resolves availability and effects through the selected resource while retaining Wuji's existing unlock-progress behavior.

**Tech Stack:** Godot 4, GDScript, `.tres` resources, existing PowerShell smoke-test runner.

**Spec:** `docs/superpowers/specs/2026-11-17-role-secret-technique-selection.md`

## Global Constraints

- Reuse only existing secret techniques; do not add role content or alter effects, unlock rules, cooldowns, or names.
- Keep all UI geometry and style values in `RoleSelectSettings` / `data/role_select_settings.tres`.
- Preserve user changes already present in the worktree; do not commit or push.
- Use project naming rules in `docs/bible/08_naming.md`; append new `CardEffectDefinition.Kind` values only if required (not expected).
- Use `tools/run_smoke_tests.ps1`; `.tres` edits require Godot `--import` before tests.

## Review Focus

- Role with no configured technique: selector does not open an empty panel (Task 4 test).
- Role with one technique: panel shows it and selection resolves to it (Task 4 test).
- Selection saved per role and read in another Battle instance (Task 3 test).
- Wuji's technique remains unavailable until existing form progress is complete and re-seals after use (Task 3 regression test).
- Yunlan's existing energy-generation behavior and cooldown remain unchanged (Task 3 regression test).

---

### Task 1: Add typed secret-technique data

**Files:**
- Create: `scripts/ultimate_definition.gd`
- Modify: `scripts/role_definition.gd`
- Test: `tests/role_select_smoke.gd`

**Interfaces:**
- Produces `UltimateDefinition` fields: `ultimate_id: String`, `ultimate_name: String`, `ultimate_texture: Texture2D`, `ultimate_description: String`, `unlock_description: String`, `ultimate_effects: Array[CardEffectDefinition]`, `ultimate_temporary_energy_multiplier: int`, `ultimate_cooldown_rounds: int`.
- Produces `RoleDefinition.ultimates: Array[UltimateDefinition]` and `ultimate_for(ultimate_id: String) -> UltimateDefinition`.

- [x] **Step 1: Write failing data-contract assertions** for the role technique list and lookup API.
- [x] **Step 2: Run the role-select smoke test** and confirm the new assertions fail because the resource/list interface is absent.
- [x] **Step 3: Implement the resource and role lookup method** using the exact fields above; update `is_placeholder()` to account for the list.
- [x] **Step 4: Run role-select smoke test** and confirm the resource contract assertions pass.

### Task 2: Migrate the existing technique data

**Files:**
- Modify: `data/roles/yunlan.tres`
- Modify: `data/roles/wuji.tres`
- Test: `tests/ultimate_smoke.gd`

**Interfaces:**
- Consumes Task 1 `UltimateDefinition` and `RoleDefinition.ultimates`.
- Produces one list entry for Yunlan (`yunlan_ultimate`, existing icon/effect/cooldown) and one for Wuji (`baguaguidao`, existing effects and unlock copy).

- [x] **Step 1: Assert both role resources contain the current technique in the new list**, with their existing descriptions, icon, effects, and cooldown values.
- [x] **Step 2: Run `ultimate` smoke test** and confirm it fails on the missing list entries.
- [x] **Step 3: Migrate the two role resources** without changing technique behavior or user-authored Wuji text.
- [x] **Step 4: Run Godot `--import` then `ultimate` smoke test** and confirm data loads and current technique assertions pass.

### Task 3: Persist selection and use it in Battle

**Files:**
- Modify: `scripts/game_session.gd`
- Modify: `scripts/battle.gd`
- Modify: `scripts/in_game.gd`
- Test: `tests/ultimate_smoke.gd`, `tests/in_game_smoke.gd`

**Interfaces:**
- Produces `GameSession.select_ultimate(role: RoleDefinition, ultimate_id: String) -> bool` and `selected_ultimate_for(role: RoleDefinition) -> UltimateDefinition`; selection is keyed by role ID and defaults to the first entry.
- Battle and InGame consume the resolved technique for availability, activation, icon and hover description.

- [x] **Step 1: Add tests** for per-role selection persistence across Battle instances, selection resolution, Yunlan's existing energy effect/cooldown, and Wuji's unlock/reseal behavior.
- [x] **Step 2: Run `ultimate` smoke test** and verify new selection assertions fail before implementation.
- [x] **Step 3: Implement GameSession selection storage and Battle resolution**; retain existing Wuji form progress and effect settlement.
- [x] **Step 4: Run `ultimate` smoke test** and verify all old and new technique behavior passes.

### Task 4: Build the RoleSelect technique chooser

**Files:**
- Modify: `scripts/role_select_settings.gd`
- Modify: `data/role_select_settings.tres`
- Modify: `scripts/role_select.gd`
- Test: `tests/role_select_smoke.gd`

**Interfaces:**
- Settings expose chooser panel geometry, icon size/gap, colors, corner radius, and hover-description layout.
- RoleSelect builds a rounded panel anchored to the left of the existing technique button, creates one icon button per current role entry, selects via `GameSession`, and displays name/effect/unlock detail on hover.

- [x] **Step 1: Add tests** for open state, left-of-button placement, per-role icon count, selected icon, hover copy, outside-click close, and empty-list behavior.
- [x] **Step 2: Run role-select smoke test** and verify the new chooser assertions fail.
- [x] **Step 3: Implement chooser controls and configured layout**; remove the old navigation-to-empty-target behavior from the technique button.
- [x] **Step 4: Run role-select smoke test** and verify chooser interactions and existing role-select behavior pass.

### Task 5: Update Bible and verify integration

**Files:**
- Modify: `docs/bible/14_roles.md`
- Modify: `docs/bible/05_ui_hud/role_select.md`
- Modify: `docs/bible/05_ui_hud/battle.md`
- Modify: `docs/bible/08_naming.md`
- Modify: `docs/bible/11_assets.md`
- Modify: `docs/bible/_index.md` (only if the quick-reference entry needs updating)
- Append: `docs/bible/99_decisions.md` (main + `.main_operator`)
- Verify: `tests/ultimate_smoke.gd`, `tests/role_select_smoke.gd`, remaining smoke suite as required by `docs/handoff.md` §5.

- [x] **Step 1: Document the role technique list and RoleSelect chooser behavior**, changing only affected paragraphs.
- [x] **Step 2: Run the relevant/full smoke suite**; all 4 directly affected tests and 22/23 full-suite tests printed `test passed`. `enemy_library` failed its existing probe-file write assertion under this workspace's Godot process permissions; see delivery report.
- [x] **Step 3: Inspect `git diff --check`, status and scoped diff**, preserving pre-existing worktree changes and reporting the unrelated smoke failure.
