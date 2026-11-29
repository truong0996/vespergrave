# Asset Prompt: r0_bg_near

- **Model / Method:** procedural grayscale value study (`tools/art/legacy/bootstrap_region_art.py`, run once) -> `build_assets.py` gradient map (sidecar `_src/backgrounds/r0_bg_near.json`)
- **Date:** 2026-11-29
- **Target Size:** 640x360 (1 frame, horizontal seamless)
- **Type / Tags:** parallax_layer
- **Shape Motif (11 §3):** headstones, railing
- **Flame Faction Rule (11 §2):** unlit; no F/G ramps (R0 regional ramp, <=6 colors)
- **Golden Reference:** `investigate/golden-set.png` (M5 R1 layers)
- **Approved By:** User 2026-11-30 (Gate G3, D-069)

## Description
Leaning headstones and broken railing stubs drowned in low ground fog (ordered alpha dither, never solid). Notes: fog = Bayer 4x4 alpha mask, S0.

## Source of truth
`game/assets/_src/backgrounds/r0_bg_near.png` (value study, edit in any pixel editor) + `r0_bg_near.json`. Output: `game/assets/backgrounds/r0_bg_near.png`.
