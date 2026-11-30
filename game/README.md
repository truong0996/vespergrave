# Vespergrave — game project (Godot 4.7, GDScript)

Run every command from the repo root `F:\temp\my-stuff\vespergrave\`. `godot` = console build (see `investigate/08-tech-architecture.md` §1); in Git Bash use `godot.cmd`.

## Run the game
```
godot-editor game/project.godot          # open editor, press F5
godot --path game                        # run directly
godot --headless --path game --quit      # smoke test: project loads without errors
```

## Command-line hooks (debug builds only, args after `--`; 08 §7)
```
godot --path game -- --room=r1_05 --door=L --grant=all --god
godot --path game -- --input-script=res://tests/scripts/x.json --screenshot=user://shot.png --quit-after=180
```
| Flag | Meaning | Status |
|---|---|---|
| `--room=<id>` `--door=<L/R/U/D>` | start in a room / at a door | parsed (`DebugTools`); applied once `RoomManager` exists |
| `--grant=all` / `--grant=dash,glide` | grant abilities (ids in `src/player/ability.gd`) | works (`GameState`); F4 in-game toggles all |
| `--god` | invincible | works (`Player.take_damage`) |
| `--quit-after=<n>` | quit after n physics frames | works |
| `--input-script=<path>` | scripted input (JSON, format in `src/input/input_script.gd`; sample `tests/scripts/walk_right.json`) | works (`InputManager`) |
| `--pixel-art` | use the old M6 pixel strips/backgrounds instead of the HD art (D-071) | works (`ArtMode`) |
| `--screenshot=<path>` | viewport capture after N frames | parsed; not implemented yet |

## Debug keys (debug builds only; 08 §7)
| Key | Does |
|---|---|
| F1 | overlay: player state/pos/velocity/wax/flame/obol/room/abilities + outlines of player body/hurtbox/slash, hazards, doors, enemy hitboxes |
| F2 | toggle god mode |
| F3 | teleport menu (pauses): Up/Down + Enter, or double click, picks a room spawn / door; Esc or F3 closes |
| F4 | grant all abilities / take them all away |
| F5 | +1000 Obol, full Flame (99) |
| F7 | reset persistent flags and session kills for the current room, then reload it |
| F9 | tuning panel (pauses): live-edit Player/Combat/Camera/Room tuning numbers; per-resource **Save** writes the `.tres`, **Revert** reloads it; Esc or F9 closes |

Code in `src/debug/`; keys are handled by `src/autoload/debug_tools.gd`.

Parsing lives in `src/tools/cmdline_args.gd`; `src/autoload/debug_tools.gd` stores the result.

## Run tests (GUT 9.7.1, headless)
```
godot --headless --path game --import                                  # once after adding class_name scripts / addons
godot --headless --path game -s res://addons/gut/gut_cmdln.gd -gexit   # all tests (config: game/.gutconfig.json)
godot --headless --path game -s res://addons/gut/gut_cmdln.gd -gtest=res://tests/unit/test_cmdline_args.gd -gexit   # one file
```
Tests live in `tests/unit/` and `tests/integration/`, files named `test_*.gd`, `extends GutTest`.

## Import HD art (D-071)
Raw Gemini images live in `<repo>/art-inbox/` (outside Godot). `game/assets/_src/hd/hd_art.json` maps them to poses,
animation strips, backgrounds and UI; the importer keys the #00FF00 background, slices pose sheets and writes
`assets/hd/{taper,enemies,bosses,backgrounds,ui}/` + `anims.json`. Review sheets: `assets/hd/review/` (`.gdignore`).
```
python3 game/tools/art/hd_import.py            # everything (~1 min)
python3 game/tools/art/hd_import.py taper ui   # only these sets
godot --headless --path game --import          # then re-import
```

## Run the ASCII room importer
```
godot --headless --path game -s res://src/tools/ascii_room_importer.gd -- [src_dir] [out_root]
```
Defaults: `src_dir=res://rooms/ascii` (recursive, `*.txt`), `out_root=res://rooms` -> writes `<out_root>/<region>/<room_id>.tscn`. Exit code 1 if a source is invalid (errors name file + row/col).
Re-import replaces only the `Generated` child + Room header props; nodes added by hand beside `Generated` are kept. Format: 08 §6. Tileset: `assets/tilesets/graybox.tres` (auto-created, placeholder until M5/M6).

## Conventions
- Static typing is mandatory; untyped declarations are **errors** (`debug/gdscript/warnings/untyped_declaration`). Addons are excluded.
- Tuning numbers live in `data/` resources, not in logic. Code in English; player-facing text via string table.
- After adding a `class_name` script, run the `--import` command above, otherwise headless runs may not see the new class.
