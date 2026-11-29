# Vespergrave Asset Provenance & AI Disclosure Log

Per `investigate/12-ai-art-pipeline.md` §9, every visual/audio asset shipped in `game/assets/` is tracked here for provenance, reproducibility, and Steam AI-content disclosure.

- **Moodboard policy:** reference images in `investigate/moodboard/` are inspiration only and are **never** passed as `img2img` inputs.
- **Tooling policy (Q20 / D-021):** hybrid free-first (`.pxt` text sprites + built-in `image-generator` / procedural value studies + `game/tools/art/` quantization & validation).

| Asset | Path | Method (`.pxt` / `image-gen` / `procedural`) | Prompt / Source | Approved (Date) |
|---|---|---|---|---|
| Vesper 32 Master Palette | `game/assets/palette/vesper32.json` | authored spec (`11 §4`, `12 §3`) | `investigate/11-visual-design-language.md` | User 2026-11-29 |
| Taper (`taper_idle`, `taper_run`, `taper_attack_side`, `taper_flame`) | `game/assets/_golden/taper_*.png` | `.pxt` (`build_golden_set.py`) | `game/assets/_src/golden/taper_*.pxt` | User 2026-11-29 |
| Gutterling (`gutterling_walk`) | `game/assets/_golden/gutterling_walk.png` | `.pxt` (`build_golden_set.py`) | `game/assets/_src/golden/gutterling_walk.pxt` | User 2026-11-29 |
| Lychgate Guard (`lychgate_guard`) | `game/assets/_golden/lychgate_guard.png` | `.pxt` (`build_golden_set.py`) | `game/assets/_src/golden/lychgate_guard.pxt` | User 2026-11-29 |
| R1 Tileset (28 tiles: stone, oneway, hazards, shelter) | `game/assets/_golden/r1_tile_*.png` | `.pxt` (`build_golden_set.py`) | `game/assets/_src/golden/r1_tile_*.pxt` | User 2026-11-29 |
| R1 Parallax (far, mid, near 640×360) | `game/assets/_golden/r1_bg_*.png` | `procedural` + `gradient_map.py` | `game/assets/_prompts/r1_bg_*.md` | User 2026-11-29 |
| Props (`votive_altar`, `sconce`) | `game/assets/_golden/{votive_altar,sconce}.png` | `.pxt` (`build_golden_set.py`) | `game/assets/_src/golden/{votive_altar,sconce}.pxt` | User 2026-11-29 |
| HUD, 10 Font Glyphs, 4 Icons | `game/assets/_golden/{hud_*,font_*,icon_*}.png` | `.pxt` (`build_golden_set.py`) | `game/assets/_src/golden/{hud_*,font_*,icon_*}.pxt` | User 2026-11-29 |
