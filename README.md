# Ghost of Tsushima: Dueling (practice tool)

Single-player combat trainer for Windows, built with Godot 4. Original placeholder
characters and arena; mechanics-only homage. Fan project, not for commercial use.

## Run it
1. Download **Godot 4.3 or newer** (standard build, not .NET) from godotengine.org. No install needed, just unzip.
2. Start Godot -> **Import** -> select `project.godot` in this folder -> **Import & Edit**.
3. Wait for the first import to finish (it registers the class names), then press **F5**.
4. If you see errors in the bottom "Output"/"Debugger" panel, copy them to me.

## Export a Windows .exe
1. Editor menu **Editor -> Manage Export Templates -> Download and Install**.
2. **Project -> Export -> Add... -> Windows Desktop**.
3. Click **Export Project**, name it `GhostOfTsushimaDueling.exe`. Keep the .exe and .pck together.

## Controls (defaults, rebinding menu comes in milestone 7)
| Action | Key |
|---|---|
| Move / camera | WASD / mouse |
| Light / heavy attack | LMB / RMB |
| Block (hold), parry = raise just before impact | Shift |
| Dodge (toward move direction, or backstep) | Space |
| Lock-on / switch target | Tab or MMB / E |
| Stance 1-4 | 1 2 3 4 (display only for now) |
| Reset | R |
| Pause (frees the mouse) | Esc |
| Infinite HP / slow-mo / difficulty / enemies -/+ | F1 / F2 / F3 / F4, F5 |

## Tuning
All timing windows and difficulty presets are in `scripts/config.gd`.
