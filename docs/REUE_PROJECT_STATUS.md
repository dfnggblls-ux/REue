# REue — Project Status / Technical Handoff

**Last audited:** 2026-12-23 (read-only static file audit; Godot runtime not executed in this audit)  
**Workspace verified:** `D:\r-eue`  
**Engine / Project config verified:** `project.godot` uses `config_version=5`, `config/features=PackedStringArray("4.7", "Forward Plus")`, `rendering_device/driver.windows="d3d12"`, `textures/canvas_textures/default_texture_filter=0` (Nearest). `.godot/editor/project_metadata.cfg` records editor executable `Godot_v4.7.1-stable_win64.exe`.  
**Git status (verified 2026-12-23):** `.git` repository exists on branch `main` (1 commit `4704271`). `project.godot` is modified; `AGENTS.md`, `docs/`, `scene/`, `scripts/`, and newer assets are currently untracked. Make a backup or Git checkpoint before significant edits.

## 1. Project overview
- Name: REue (`config/name="REue"` in `project.godot`)
- Main scene (`project.godot` line 14): `uid://bb2les2yvudxo` → `res://scene/main.tscn`
- Genre: 2D top-down pixel-art narrative RPG.
- Combat direction: real-time hack-and-slash, with directional movement, combo attacks, dodge/dash, enemy telegraphs, hit reactions, knockback, and boss encounters.
- **Team & roles (updated 2026-12-23):**
  - **Dafkha:** Game systems, gameplay flow, sourcing/making image assets (characters, enemies, tilesets), and main project/Git coordination.
  - **Kinar:** Designing and painting the in-Godot maps (`scene/stage_1_map.tscn`, etc.) using the pre-configured `TileSet` & `TileMapLayer` setup (working on a separate laptop with Godot 4.7.2, syncing via GitHub).
  - **Antigravity:** Coding (GDScript), TileSet/collision technical setup, and patient step-by-step guidance for both Dafkha and Kinar.
- Map art handoff timing: Stage 1 functional flow (Steps 1.1–1.3) is ready; next focus is Stage 1 map creation & asset integration with Kinar. Target pixel scale to match Yuza (`16×32` px scaled `4×`): `16×16` px tiles rendered at `4×` (`64×64` px on screen), or a full-map PNG at `1/4` resolution (`540×220` px scaled `4×`). Keep map visual assets in `assets/image/tileset/` (or a dedicated map subfolder) to minimize Git merge conflicts across laptops.

## 2. Verified project structure (`D:\r-eue`)
Root files:
- `project.godot`, `AGENTS.md`, `icon.svg`, `.editorconfig`, `.gitattributes`, `.gitignore`

Docs (`docs/`):
- `REUE_PROJECT_STATUS.md`
- `REUE_STORY_BIBLE.md`
- `REUE_CHANGELOG.md`

Resources (`resources/`):
- `reue_tileset.tres` (updated 2026-12-23 — cleaned from 5,322 to 1,722 lines by removing broken out-of-bounds `sources/3` and unused `sources/10`; retains `walls_floor.png`, `decorative_cracks_floor.png`, `decorative_cracks_walls.png`, `doors_lever_chest_animation.png`, `grass.png`, `plains.png`, and `Objects.png` [`sources/11`] with trunk-only collision polygons on big trees and solid collision on bushes/stumps/rocks).

Scripts (`scripts/` — 14 `.gd` files):
- `camera.gd` (`uid://dayerctnrp3s8`)
- `damage_popup.gd` (`uid://lwrve5b26ofu`)
- `damage_tester.gd` (`uid://bfdx4bcu87wx1`)
- `editor_guide.gd` (added 2026-12-23 — auto-hides map editor reference labels when running the game)
- `enemy_base.gd` (`uid://ck0hrt03vs3l`)
- `enemy_hurtbox.gd` (`uid://dckjhm7yry0qw`)
- `hitstop_manager.gd` (`uid://dcrpa5edjayv6`)
- `isolated_child_npc.gd` (added 2026-12-23 — Stage 1 silent child NPC with `E` interaction; verified working in runtime)
- `player.gd` (`uid://43cnlf43tu5f`)
- `player_hurtbox.gd` (`uid://dyrimeyahmve`)
- `stage_1.gd` (added 2026-12-23 — Stage 1 camera limits & ambience controller)
- `stage_2.gd` (added 2026-12-23 — Stage 2 placeholder room camera limits & ambience controller)
- `stage_portal.gd` (added 2026-12-23 — reusable stage exit portal with `[E]` prompt and black fade transition)
- `training_dummy.gd` (`uid://cypddqmp41mbw`)
- `warp_portal.gd` (added 2026-12-23 — paired intra-stage teleport portal with `[E]` prompt and brief fade)
- **Verified absent:** No `PlayerStats.gd` or `player_stats.gd` exists anywhere in `D:\r-eue` (only historical editor folding cache files from 2026-12-15 remain under `.godot/editor/`).

Scenes (`scene/` — 11 `.tscn` files):
- `damage_popup.tscn` (`uid://c3f3kgu3ooiad`)
- `damage_tester.tscn` (`uid://cf44ws8xgirtp`)
- `isolated_child_npc.tscn` (added 2026-12-23 — Stage 1 silent child NPC, runtime verified)
- `main.tscn` (`uid://bb2les2yvudxo`) — combat test sandbox (still `run/main_scene` for now); instances `player.tscn`, `training_dummy.tscn`, `damage_tester.tscn`, and `toy_airplane.tscn`.
- `player.tscn` (`uid://vm30xv1h74cv`)
- `stage_1.tscn` (updated 2026-12-23 — full 9-room blueprint integration: `Player` in Room A Spawn, `IsolatedChildNPC` in Room D, 4 `ToyAirPlane`s in Rooms C & E, placeholder `ToyAirPlaneBoss` in Room H Boss Arena, 4 paired `WarpPortal`s `1A↔1B`, `2A↔2B`, `3A↔3B`, `4A↔4B`, and `ExitPortal` `ST2` between H & I; camera limits `-128..9472`, `-896..7360`; pending `F6` test).
- `stage_1_map.tscn` (rebuilt 2026-12-23 to match `REUE_Stage1_TileMap_Blueprint_Lengkap.png`: 9 rooms `A–I`, 16 main corridors `M01–M16`, 12 secret grass paths `S01–S12`, 6,818 ground tiles, 1,999 airtight Layer 1 stone wall tiles, 14 inset trees on `TreesLayer` [`z_index = 10`], 10 decor tiles, 15 abandoned house/dead-tree `Sprite2D`s across zones `B01–B12`, room `EditorGuide` labels, and melancholic `CanvasModulate`).
- `stage_2.tscn` (added 2026-12-23 — minimal placeholder destination room for Stage 1 exit transition test).
- `stage_portal.tscn` (added 2026-12-23 — reusable portal with `InteractionArea`, `[E]` label, placeholder glowing door, and `TransitionLayer/FadeRect`).
- `warp_portal.tscn` (added 2026-12-23 — reusable paired intra-stage teleport portal).
- `toy_airplane.tscn` (`uid://duimixmtx4ya4`) — **instanced by `main.tscn` and `stage_1.tscn`**; `charge_enabled` restored to script default (`true`) on 2026-12-23. *(Duplicate `toy_air_plane.tscn` was deleted on 2026-12-23 with developer approval.)*
- `training_dummy.tscn` (`uid://0dobki1gsmqw`)

Assets (`assets/`):
- `assets/audio/` (6 audio files)
- `assets/backsound/` (empty)
- `assets/image/enemy/` (`Skeleton.png`, `Slime_Green.png`)
- `assets/image/player/` (`16x32 Hit.png`, `16x32 Punch.png`, `16x32 Walk.png`, `player attack 2.png`, `player attack 3.png`, `player idle.png`, plus `.pxo` source files `attackenemy.pxo`, `player attack 2.pxo`)
- `assets/image/tileset/` (populated 2026-12-23 by Dafkha: 11 clean `16×16` PNG sheets incl. `walls_floor.png`, `decorative_cracks_floor.png`, `decorative_cracks_walls.png`, `Objects.png`, `doors_lever_chest_animation.png`; plus `Pixel 16 v2 village free.png` [282×276 uneven grid] and 5 `.jpeg` images [white non-transparent backgrounds — need PNG transparency conversion before direct use as props]).
- `assets/image/UI/` (`LifeBarMiniProgress.png`, `LifeBarMiniUnder.png`)

### Autoload (`project.godot` lines 18–20, verified)
- Only one autoload is currently registered:
  - `HitstopManager="*uid://dcrpa5edjayv6"`
- `scripts/hitstop_manager.gd` exists and its `.uid` file (`scripts/hitstop_manager.gd.uid`) contains `uid://dcrpa5edjayv6`.
- `PlayerStats` is **not** in `[autoload]` and is not referenced by any script or scene.

## 3. Player / Yuza — verified in `scripts/player.gd` & `scene/player.tscn`
- Root node: `Player` (`CharacterBody2D`, `motion_mode = 1`), `scale = Vector2(4, 4)`.
- `AnimatedSprite2D` child has default scale `(1, 1)` (only root `Player` is scaled to `(4, 4)`). Do not change Player root scale or transforms without approval.
- Node tree verified in `scene/player.tscn`:
  - `Player` → `AnimatedSprite2D`, `CollisionShape2D`, `AttackHitbox` (`CollisionShape2D`), `AttackUp`, `AttackDown`, `AttackRight`, `AttackLeft`, `AttackSFX`, `HitSFX`, `DashSFX`, `PlayerHurtSFX`, `Camera2D`, `PlayerHurtbox` (`CollisionShape2D`), `PlayerHUD` (`HealthBar`, `HealthText`, `DashBar`, `DashText`, `GameOver` → `background`, `CenterContainer/VBoxContainer/{Title, Subtitle, RetryButton}`).
- All 17 `$NodePath` references currently in `scripts/player.gd` match nodes in `scene/player.tscn`. `player.tscn` does **not** have a `DetectionArea` child.
- Movement & Combat settings verified in `scripts/player.gd`:
  - `SPEED = 300.0`
  - 3-stage combo: `attack_damage = 20`, `attack_2_damage = 20`, `attack_3_damage = 35`; knockback `6.0 / 8.0 / 36.0`; `combo_window = 0.5`, `finisher_recovery = 0.15`; hit-target tracking via `hit_targets` dictionary.
  - Dash: `dash_speed = 750.0`, `dash_duration = 0.18`, `dash_cooldown = 0.5`, `dash_invincibility = true`, afterimages enabled.
  - **Dash input & HUD aligned (2026-12-23 — runtime verified):** `project.godot` binds `dash` to keyboard `K` (`physical_keycode = 75`) and Right Mouse Button (`button_index = 2`). `scripts/player.gd` displays `DASH [K / RMB] - ...`, confirmed working by developer in Godot.
  - Health & Hit Reaction: `max_health = 100`, `hitstun_duration = 0.15`, `invincibility_duration = 0.8`, `player_hit_flash_duration = 0.1`, script default `blink_interval = 0.08` — **scene override verified:** `scene/player.tscn` line 879 overrides `blink_interval = 0.8`.
  - Uses `HitstopManager.freeze(...)`, `Camera2D.combat_shake(...)`, and `res://scene/damage_popup.tscn`.
  - Adds self to `"player"` group in `_ready()`.
  - Code-drawn pixel-art ground shadow added in `scripts/player.gd` (`_draw()`, configurable via `shadow_enabled`, `shadow_offset = Vector2(0, 23)`, `shadow_width = 14.0`, `shadow_color`) without altering `player.tscn` hierarchy/scale (2026-12-23, pending manual `F6` check).
  - Unused leftover enemy-detection variables (`show_detection_debug`, `target_player`, `target_hurtbox`) were removed from `scripts/player.gd` on 2026-12-23.

## 4. Enemy / ToyAirPlane — verified in `scripts/enemy_base.gd` & `scene/toy_airplane.tscn`
- Root node: `ToyAirPlane` (`CharacterBody2D`, `motion_mode = 1`, `collision_layer = 16`).
- Node tree verified in `scene/toy_airplane.tscn`:
  - `ToyAirPlane` → `AnimatedSprite2D`, `CollisionShape2D` (Rect `36×24`), `EnemyHurtbox` (`enemy_hurtbox.gd`, Rect `56×40`), `DetectionArea` (Circle radius `220.0`), `EnemyAttackHitbox` (Circle radius `34.0`).
- All 5 `$NodePath` references in `scripts/enemy_base.gd` match `scene/toy_airplane.tscn`.
- **Scene settings verified (2026-12-23):** `scene/toy_airplane.tscn` no longer has the `charge_enabled = false` override (uses script default `charge_enabled = true`). Duplicate `scene/toy_air_plane.tscn` has been deleted.
- Script defaults verified in `scripts/enemy_base.gd` (Step 4.7 implementation confirmed present):
  - `max_health = 75`, `chase_speed = 160.0`, `stopping_distance = 90.0`, `ATTACK_RANGE_TOLERANCE = 4.0`.
  - Attack enums: `AttackType { NONE, MELEE, CHARGE }` and `AttackState { NONE, WINDUP, MELEE_ACTIVE, CHARGE, RECOVERY }`.
  - Charge defaults: `charge_enabled = true`, `charge_cooldown = 3.0`, `attack_windup_duration = 0.65`, `charge_speed = 520.0`, `attack_charge_duration = 0.32`, `attack_recovery_duration = 0.75`, `charge_damage = 20`, `charge_hitbox_offset = 12.0`.
  - Melee defaults: `melee_damage = 10`, `melee_range = 68.0`, `melee_windup_duration = 0.4`, `melee_active_duration = 0.16`, `melee_recovery_duration = 0.55`, `melee_hitbox_offset = 28.0`.
  - Static code review confirms: melee does not dash (`velocity = Vector2.ZERO`), `has_hit_player` prevents repeated hits per attack, and taking damage during `WINDUP` / `MELEE_ACTIVE` / `CHARGE` interrupts the attack into `RECOVERY`.

### Testing status for Enemy
- **Previously confirmed by user (historical):**
  - Charge warning and charge attack worked when `Charge Enabled` was ON.
  - Melee-only behavior worked when `Charge Enabled` was OFF.
  - Melee attack reduced Yuza's HP by 10 (`YUZA - 90 / 100 HP`).
- **NEEDS VERIFICATION (not yet proven by runtime tests):**
  - Full combat loop with `Charge Enabled` ON (charge → 3.0 s cooldown → close in → melee).
  - Dash i-frames against both charge and melee attacks.
  - Interrupting enemy windup / active attack with Yuza's combo.
  - Approach from all directions (left, right, up, down, diagonal).
  - Single-hit guarantee and no stuck enemy state across repeated encounters.
  - Multiple enemies at once.

## 5. Runtime Debugger verification (2026-12-23 — VERIFIED IN GODOT 4.7.1.stable)
Developer ran `main.tscn` (`F5`) in `Godot 4.7.1.stable` and shared a screenshot + report confirming:
- **Debugger status:** **0 Errors (red), 0 Warnings (yellow)**, 38 normal `print()` debug messages in Output.
- **Confirmed working in runtime:**
  - All 4 previously reported Debugger errors (autoload/resource error + `DetectionArea` node-not-found errors) are **gone**.
  - `HitstopManager` autoload loads without error; player attack works normally.
  - `ToyAirPlane` detects player (orange ring), performs melee attacks (`ToyAirPlane Melee Hit Player!`, `ToyAirPlane Attack: RECOVERY`), triggers Yuza's hit reaction, invincibility, knockback, and updates HUD (`YUZA - 70 / 100 HP`).
- **Stabilization cleanup completed (2026-12-23):**
  - Removed unused leftover enemy-detection variables from `scripts/player.gd`.
  - Deleted unused duplicate scene `scene/toy_air_plane.tscn`.
  - Verified `charge_enabled` restored to default `true` in `scene/toy_airplane.tscn`.
  - Confirmed `DASH [K / RMB]` HUD label works in runtime.
- **Optional later polish (not blocking Stage 1):**
  - Check `blink_interval = 0.8` override in `scene/player.tscn` if faster invincibility blinking is desired later.

## 6. Verified collision setup (checked directly in `.tscn` files)
- `Player` body (`player.tscn`): default Layer 1 / Mask 1.
- `Player/AttackHitbox` (`player.tscn`): Layer 0 / Mask 4.
- `Player/PlayerHurtbox` (`player.tscn`): Layer 8 / Mask 0.
- `ToyAirPlane` body (`toy_airplane.tscn`): Layer 16 / default Mask 1.
- `ToyAirPlane/EnemyHurtbox` (`toy_airplane.tscn`): Layer 4 / Mask 0.
- `ToyAirPlane/DetectionArea` (`toy_airplane.tscn`): Layer 0 / Mask 8 (`monitorable = false`).
- `ToyAirPlane/EnemyAttackHitbox` (`toy_airplane.tscn`): Layer 0 / Mask 8 (`monitoring = false`, `monitorable = false`; uses manual `intersect_shape` query in `enemy_base.gd`).
- `TrainingDummy` (`training_dummy.tscn`): Layer 4 / Mask 0.
- `DamageTester` (`damage_tester.tscn`): Layer 0 / Mask 8.

## 7. Remaining risks & recommended next order of work
1. **Stage 1 Full 9-Room Blueprint Map (2026-12-23) — GENERATED, NEEDS `F6` VISUAL & WALKTHROUGH CHECK:**
   - Rebuilt `scene/stage_1_map.tscn` directly from `REUE_Stage1_TileMap_Blueprint_Lengkap.png` (rooms `A–I`, corridors `M01–M16`, secret paths `S01–S12`, 15 background houses across `B01–B12`, 14 strictly inset trees on `TreesLayer`).
   - Added paired `WarpPortal` (`1A↔1B`, `2A↔2B`, `3A↔3B`, `4A↔4B`) and wired all Stage 1 spawns, enemies, boss placeholder, and `ST2` exit portal in `scene/stage_1.tscn`.
   - Developer to inspect in Godot 2D Editor (`stage_1_map.tscn`) and test via `F6` (`stage_1.tscn`) to catch any visual offsets (e.g., background building placement or tree offsets) before further polish.
2. **Next recommended steps (after Stage 1 blueprint map passes walkthrough):**
   - Tweak any building/tree/portal visual offsets reported by developer.
   - Optionally lock `ST2` until `ToyAirPlaneBoss` in Room H is defeated, or proceed to Stage 2 (Hermit Crab / Monster Kelomang).
