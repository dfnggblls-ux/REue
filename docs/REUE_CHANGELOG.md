# REue — Development Changelog

## 2026-12-22 — Handoff snapshot
This entry records the state described in the user's conversation. It is not an independent source-code audit.

### Enemy Step 4.7: Basic Melee Attack
- Antigravity reported editing only `scripts/enemy_base.gd`.
- Its change summary showed `+247 / -53`.
- The reported implementation separated attack type (melee/charge) from attack phase and added a melee active phase.
- Reported melee tuning: 10 damage, 68 px range, 0.4 s windup, 0.16 s active, 0.55 s recovery, 28 px hitbox offset.
- Reported charge cooldown: 3.0 s.
- User tested charge mode: charge warning and charge attack worked.
- User tested melee-only mode by turning `Charge Enabled` OFF in the ToyAirPlane Inspector: enemy used melee and reduced Yuza's HP by 10.
- Latest screenshot showed Yuza at 90/100 HP after a melee hit.
- Latest Inspector screenshot showed `Charge Enabled` unchecked; verify whether this is a saved scene override or a temporary test setting.

### Outstanding issue
- Godot Debugger showed four errors, including a missing resource/autoload path and missing `DetectionArea` / `DetectionArea/CollisionShape2D` node paths from `player.gd` under `/root/main/Player`.
- These errors have not been confirmed fixed. Diagnose before adding more features.

## 2026-12-23 — Read-only project audit
- **Goal:** Audit actual workspace files in `D:\r-eue`, diagnose the four previously reported Godot Debugger errors, and verify the enemy system (`enemy_base.gd` / `toy_airplane.tscn`) without changing any source code, scenes, assets, or `project.godot`.
- **Files changed:** Documentation only (`docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`). No scripts, scenes, assets, or `project.godot` were modified.
- **Verified findings:**
  - `project.godot` (`4.7`, `Forward Plus`, `config_version=5`, editor `Godot_v4.7.1-stable_win64.exe`) currently has only one `[autoload]` entry: `HitstopManager="*uid://dcrpa5edjayv6"`. `scripts/hitstop_manager.gd` and its `.uid` file exist and match `uid://dcrpa5edjayv6`. `PlayerStats` is not in `[autoload]`, does not exist in `scripts/`, and is not referenced anywhere in scripts or scenes. No empty `res://` or `.` path exists in current project files.
  - `scripts/player.gd` no longer contains `$DetectionArea` or `$DetectionArea/CollisionShape2D` on lines 151/153 (those lines are now `$AttackHitbox` and `$AttackSFX`). All 17 remaining `$NodePath` references match `scene/player.tscn`. However, lines 137–144 still contain 3 unused leftover enemy-detection variables (`show_detection_debug`, `target_player`, `target_hurtbox`).
  - `scene/player.tscn` confirms only the root `Player` node has `scale = Vector2(4, 4)` (not `AnimatedSprite2D`), and `blink_interval = 0.8` is overridden in the scene. `project.godot` binds `dash` to `K` and Right Mouse Button (while `player.gd` HUD text says `DASH [Q]`).
  - `scripts/enemy_base.gd` contains the Step 4.7 melee + charge state machine (`melee_damage = 10`, `charge_damage = 20`, `charge_enabled = true` default).
  - `scene/toy_airplane.tscn` (instanced by `scene/main.tscn`) explicitly saves `charge_enabled = false` on line 22.
  - Discovered a duplicate scene `scene/toy_air_plane.tscn` (without `charge_enabled = false`), which is NOT instanced by `scene/main.tscn`.
- **Validation performed:** Static file inspection and cross-checking of all `.gd`, `.tscn`, `.uid`, and `project.godot` files. Godot runtime / headless CLI execution was NOT performed in this audit.
- **Remaining known issues / needs verification:**
  - Runtime Debugger check in Godot (`F5`) is needed to verify whether any of the 4 historical errors still occur now (especially whether `HitstopManager="*uid://dcrpa5edjayv6"` loads cleanly in Godot 4.7.1).
  - Unused leftover variables in `scripts/player.gd` lines 137–144.
  - Duplicate unused scene `scene/toy_air_plane.tscn` and saved `charge_enabled = false` override in `scene/toy_airplane.tscn`.
  - Untested enemy combat scenarios (charge-to-melee loop with `Charge Enabled` ON, dash i-frames, attack interruption, all approach angles, multi-enemy).

## 2026-12-23 — Runtime F5 verification (Project Stabilization)
- **Goal:** Verify whether the four previously reported Debugger errors still occur at runtime in Godot `4.7.1.stable`.
- **Files changed:** Documentation only (`docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`). No scripts, scenes, assets, or `project.godot` were modified.
- **Validation actually performed:** Developer ran `main.tscn` (`F5`) in Godot `4.7.1.stable` and provided a screenshot of the running game and Godot Output/Debugger status bar.
  - Result: **0 Errors, 0 Warnings** (38 normal `print()` debug logs).
  - Player attack works; `ToyAirPlane` detection, melee hit, Yuza hit reaction, invincibility, knockback, and HUD (`YUZA - 70 / 100 HP`) all confirmed working.
- **Remaining known issues / next stabilization items:**
  - Confirm with developer before cleaning unused variables in `scripts/player.gd` lines 137–144, clarifying duplicate scene `scene/toy_air_plane.tscn` vs `scene/toy_airplane.tscn`, and testing full Charge ON + Melee combat loop.

## 2026-12-23 — Align Dash HUD text with K / Right Mouse Button
- **Goal:** Match the Dash HUD label with the existing `dash` Input Map bindings (`K` and Right Mouse Button) per developer request.
- **Files changed:** `scripts/player.gd` (lines 1418, 1425, 1440, 1457, 1461), `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`.
- **Summary of implementation:** Updated the 5 Dash HUD strings in `update_dash_ui()` from `DASH [Q]` to `DASH [K / RMB]`. `project.godot` already bound `dash` to keyboard `K` (`physical_keycode = 75`) and Right Mouse Button (`button_index = 2`), so `project.godot` did not need changes.
- **Validation actually performed:** Static read-back of `scripts/player.gd` lines 1412–1465; Godot runtime verification not run via CLI (manual `F5` check instructions provided to developer).
- **Remaining known issues:** Unused variables in `scripts/player.gd` lines 137–144, duplicate scene `scene/toy_air_plane.tscn` vs `scene/toy_airplane.tscn`, saved `charge_enabled = false` in `scene/toy_airplane.tscn`, and full Charge + Melee combat test checklist.

## 2026-12-23 — Finish Project Stabilization cleanup
- **Goal:** Remove the approved duplicate scene `scene/toy_air_plane.tscn`, clean up 3 unused leftover variables in `scripts/player.gd`, and verify `charge_enabled` is restored in `scene/toy_airplane.tscn`.
- **Files changed:**
  - Deleted: `scene/toy_air_plane.tscn` (unused duplicate, verified zero references across the project).
  - Modified: `scripts/player.gd` (removed unused `show_detection_debug`, `target_player`, `target_hurtbox` block).
  - Updated docs: `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`.
- **Summary of implementation:** Confirmed developer already restored `charge_enabled` to default `true` in `scene/toy_airplane.tscn` and runtime-verified `DASH [K / RMB]` HUD label. Removed the 3 unused enemy-detection leftovers from `scripts/player.gd` and deleted `scene/toy_air_plane.tscn`.
- **Validation actually performed:** Static verification that nothing references `toy_air_plane.tscn`, `uid://c3mynke7kxt7b`, `show_detection_debug`, `target_player`, or `target_hurtbox` in `player.gd` / `scene/*.tscn`. Godot runtime test after this cleanup still needs manual `F5` confirmation by the developer.
- **Remaining known issues:** Project Stabilization foundation is complete; next step is Stage 1 planning and incremental implementation after a quick `F5` sanity check.

## 2026-12-23 — Stage 1 Step 1.1: Base Scene (`stage_1.tscn`)
- **Goal:** Create the foundational Stage 1 scene (Childhood Isolation) with playable boundaries, walls, camera limits, spawn markers, `Player`, and `ToyAirPlane` encounters while keeping `main.tscn` intact.
- **Files changed:**
  - Created: `scene/stage_1.tscn`, `scripts/stage_1.gd`
  - Updated docs: `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`
- **Summary of implementation:**
  - Built `Stage1` (`Node2D`) with dark melancholic placeholder floor (`FloorPlaceholder`) and solid Layer 1 walls (`Walls`) forming a quiet entry room, a wide doorway, and a main yard (`x: 80..2080`, `y: 120..760`), plus `Markers` (`PlayerSpawn`, `ChildNPCSpawn`, `ExitPortalSpawn`) for upcoming steps.
  - Instanced `Player` (`res://scene/player.tscn`) in the safe entry room and 2 spaced-out `ToyAirPlane` enemies (`res://scene/toy_airplane.tscn`) in the yard so they engage one at a time.
  - Added `scripts/stage_1.gd` to configure `Player/Camera2D` world limits (`0..2160`, `0..880`) without modifying `player.tscn` or `camera.gd`.
- **Validation actually performed:** Static review of all node paths, collision layers (`Walls` Layer 1 blocks both `Player` and `ToyAirPlane`), `mouse_filter = 2` on all `ColorRect` placeholders, and `ExtResource` UIDs. Godot runtime testing not run via CLI; developer to test via `F6` in Godot.
- **Remaining known issues:** Needs manual `F6` test in Godot. Child NPC interaction (Step 1.2) and exit portal (Step 1.3) are next.

## 2026-12-23 — Stage 1 Step 1.2: Interact Input (`E`) & Silent Child NPC
- **Goal:** Add the `interact` (`E`) input action and implement the Stage 1 isolated child NPC at the edge of the map who does not respond and keeps playing when Yuza interacts.
- **Files changed:**
  - Modified: `project.godot` (added `interact` input action bound to keyboard `E` / `physical_keycode = 69`), `scene/stage_1.tscn` (added `NPCs/IsolatedChildNPC` at `Vector2(1260, 175)`).
  - Created: `scene/isolated_child_npc.tscn`, `scripts/isolated_child_npc.gd`.
  - Updated docs: `docs/REUE_PROJECT_STATUS.md` (including team note on collaborator handling map art), `docs/REUE_CHANGELOG.md`.
- **Summary of implementation:**
  - `IsolatedChildNPC` uses an `Area2D` (`InteractionArea`, Layer 0 / Mask 1) to detect `Player` (group `"player"`), a small solid `StaticBody2D` (`BodyCollision`, Layer 1), an `AnimatedSprite2D` ready for future art, and a subtle placeholder visual of a child sitting and playing alone.
  - Approaching displays `[E]`; pressing `E` prints a debug note and shows a brief fading `...` cue while the child never turns, speaks, or stops playing.
- **Validation actually performed:** Static review of `project.godot` Input Map serialization, all `$NodePath` references in `isolated_child_npc.gd`, and placement in `stage_1.tscn` (outside both `ToyAirPlane` idle detection radii). During developer's `F6` test in Godot 4.7.1, a GDScript parser error occurred on line 115 (`Cannot infer the type of "show_prompt"` due to `Variant` from `player_in_range.get("is_dead")`). Fixed `update_prompt_visibility()` to call typed `can_interact() -> bool` directly (`prompt_label.visible = can_interact()`).
- **Remaining known issues:** Needs fresh `Project -> Reload Current Project` and `F6` verification in Godot after the parser fix. Next small step is Stage 1 Step 1.3 (exit portal / stage transition + ambience audio hook), after which Stage 1 is ready to receive collaborator map art.

## 2026-12-23 — Stage 1 Step 1.3: Reusable Exit Portal, Fade Transition, Stage 2 Placeholder & Ambience Slot
- **Goal:** Complete the functional Stage 1 loop by adding an interactive exit portal (`[E]`) with black fade transition to a placeholder Stage 2 room, plus an ambience audio slot (`AmbiencePlayer`).
- **Files changed:**
  - Created: `scene/stage_portal.tscn`, `scripts/stage_portal.gd`, `scene/stage_2.tscn`, `scripts/stage_2.gd`.
  - Modified: `scene/stage_1.tscn` (added `ExitPortal` at `(1996, 440)` pointing to `res://scene/stage_2.tscn` and `AmbiencePlayer`), `scripts/stage_1.gd` (added `start_ambience()`), `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`.
- **Summary of implementation:**
  - `StagePortal` detects `Player` (group `"player"`, Layer 1) via `InteractionArea`, shows `[E]`, fades a full-screen `TransitionLayer/FadeRect` to black over `0.6s`, and transitions to `target_scene_path`. All local variables are explicitly typed to avoid Godot 4.7 Variant inference parser errors.
  - Created minimal `stage_2.tscn` arrival room so the transition can be tested immediately.
  - Added `AmbiencePlayer` (`AudioStreamPlayer`, `volume_db = -10.0`) to Stage 1 and Stage 2, auto-played safely only when a stream is assigned.
- **Validation actually performed:** Static check of all explicit variable types (zero `:=` on Variant expressions), all `$NodePath` references, and `ExtResource` paths. Godot runtime verification not run via CLI; developer to test via `Project -> Reload Current Project` and `F6` on `stage_1.tscn`.
- **Remaining known issues:** Needs manual `F6` test in Godot. Player ground shadow (via code `_draw()` in `player.gd`) proposed for the next small step upon developer approval.

## 2026-12-23 — Add code-drawn pixel ground shadow under Player
- **Goal:** Add a crisp pixel-art ground shadow beneath Yuza's feet using code only (no extra sprite asset and no changes to `player.tscn` hierarchy or transforms), after developer confirmed Stage 1 → Stage 2 transition works.
- **Files changed:** `scripts/player.gd`, `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`.
- **Summary of implementation:** Added Inspector-configurable shadow properties (`shadow_enabled`, `shadow_offset = Vector2(0, 23)`, `shadow_width = 14.0`, `shadow_color = Color(0, 0, 0, 0.48)`), called `queue_redraw()` in `_ready()`, and implemented `_draw()` with a 3-row non-overlapping pixel-art oval aligned to Yuza's `4×` pixel grid beneath `AnimatedSprite2D`.
- **Validation actually performed:** Inspected `assets/image/player/player idle.png` to align local Y coordinate (`+23`) with Yuza's shoes; verified all variables in `_draw()` are explicitly typed and `player.tscn` was untouched. Godot runtime visual check pending developer's `F6` test.
- **Remaining known issues:** Developer to verify shadow position/visibility in Godot (`F6`) and confirm readiness to move into Stage 2 (Hermit Crab / Monster Kelomang) or Stage 1 map art integration.

## 2026-12-23 — Ready-to-Paint Stage 1 TileSet & Map Scene for Kinar
- **Goal:** Configure a `16×16` `TileSet` with Layer 1 collision polygons from Dafkha's newly added PNG tilesets and create a dedicated, Git-safe map painting scene (`scene/stage_1_map.tscn`) so Kinar can paint Stage 1 directly in Godot without manual collision setup.
- **Files changed:**
  - Created: `resources/reue_tileset.tres` (931 non-empty `16×16` tiles across 5 PNG atlases, all with Layer 1 `16×16` collision polygons), `scene/stage_1_map.tscn`, `scripts/editor_guide.gd`.
  - Modified: `scene/stage_1.tscn` (instanced `Stage1Map` above placeholder floor/walls and behind `NPCs`/`Player`/`Enemies`), `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_CHANGELOG.md`.
- **Summary of implementation:**
  - `stage_1_map.tscn` provides 3 `TileMapLayer` nodes scaled to `(4, 4)` (`64×64` px on screen, matching Yuza): `GroundLayer` (`collision_enabled = false`), `DecorLayer` (`collision_enabled = false`), and `WallsAndObstaclesLayer` (`collision_enabled = true`, Layer 1 solid collision for both `Player` and `ToyAirPlane`).
  - Added `EditorGuide` (`ReferenceRect` + labeled spawn hints for `PLAYER START`, `ANAK KECIL`, `MUSUH 1`, `MUSUH 2`, `PINTU KELUAR`) that auto-hides in `_ready()` when the game runs.
- **Validation actually performed:** Programmatic alpha scan of all 5 PNG atlases (`walls_floor.png`, `decorative_cracks_floor.png`, `decorative_cracks_walls.png`, `Objects.png`, `doors_lever_chest_animation.png`), static check of `reue_tileset.tres` header/footer and `stage_1_map.tscn` / `stage_1.tscn` references. Godot runtime test pending Dafkha's reload & push to GitHub, then Kinar's `git pull`.
- **Remaining known issues:** Note to Dafkha that the 5 `WhatsApp Image ... .jpeg` files in `assets/image/tileset/` have solid white backgrounds (JPEG has no transparency) and `Pixel 16 v2 village free.png` (`282×276`) does not divide evenly by 16; convert the abandoned-house JPEGs to transparent PNG if desired as building props later.

## Documentation policy
For every future approved code change, append:
- Date
- Goal
- Files changed
- Summary of implementation
- Validation actually performed
- Remaining known issues
