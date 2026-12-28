# REue — Project Status / Technical Handoff

**Last audited:** 2026-12-23 (read-only static file audit; Godot runtime not executed in this audit)  
**Workspace verified:** `D:\r-eue`  
**Engine / Project config verified:** `project.godot` uses `config_version=5`, `config/features=PackedStringArray("4.7", "Forward Plus")`, `rendering_device/driver.windows="d3d12"`, `textures/canvas_textures/default_texture_filter=0` (Nearest). `.godot/editor/project_metadata.cfg` records editor executable `Godot_v4.7.1-stable_win64.exe`.  
**Git status (verified 2026-12-23):** `.git` repository exists on branch `main` (1 commit `4704271`). `project.godot` is modified; `AGENTS.md`, `docs/`, `scene/`, `scripts/`, and newer assets are currently untracked. Make a backup or Git checkpoint before significant edits.

## 1. Project overview
- Name: REue (`config/name="REue"` in `project.godot`)
- Main scene (`project.godot` line 14): `res://scene/title_screen.tscn` (updated 2026-12-28 — melancholic Title Screen [`Mulai`, `Pilih Stage`, `Keluar`] → `res://scene/intro_cutscene.tscn` → `stage_1.tscn` .. `stage_5.tscn` → `ending_sequence.tscn`; `main.tscn` kept as combat test sandbox)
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

Scripts (`scripts/` — 29 `.gd` files):
- `boss_projectile.gd` (Stage 2 Hermit Crab Boss eye-orb projectile)
- `bottle_projectile.gd` (added 2026-12-28 — Stage 3 Giant Hand Boss & Stage 5 Father Boss spinning/shattering bottle projectile)
- `camera.gd` (`uid://dayerctnrp3s8`)
- `chaos_overlay.gd` (added 2026-12-28 — Stage 4 psycho crimson heartbeat pulse, edge vignette, and subtle static glitch overlay)
- `damage_popup.gd` (`uid://lwrve5b26ofu`)
- `damage_tester.gd` (`uid://bfdx4bcu87wx1`)
- `editor_guide.gd` (auto-hides map editor reference labels when running the game)
- `ending_sequence.gd` (added 2026-12-28 — 5-beat playable ending sequence: Glowing Door → Father's Bedroom Recap → Adult Yuza Waking Numb → Knife on Drawer → Open Light Ending → `REue` title + Replay Stage 1, with `slide_textures` Inspector slots for future pixel-art cutscenes)
- `enemy_base.gd` (`uid://ck0hrt03vs3l`) — directional animations, pixel ground shadow, and `enemy_defeated` signal
- `enemy_hurtbox.gd` (`uid://dckjhm7yry0qw`)
- `father_boss.gd` (added 2026-12-28 — Stage 5 Final Boss AI: `520 HP`, 2 phases, `HEAVY_CLEAVE`, `RAGE_CHARGE`, `SHATTER_RING`, `VoiceSFXPlayer` audio slot, Boss HUD)
- `giant_hand_boss.gd` (added 2026-12-28 — Stage 3 Giant Hand Boss AI: Bottle Throw, Palm Slap Sweep, Fist Crush Combo + distorted noise ripples & audio slot + Boss HUD)
- `hermit_crab_boss.gd` (Stage 2 Giant Hermit Crab Boss AI)
- `hitstop_manager.gd` (`uid://dcrpa5edjayv6`)
- `intro_cutscene.gd` (added 2026-12-28 — autonomous top-down pixel RPG Intro Cutscene: Yuza walks home at dusk, opens door, enters rented room, gets in bed, lights dim into sleep → `REue` title → `stage_1.tscn`, skippable with `Esc` / `Space`)
- `isolated_child_npc.gd` (Stage 1 silent child NPC)
- `mother_figure.gd` (added 2026-12-28 — Stage 4 silent non-fighting Mother figure; triggers chaos on proximity/hit, takes damage without fighting back, unlocks Stage 5 exit upon death)
- `player.gd` (`uid://43cnlf43tu5f`) — includes Dash-Cancel, pixel ground shadow, and `cutscene_mode` hook (`set_cutscene_mode`, `set_cutscene_pose`)
- `player_hurtbox.gd` (`uid://dyrimeyahmve`)
- `stage_1.gd` (Stage 1 camera limits & ambience)
- `stage_2.gd` (Stage 2 corridor camera limits, ambience, boss-locked exit)
- `stage_3.gd` (added 2026-12-28 — Stage 3 home camera limits, ambience, boss-locked exit)
- `stage_4.gd` (added 2026-12-28 — Stage 4 Calm → Psycho Heartbeat Chaos [accelerating lub-dub pulse, camera zoom throb, crimson modulate] → Cold Silence Aftermath & Mother-locked exit)
- `stage_5.gd` (added 2026-12-28 — Stage 5 Father Final Boss camera limits, Phase 2 mood shift, boss music/aftermath audio slots, and Boss-locked Glowing Door with light beam)
- `stage_portal.gd` (reusable stage exit portal with black fade)
- `story_cutscene_overlay.gd` (added 2026-12-28 — reusable post-boss image + text slide cutscene overlay with Inspector `Slide Images` & `Slide Texts` slots, locks player during playback, and unlocks exit portal upon completion)
- `title_screen.gd` (added 2026-12-28 — melancholic Title Screen with glowing ajar doorway + floating dust motes, `Mulai`, toggleable `Pilih Stage` menu, `Keluar`, controls bar, custom artwork slot, and music/SFX slots)
- `training_dummy.gd` (`uid://cypddqmp41mbw`)
- `warp_portal.gd` (paired intra-stage teleport portal)
- **Verified absent:** No `PlayerStats.gd` or `player_stats.gd` exists anywhere in `D:\r-eue`.

Scenes (`scene/` — 30 `.tscn` files):
- `boss_projectile.tscn`
- `bottle_projectile.tscn` (added 2026-12-28)
- `damage_popup.tscn` (`uid://c3f3kgu3ooiad`)
- `damage_tester.tscn` (`uid://cf44ws8xgirtp`)
- `ending_sequence.tscn` (added 2026-12-28 — full 5-beat open ending sequence + Replay to `stage_1.tscn`)
- `father_boss.tscn` (added 2026-12-28 — Stage 5 Final Boss: Father)
- `giant_hand_boss.tscn` (added 2026-12-28 — Stage 3 Giant Hand Boss)
- `hermit_crab_boss.tscn` (Stage 2 Giant Hermit Crab Boss)
- `intro_cutscene.tscn` + `intro_map.tscn` (added 2026-12-28 — autonomous top-down Intro Cutscene + dedicated Kinar map scene locked at `(0,0)` → auto-transitions into `stage_1.tscn`)
- `isolated_child_npc.tscn`
- `main.tscn` (`uid://bb2les2yvudxo`) — combat test sandbox (no longer `run/main_scene`)
- `mother_figure.tscn` (added 2026-12-28 — Stage 4 non-fighting Mother figure)
- `player.tscn` (`uid://vm30xv1h74cv`)
- `stage_1.tscn` + `stage_1_map.tscn` (9-room Stage 1 blueprint map, locked at `(0,0)`; `ExitPortal` → `stage_2.tscn`)
- `stage_2.tscn` + `stage_2_map.tscn` (Stage 2 corridor map scene for Kinar, locked at `(0,0)`; `ExitPortal` → `stage_3.tscn`)
- `stage_3.tscn` + `stage_3_map.tscn` (Stage 3 messy childhood home arena + `GiantHandBoss` + map scene for Kinar locked at `(0,0)`; `ExitPortal` → `stage_4.tscn`)
- `stage_4.tscn` + `stage_4_map.tscn` (Stage 4 calm sanctuary → psycho heartbeat chaos + non-fighting `MotherFigure` + map scene for Kinar locked at `(0,0)`; `ExitPortal` → `stage_5.tscn`)
- `stage_5.tscn` + `stage_5_map.tscn` (Stage 5 final confrontation hall + `FatherBoss` + map scene for Kinar locked at `(0,0)`; `GlowingDoorPortal` → `ending_sequence.tscn`)
- `stage_portal.tscn`
- `story_cutscene_overlay.tscn` (added 2026-12-28 — reusable post-boss image + text cutscene overlay instanced as `PostBossCutscene` in `stage_1.tscn`–`stage_5.tscn`)
- `title_screen.tscn` (added 2026-12-28 — current `run/main_scene`; Menu Judul `REue` leading into `intro_cutscene.tscn`)
- `toy_airplane.tscn` (`uid://duimixmtx4ya4`)
- `training_dummy.tscn` (`uid://0dobki1gsmqw`)
- `warp_portal.tscn`

Assets (`assets/`):
- `assets/audio/` (6 audio files)
- `assets/backsound/` (empty)
- `assets/image/enemy/` (`attackenemy.png`, `enemyidle.png`, `runningenemy.png` [all `192×96`, 6×3 grid of `32×32` frames, wired into `toy_airplane.tscn` on 2026-12-28], plus `Skeleton.png`, `Slime_Green.png`)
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
  - Dash: `dash_speed = 750.0`, `dash_duration = 0.18`, `dash_cooldown = 0.5`, `dash_invincibility = true`, afterimages enabled, **Dash-Cancel enabled** (2026-12-28 — player can cancel attack animations and finisher recovery immediately with `dash` when off cooldown; `AttackHitbox` is deactivated cleanly on cancel; hitstun & knockback remain non-cancellable).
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
- **Current Strategy (confirmed 2026-12-28 & codified in `AGENTS.md` via `/learn`):** Build all 5 stages + ending end-to-end first (each with its own dedicated `stage_X_map.tscn` locked at `(0,0)` for Kinar), then polish visuals, sprites, audio, UI, and intro/title menu together.
1. **FULL PLAYABLE GAME FLOW (`Title Screen → Intro Cutscene → Stage 1 → Stage 2 → Stage 3 → Stage 4 → Stage 5 → Ending`) — IMPLEMENTED (2026-12-28), NEEDS FULL `F5` PLAYTEST:**
   - `run/main_scene` in `project.godot` now boots into `res://scene/title_screen.tscn` (`Mulai` → `intro_cutscene.tscn` → `stage_1.tscn`, plus `Pilih Stage` overlay for fast playtesting and `Keluar`).
   - Every playable area (`intro_map`, `stage_1_map`–`stage_5_map`) has its own locked map scene for Kinar.
2. **Next recommended phase (Polish & Asset Integration — after full `F5` playtest):**
   - Optional Pause Menu (`Esc`) during Stages 1–5 + "Kembali ke Menu" button on Ending screen.
   - Balance/feel tuning across Stages 1–5 based on developer playtest.
   - Integrate Kinar's painted maps across `intro_map.tscn` and `stage_1_map.tscn`–`stage_5_map.tscn`, Dafkha's custom boss/NPC/Mother/Father sprites, and audio/ambience/SFX.
