# Asset Prompt: r1_bg_mid

- **Model / Method:** procedural grayscale value study (`tools/art/legacy/bootstrap_region_art.py`, run once) -> `build_assets.py` gradient map (sidecar `_src/backgrounds/r1_bg_mid.json`)
- **Date:** 2026-11-29
- **Target Size:** 640x360 (1 frame, horizontal seamless)
- **Type / Tags:** parallax_layer
- **Shape Motif (11 §3):** lancet (pointed) arches, weeping statues
- **Flame Faction Rule (11 §2):** unlit; no F/G ramps (R1 regional ramp, <=6 colors)
- **Golden Reference:** `investigate/golden-set.png` (M5 R1 layers)
- **Approved By:** User 2026-11-30 (Gate G3, D-069)

## Description
Lancet colonnade in 128 px bays with sub-arched tracery, buttressed piers, hooded weeping statues, graveyard wall; transparent openings show the far layer. Notes: woodcut hatching in pier shadows.

## Source of truth
`game/assets/_src/backgrounds/r1_bg_mid.png` (value study, edit in any pixel editor) + `r1_bg_mid.json`. Output: `game/assets/backgrounds/r1_bg_mid.png`.

## History
M5 Golden version (round arches) kept unchanged in `game/assets/_golden/` (`legacy/bootstrap_golden_set.py --parallax`, approved D-061). M6 redraw: pointed lancet arches (backlog), hand-drawn hatching.
