# Vespergrave (working title)

A 2D **metroidvania** with side-scrolling, **soulslike-lite** combat in a gothic dark-fantasy setting. Built with **Godot 4.7 (GDScript)**.

You are **Taper**, a small candle poured from the last clean wax of **Vespergrave**, a city where the dead are kept as vigil candles. The Dawn Bell has been shattered, the night watch never ends, and **the Gloam** (grief that was never let go) is devouring the city. Travel through rain-soaked graveyards, ossuaries, chandleries, a flooded cathedral and a bell tower to recover the 4 Bell Shards.

## Design highlights
- **Wax / Flame / Soul** are the core resources. Flame powers spells and your vision in dark areas. Healing uses Soul: hold the heal key for 2 s, and every 33 Soul converts into +1 Wax.
- **Parry** is a well-timed slash. There is no dedicated parry button.
- **Death** costs you Obol. Touch your Remnant to get it back.
- Planned length is 12–15 hours across 11 regions. The current vertical slice covers R0 Lychgate and R1 Weeping Necropolis (28 rooms, 5 enemy types, 3 bosses).

## Status
Currently in **M6 — Slice art & audio**; M0–M5.5 are done. The game is playable: 28 rooms, combat, 4 NPCs, Sigils, a map, menus, SFX, procedural music and AI-generated HD art. See [`investigate/sessions/`](investigate/sessions/) and [`investigate/09-roadmap-backlog.md`](investigate/09-roadmap-backlog.md) for details and next steps.

## Running the game
Requires **Godot 4.7.x** (the `godot` command). Run from the repo root:

```bash
godot-editor game/project.godot     # open the editor, press F5
godot --path game                   # run directly
godot --path game -- --room=r1_05 --grant=all --god   # jump straight into a room (debug)
```

Run the tests (GUT, headless) and the Python tool tests:

```bash
godot --headless --path game --import
godot --headless --path game -s res://addons/gut/gut_cmdln.gd -gexit
python3 -m unittest discover -s game/tests/art && python3 -m unittest discover -s game/tests/audio
```

For command-line flags, debug keys, headless screenshots with `xvfb-run` and the HD art import pipeline, see [`game/README.md`](game/README.md).

## Repository layout
| Directory | Contents |
|---|---|
| `game/` | The Godot project: `src/` (code), `data/` (tuning `.tres`), `rooms/`, `assets/`, `tests/`, `tools/` |
| `investigate/` | Design docs (in Vietnamese): vision, mechanics, map, enemies/bosses, art bible, architecture, roadmap, decision log, session log |
| `art-inbox/` | Raw generated images and image prompts, kept outside Godot and imported via `game/tools/art/hd_import.py` |

The entry point to the design docs is [`investigate/README.md`](investigate/README.md). All locked-in decisions are in [`investigate/decision-log.md`](investigate/decision-log.md).

## Originality
The game draws on the *genre* of Hollow Knight, Dark Souls, Blasphemous, Ori and similar titles, but does not reuse any names, characters, story, art, music or level layouts from existing games.

## Working with AI agents
The project is developed together with AI agents in small tasks. Agents must read [`AGENTS.md`](AGENTS.md) and [`investigate/WORKFLOW.md`](investigate/WORKFLOW.md) before starting.

## Contributing (2 people)
`main` is protected: every change goes through a pull request, CI (`python-tests` + `godot-tests`) must pass, and the branch must be up to date with `main`.
- One task = one branch (`<github-login>/<slug>`) = one PR, squash-merged. Open a **draft PR** when you start a task so the other person can see it is taken.
- Each session writes its own log file in `investigate/sessions/`; new decisions go at the end of `investigate/decision-log.md` (CI rejects duplicate `D-xxx` IDs).
- PRs labelled `design` (new mechanics, changes to locked decisions) need the other person's approval before merging.

Full rules: [`investigate/WORKFLOW.md`](investigate/WORKFLOW.md) §3, §4, §8.
