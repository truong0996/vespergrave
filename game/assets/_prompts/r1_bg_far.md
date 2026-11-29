# Asset Prompt: r1_bg_far

- **Model / Method:** procedural grayscale value study (`tools/art/legacy/bootstrap_region_art.py`, run once) -> `build_assets.py` gradient map (sidecar `_src/backgrounds/r1_bg_far.json`)
- **Date:** 2026-11-29
- **Target Size:** 640x360 (1 frame, horizontal seamless)
- **Type / Tags:** parallax_layer
- **Shape Motif (11 §3):** lancet spires, pointed roofs
- **Flame Faction Rule (11 §2):** unlit; no F/G ramps (R1 regional ramp, <=6 colors)
- **Golden Reference:** `investigate/golden-set.png` (M5 R1 layers)
- **Approved By:** User 2026-11-30 (Gate G3, D-069)

## Description
Far night sky (dithered N0->N2), pale crescent moon, distant necropolis skyline of pointed mausoleum roofs and lancet spires (opaque, seamless). Notes: opaque; moon S3-S5 is the room's cold key light.

## Source of truth
`game/assets/_src/backgrounds/r1_bg_far.png` (value study, edit in any pixel editor) + `r1_bg_far.json`. Output: `game/assets/backgrounds/r1_bg_far.png`.

## History
M5 Golden version (round arches) kept unchanged in `game/assets/_golden/` (`legacy/bootstrap_golden_set.py --parallax`, approved D-061). M6 redraw: pointed lancet arches (backlog), hand-drawn hatching.
