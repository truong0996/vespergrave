# Vespergrave — game project (Godot 4.7, GDScript)

Run every command from the repo root `F:\temp\my-stuff\vespergrave\`. `godot` = console build (see `investigate/08-tech-architecture.md` §1); in Git Bash use `godot.cmd`.

## Run the game
```
godot-editor game/project.godot          # open editor, press F5
godot --path game                        # run directly
godot --path game --fullscreen           # start fullscreen (in game: F11 / Alt+Enter / Settings; the choice is saved)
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
| `--screenshot=<path>` | viewport capture after N frames (= `--quit-after` when given, else 15); needs rendering → run under `xvfb-run` (see below) | works (`DebugTools`) |
| `--wax=<n>` `--flame=<n>` | start with that Wax / Flame (applied after the room starts; for UI screenshots) | works (`GameState.apply_debug_start_args`) |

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
godot --headless --path game -s res://addons/gut/gut_cmdln.gd -gselect=test_cmdline_args.gd -gexit   # one file (-gselect = file-name filter; -gtest= does NOT filter and runs everything)
python3 -m unittest discover -s game/tests/art && python3 -m unittest discover -s game/tests/audio   # Python tool tests
```
The full GUT run takes a few minutes; it is `--headless`, so no window ever opens.

## Audio assets (generated, deterministic)
```
python3 game/tools/audio/synth_sfx.py                # 36 SFX wavs + sfx_manifest.json   (autoload Sfx)
python3 game/tools/audio/synth_music.py [track...]   # title/hub/r1/boss loops (.ogg, needs ffmpeg, ~20 s each) + music_manifest.json   (autoload Music)
```
Music plays only in a real run (the `Music` autoload is silent under `--headless`; tests flip `Music.enabled`).

## Screenshots without a visible window (virtual display)
`--headless` does not render, so screenshots need a real renderer — but not a real screen. Run Godot under **Xvfb** (`sudo apt install xvfb`, one-off); nothing appears on your desktop and the output is pixel-identical (Mesa llvmpipe):
```
# game screenshot (command must START with xvfb-run; use absolute paths)
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path /abs/repo/game --resolution 1280x720 -- --room=r0_05 --grant=all --wax=3 --flame=80 --screenshot=/abs/out.png --quit-after=90
# every menu, EN + VI (tools/ui_shots.tscn), the Taper flame states (tools/flame_shots.tscn), enemy death melt (tools/death_shots.tscn)
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path /abs/repo/game --resolution 1280x720 res://tools/ui_shots.tscn -- --out=/abs/dir
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path /abs/repo/game --resolution 1280x720 res://tools/flame_shots.tscn -- --out=/abs/flame.png
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path /abs/repo/game --resolution 1280x720 res://tools/death_shots.tscn -- --out=/abs/death.png
```
- Never take screenshots with a plain `godot --path game ...` on a desktop session: it opens a window. Tests are always `--headless`.
- Menu/tool scenes run in the 640×360 logical viewport (`stretch=canvas_items`): lay out in logical units, not in output pixels.
- The first rendered frame of a scene is blank: a capture tool must wait a few `process_frame`s before reading the viewport.
- Run one Godot at a time while the full GUT suite is running (timing-based tests).
Tests live in `tests/unit/` and `tests/integration/`, files named `test_*.gd`, `extends GutTest`.

## Import HD art (D-071)
Raw Gemini images live in `<repo>/art-inbox/` (outside Godot). `game/assets/_src/hd/hd_art.json` maps them to poses,
animation strips, backgrounds and UI; the importer keys the #00FF00 background, slices pose sheets and writes
`assets/hd/{taper,enemies,bosses,backgrounds,ui}/` + `anims.json`. Review sheets: `assets/hd/review/` (`.gdignore`).
```
python3 game/tools/art/hd_import.py            # everything (~1 min)
python3 game/tools/art/hd_import.py taper ui   # only these sets
python3 game/tools/art/hd_tiles.py             # HD tile atlases (R0/R1) -> assets/hd/tiles + review mocks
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
