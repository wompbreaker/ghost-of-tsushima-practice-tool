# Ghost of Tsushima: Dueling — Design Summary

Handoff from the claude.ai web session to Claude Code. Status: **milestones 1–2 written, never run or playtested** (no Godot available in the web session).

## 1. Concept
A single-player, Windows 10/11 **practice tool** for Ghost of Tsushima combat. No story or progression: a fixed arena, a fast restart loop, and timing feedback. It recreates the *mechanics and feel* only. Characters, models, audio and UI are original placeholders (the original's assets and Jin's likeness are not used). Fan project, not for commercial distribution; the title is a working name.

## 2. Requirements (from the user)
- Windows 10/11, single player, keyboard + mouse (rebindable; leave room for gamepad later)
- Configurable **difficulty** and **number of attackers** (1–8)
- Smooth animation, as close to the original feel as practical
- Simple stylized look now, room to restyle later
- One fixed arena
- All four enemy types from the start; standoffs are a core feature

## 3. Mechanics to implement
| System | Plan |
|---|---|
| Attacks | Light (3-hit combo) and heavy; input buffering; dodge-cancel from recovery |
| Stances | Stone / Water / Wind / Moon, each strong vs. one enemy type (swordsman / shield / spear / brute). Original rules apply (wrong stance is ineffective), and the player can switch manually mid-fight |
| Defense | Block (hold), perfect parry (guard raised just before impact), dodge with i-frames. Red-flash unblockable attacks must be dodged |
| Counters | Parry staggers the enemy and a hit on a staggered enemy kills; perfect dodge opens a double-damage counter window |
| Enemy AI | Circle, then take turns attacking via an **attack-token director** (1–3 attackers at once by difficulty) |
| Standoffs | As in the original: trigger at the start of an encounter, can win a multi-kill; selectable on/off |
| Lock-on / camera | Third-person over-the-shoulder, mouse look when free, auto-orbit when locked (as original) |
| Practice HUD | Counters (parries, dodges, blocks, hits taken/landed, kills), early/late/perfect feedback in ms, infinite health, slow-mo, instant reset |
| Session | Free sandbox with auto-respawn; optional wave mode later |

## 4. Decisions and rationale
- **Godot 4.3+ / GDScript** — free, exports a Windows .exe, project files are plain text so they can be authored without the editor. Unity rejected because it can't be compiled or tested in the web session.
- **Placeholder capsule humanoids**, with all visuals isolated in `humanoid.gd` so real models/AnimationTree can replace it without touching combat code.
- **All timing in `config.gd`** so feel can be tuned without code changes. Values are *estimates* (exact frame data unknown); difficulty sliders scale them.
- **Input Map actions only** (`controls.gd`), so rebinding and gamepad just add bindings.
- **Token director** so only a few enemies attack simultaneously, as in the original.
- **Standoffs at encounter start**, "as in the game"; **timing "as proposed"** (best-estimate ms, adjustable); **camera "as original"**; **stances "as original" + manual switching**.
- 120 Hz physics tick for tighter parry/dodge timing.

## 5. Current code state (`scripts/`)
| File | Role | State |
|---|---|---|
| `config.gd` (autoload `Config`) | Difficulty presets, parry/dodge/attack/enemy timings, toggles | Done |
| `controls.gd` (autoload `Controls`) | Registers default bindings at runtime, pause, `rebind()` | Done (no menu yet) |
| `humanoid.gd` | Procedural placeholder body + tweened sword poses, glow/flash | Done (placeholder) |
| `player.gd` | Movement, lock-on, light/heavy combo, block/parry, dodge, stagger, death, stats | Written, untested |
| `enemy.gd` | Swordsman only: approach/circle, token request, telegraph, strike, recover, parried-stagger | Written, untested |
| `camera_rig.gd` | Over-shoulder camera, mouse look, lock-on orbit | Written, untested |
| `hud.gd` | Health, stance label, stats, ms feedback, help text, pause text | Written, untested |
| `main.gd` | Arena + environment, spawn waves, token director, hotkeys, reset | Written, untested |

Hotkeys: F1 infinite HP, F2 slow-mo, F3 cycle difficulty, F4/F5 enemies −/+, R reset, Esc pause.

### Known gaps / likely first-run issues
- Never executed: expect parse/runtime errors (class_name registration needs one editor import pass first).
- **Stances are display-only**; they affect nothing yet.
- Only the swordsman exists; no shield, spear or brute.
- No standoff system, no menus, no rebinding UI, no sound, no real animation.
- Slow-mo uses `Engine.time_scale`, so timings and the HUD fade scale with it (intentional).
- Parry-window and dodge-window numbers are guesses and need playtest tuning.
- `Enemy.died` signal is connected, but `_on_enemy_died` also relies on group membership; verify kill counting when running.
- Player is a `CharacterBody3D` created in code; walls are a soft radius clamp, not collision.

## 6. Roadmap
1. ✅ Skeleton, arena, camera, movement, lock-on
2. ✅ Attacks, block, parry, dodge (written, needs verification)
3. ◐ Swordsman with telegraphs (basic version exists)
4. Stances + shield, spear, brute enemies
5. Multi-enemy director polish
6. Standoffs
7. Menus: difficulty, attacker count/mix, rebinding
8. Animation polish, effects, sound hooks

## 7. Open questions
1. After the first run: do you want fixes/tuning of M1–2 first, or straight on to M4?
2. Exact stance-vs-enemy rules and damage/stagger effects (what does a wrong stance do: no stagger, blocked, damage reduction?).
3. Wave mode: needed, and in what form?
4. Standoff details: single-enemy only, or multi-kill by enemy count? Required input timing window?
5. Enemy-type mix selector UI: per-type counts or a preset mix?
6. When to replace placeholders with a real rig/animations, and where models will come from.
7. Rebind menu scope (keyboard/mouse only for now; gamepad later).
