# Vespergrave AI Art Prompt Preamble & Hybrid Tool Workflow

## 1. Selected Image-Generation Workflow (Q20 — D-021 [CHỐT])

- **Strategy:** **Hybrid, free-first** (no paid external generators such as PixelLab without Gate G5 approval).
- **Small assets (`<= 32x32` — tiles, icons, bitmap font glyphs, small props, VFX, animation inbetweens):** authored directly in text as `.pxt` (`game/assets/_src/` or `_golden/`) and rendered with `game/tools/art/pxt2png.py`.
- **Large / complex assets (key poses, large/elite enemies, bosses, `640x360` parallax value studies):** generated with the built-in agent `image-generator` (or procedural grayscale value studies), then post-processed through `png2pxt.py` / `gradient_map.py` -> `validate_art.py` -> `contact_sheet.py`.
- **Golden set reference:** once approved at Gate G3, attach `investigate/golden-set.png` as style reference for all M6+ asset generation; never re-generate approved assets.

---

## 2. Fixed Style Preamble (prepend verbatim to every image prompt — 12 §6)

> Side-view 2D pixel art sprite for a gothic metroidvania. Strict orthographic side view. Limited palette (cold blue-grey stone, ivory wax, warm orange candle flame as the only saturated color, desaturated violet for corruption). Large dark shapes, woodcut-engraving horizontal hatching in deep shadows (backgrounds only). Single pixel scale, no anti-aliasing, no soft glow, no gradients, no text. Transparent background.

---

## 3. Prompt Record Template (`game/assets/_prompts/<asset>.md`)

```markdown
# Asset Prompt: <asset_name>

- **Model / Method:** <image-generator / pxt / procedural>
- **Date:** YYYY-MM-DD
- **Target Size:** <WxH> (<frames> frame(s))
- **Type / Tags:** <character|enemy|tile|prop|boss|parallax_layer|icon|font>, <comma tags>
- **Shape Motif (11 §3):** <drip | lancet | bell | eroded gloam>
- **Flame Faction Rule (11 §2):** <Ramp F warm orange (friendly) | Ramp G violet (enemy/gloam, NO Ramp F) | unlit/inert>
- **Golden Reference:** <none (establishing golden set) | investigate/golden-set.png>
- **Approved By:** <pending G3 | User YYYY-MM-DD>

## Prompt
<Fixed Style Preamble above>

<Asset-specific description: silhouette, pose, proportions, lighting from top-front, selective N0 outline.>

## Post-process & Validation Commands
```bash
python3 game/tools/art/png2pxt.py <raw.png> -o <out.pxt> --width <W> --height <H> --tags <tags> --lint --out-png <out.png>
python3 game/tools/art/validate_art.py <out.pxt> <out.png> --require-source
```
```

---

## 4. Standard Pipeline Commands

- **`.pxt` -> PNG strip / 3x3 tiling check:**
  ```bash
  python3 game/tools/art/build_assets.py          # render every game/assets/_src/**/*.pxt -> PNG (validates first)
  python3 game/tools/art/build_assets.py --check  # fail if any PNG is stale vs its .pxt
  python3 game/tools/art/pxt2png.py <asset.pxt> -o <asset.png>
  python3 game/tools/art/pxt2png.py <tile.pxt> --tiling --scale 2 -o <tile_3x3.png>
  ```
- **Generated PNG -> Vesper 32 `.pxt` + quantized PNG (OKLab, no dither):**
  ```bash
  python3 game/tools/art/png2pxt.py <raw.png> -o <asset.pxt> --width <W> --height <H> --frames <N> --tags <tags> --lint --out-png <asset.png>
  ```
- **Grayscale value study -> regional parallax layer (woodcut hatching <= 20%):**
  ```bash
  python3 game/tools/art/gradient_map.py <study.png> -o <bg_layer.png> --region r1 --dither bayer4 --hatch
  ```
- **Validate all assets against Vesper 32 & 12 §5:**
  ```bash
  python3 game/tools/art/validate_art.py game/assets/_golden   # --require-source is on by default
  ```
- **Build 1x / 4x + silhouette contact sheet:**
  ```bash
  python3 game/tools/art/contact_sheet.py <inputs...> -o <sheet.png> --scales 1,4 --silhouette
  ```
