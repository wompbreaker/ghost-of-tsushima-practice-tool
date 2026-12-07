# Ghost of Tsushima: Dueling

Single-player Windows combat **practice tool** inspired by Ghost of Tsushima's duels. Godot 4.3+ (GDScript), keyboard + mouse, one fixed arena. Original placeholder art only: never add Sucker Punch assets, names of characters, or audio. Fan project, non-commercial. Full background: `docs/DESIGN_SUMMARY.md`.

## Status
Milestones 1–2 are written but **have never been run**. First job in a new session: open in Godot (or run `godot --headless --path . --quit` if the binary is available), fix parse/runtime errors, then playtest.

## Layout
- `project.godot` — autoloads `Config` and `Controls`; main scene `scenes/main.tscn`; 120 Hz physics.
- `scripts/config.gd` — **all timing windows and difficulty presets.** Tune feel here, not in combat code.
- `scripts/controls.gd` — registers Input Map actions in code; `rebind()`; pause.
- `scripts/humanoid.gd` — placeholder visuals. Combat code may only call its `pose_*`, `windup_*`, `strike_*`, `flash`, `set_glow`, `die_anim` functions, so it can be swapped for a real model.
- `scripts/player.gd`, `enemy.gd` — state machines. `main.gd` builds the arena (all in code) and is the attack-token director. `camera_rig.gd`, `hud.gd` (HUD is built in code).

## Conventions
- GDScript, **tabs** for indentation, static typing where practical, `class_name` for shared types.
- Gameplay reads **Input Map actions only** (never raw keys) so rebinding and gamepad work.
- Do not hard-code timings or damage in gameplay scripts; add them to `Config`.
- Keep visuals separated from logic; enemies and player talk to their `Humanoid` rig only through its pose API.
- Enemies attack only after `request_attack_token()` succeeds; always release the token on stagger, death or finish.
- Prefer simple scenes built in code unless a `.tscn` is needed; keep `.tscn`/`.tres` files small and text-diffable.

## Domain rules (match the original game)
- Perfect parry = block raised within `Config.parry_window()` before impact; staggers the enemy, next hit kills it.
- Perfect dodge = dodge within `Config.dodge_iframes()` of impact; opens a double-damage counter window.
- Unblockable (red glow) attacks cannot be parried or blocked; they must be dodged.
- Stances: Stone vs swordsman, Water vs shield, Wind vs spear, Moon vs brute. Manual switching mid-fight. (Not implemented yet.)
- Standoffs trigger at encounter start, selectable on/off. (Not implemented yet.)

## Workflow
- Run: Godot editor F5, or `godot --path .`. Always re-import after adding a new `class_name` script.
- Export: Project > Export > Windows Desktop (needs export templates).
- Verify changes by running the game; there is no automated test suite yet. If adding logic-heavy code (timing windows, director), consider GUT tests.
- Work in small milestones (see roadmap in `docs/DESIGN_SUMMARY.md`) and report timing values you change.
- Don't commit export output or `.godot/`.

## Next up
Milestone 4: make stances functional; add shield, spear and brute enemies. Then standoffs (6) and menus with rebinding (7).
