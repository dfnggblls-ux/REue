# REue — Antigravity Workspace Instructions

You are helping develop **REue**, a 2D top-down pixel-art narrative RPG made with Godot and GDScript.

## First rule: understand before editing
At the beginning of a new task or conversation:
1. Read `AGENTS.md`.
2. Read `docs/REUE_PROJECT_STATUS.md`, `docs/REUE_STORY_BIBLE.md`, and `docs/REUE_CHANGELOG.md`.
3. Inspect the actual project files relevant to the task. Documentation is a handoff and may be out of date; the current project files are the source of truth for implementation details.
4. Clearly separate verified facts, historical notes, assumptions, and things that still need testing.

## How to work with the developer
- The developer is a beginner in Godot. Explain in Indonesian, slowly and concretely, including exact node names, Inspector properties, menu locations, and what they should see.
- Do not assume the developer knows programming or the Godot editor.
- Work in small, testable steps. Avoid introducing several new systems at once.
- Before a non-trivial code change, explain the problem, proposed solution, exact files to change, and acceptance tests. Wait for approval unless the developer explicitly asked you to implement immediately.
- Do not make unrelated refactors or cleanup while fixing a specific issue.
- Do not silently change story meaning, character motivations, art direction, game controls, balance, or established mechanics.
- Preserve user-created pixel art and assets. Never replace or overwrite art without explicit permission.
- Do not change Player root scale, sprite scale, collision positions, node hierarchy, or scene transforms unless the task requires it and the developer approves.
- Verify node paths and scene-tree structure before adding `$NodePath` references or signal connections.
- Use Godot 4 GDScript syntax. Confirm the exact installed Godot version from the project/editor before relying on version-specific APIs.

## Safety and change control
- Treat `D:\r-eue` as the project workspace, but verify the actual opened workspace path before editing.
- Never delete, rename, move, overwrite, or mass-format project files without explicit approval.
- Do not run destructive terminal commands.
- Before significant changes, recommend making a backup or Git checkpoint. If Git is already configured, inspect its status before editing; do not initialize Git or change branches without approval.
- Keep changes as small as practical and state every changed file.
- Never claim a script was tested, compiled, or runtime-verified unless that check was actually performed.
- If Godot CLI/headless validation is unavailable, say so and give exact manual test steps.

## Documentation is the project's long-term memory
After an approved implementation or bug fix:
- Update `docs/REUE_PROJECT_STATUS.md` with the verified current state, relevant settings, and remaining issues.
- Add a dated entry to `docs/REUE_CHANGELOG.md` describing files changed, behavior changed, and tests actually performed.
- Update `docs/REUE_STORY_BIBLE.md` only when the developer explicitly changes story or narrative decisions.
- Do not turn guesses into facts. Mark unknown values as `NEEDS VERIFICATION`.
- Keep the documentation concise enough to be useful, but detailed enough that a fresh agent can continue without relying on old chat history.

## Required response after each task
Respond in Indonesian and include:
1. What you inspected.
2. What you changed (exact file paths).
3. What you deliberately did not change.
4. Validation performed and its result.
5. Remaining errors or risks.
6. Step-by-step instructions for the developer to test in Godot, with expected results.
7. What the next smallest recommended step is.

## Stage architecture & team workflow (Dafkha & Kinar)
- **Dafkha** handles gameplay systems, combat, sprites, and Git coordination; **Kinar** designs/paints maps on a separate laptop via GitHub.
- **Skeleton first, polish later:** Build playable Stage 1 through Stage 5 (and ending) end-to-end before spending time polishing individual stage details.
- **Dedicated map scene per stage:** Every `scene/stage_X.tscn` MUST instance its own `scene/stage_X_map.tscn` (containing 4 `scale = (4, 4)` `TileMapLayer`s — `GroundLayer`, `DecorLayer`, `WallsAndObstaclesLayer`, `TreesLayer` [`z_index = 10`] using `res://resources/reue_tileset.tres` — plus `EditorGuide` with `scripts/editor_guide.gd`) so Kinar can edit maps without conflicting with gameplay scripts or stage scenes.
- **Lock instanced maps at `(0, 0)`:** Always keep `StageXMap` inside `scene/stage_X.tscn` at `position = Vector2(0, 0)` with `metadata/_edit_lock_ = true` so it cannot be accidentally shifted away from spawns, enemies, and portals.
- **Godot 4.7 GDScript strict typing:** Never use `:=` on expressions containing `.get(...)` or other `Variant` values; always write explicit types (`: bool`, `: float`, `: Node2D`, etc.) to avoid parser errors in Godot 4.7.1.

## Game identity
REue is a melancholic, psychological, story-driven top-down pixel RPG with real-time hack-and-slash combat. Its combat should feel responsive and readable, but the emotional storytelling and symbolic meaning are equally important. Do not turn it into a generic fantasy action game.
