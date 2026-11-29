# Asset Prompt: r1_bg_near

- **Model / Method:** procedural grayscale value study (`tools/art/legacy/bootstrap_region_art.py`, run once) -> `build_assets.py` gradient map (sidecar `_src/backgrounds/r1_bg_near.json`)
- **Date:** 2026-11-29
- **Target Size:** 640x360 (1 frame, horizontal seamless)
- **Type / Tags:** parallax_layer
- **Shape Motif (11 §3):** pointed headstones, spear pickets
- **Flame Faction Rule (11 §2):** unlit; no F/G ramps (R1 regional ramp, <=6 colors)
- **Golden Reference:** `investigate/golden-set.png` (M5 R1 layers)
- **Approved By:** User 2026-11-30 (Gate G3, D-069)

## Description
Iron picket fence, tilted pointed headstones, dead cypress trunks with broken limbs; darkest layer, transparent upper half. Notes: silhouette N0/N1 only, a few N2 bevels.

## Source of truth
`game/assets/_src/backgrounds/r1_bg_near.png` (value study, edit in any pixel editor) + `r1_bg_near.json`. Output: `game/assets/backgrounds/r1_bg_near.png`.

## History
M5 Golden version (round arches) kept unchanged in `game/assets/_golden/` (`legacy/bootstrap_golden_set.py --parallax`, approved D-061). M6 redraw: pointed lancet arches (backlog), hand-drawn hatching.
