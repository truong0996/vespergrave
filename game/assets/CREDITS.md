# Vespergrave Asset Provenance & AI Disclosure Log

Per `investigate/12-ai-art-pipeline.md` §9, every visual/audio asset shipped in `game/assets/` is tracked here for provenance, reproducibility, and Steam AI-content disclosure.

- **Moodboard policy:** reference images in `investigate/moodboard/` are inspiration only and are **never** passed as `img2img` inputs.
- **Tooling policy (Q20 / D-021):** hybrid free-first (`.pxt` text sprites + built-in `image-generator` / procedural value studies + `game/tools/art/` quantization & validation).

| Asset | Path | Method (`.pxt` / `image-gen` / `procedural`) | Prompt / Source | Approved (Date) |
|---|---|---|---|---|
| Vesper 32 Master Palette | `game/assets/palette/vesper32.json` | authored spec (`11 §4`, `12 §3`) | `investigate/11-visual-design-language.md` | User 2026-11-29 |
| Taper (`taper_idle`, `taper_run`, `taper_attack_side`, `taper_flame`) | `game/assets/_golden/taper_*.png` | `procedural` bootstrap → `.pxt` (hand-editable since G3) | `game/assets/_src/golden/taper_*.pxt` | User 2026-11-29 |
| Taper animation set M6 (28 strips, 07 §2) | `game/assets/taper/taper_*.png` + `anims.json` | `procedural` bootstrap (Claude, posed Golden Set parts, `tools/art/legacy/bootstrap_taper_anims.py`) → `.pxt` (hand-editable) | `game/assets/_src/taper/taper_*.pxt` | pending user review |
| Gutterling (`gutterling_walk`) | `game/assets/_golden/gutterling_walk.png` | `procedural` bootstrap → `.pxt` (hand-editable since G3) | `game/assets/_src/golden/gutterling_walk.pxt` | User 2026-11-29 |
| Lychgate Guard (`lychgate_guard`) | `game/assets/_golden/lychgate_guard.png` | `procedural` bootstrap → `.pxt` (hand-editable since G3) | `game/assets/_src/golden/lychgate_guard.pxt` | User 2026-11-29 |
| R1 Tileset (28 tiles: stone, oneway, hazards, shelter) | `game/assets/_golden/r1_tile_*.png` | `procedural` bootstrap → `.pxt` (hand-editable since G3) | `game/assets/_src/golden/r1_tile_*.pxt` | User 2026-11-29 |
| R1 Parallax (far, mid, near 640×360) | `game/assets/_golden/r1_bg_*.png` | `procedural` value study + `gradient_map.py` (`legacy/bootstrap_golden_set.py --parallax`) | `game/assets/_prompts/r1_bg_*.md` | User 2026-11-29 |
| Props (`votive_altar`, `sconce`) | `game/assets/_golden/{votive_altar,sconce}.png` | `procedural` bootstrap → `.pxt` (hand-editable since G3) | `game/assets/_src/golden/{votive_altar,sconce}.pxt` | User 2026-11-29 |
| HUD, 10 Font Glyphs, 4 Icons | `game/assets/_golden/{hud_*,font_*,icon_*}.png` | `procedural` bootstrap → `.pxt` (hand-editable since G3) | `game/assets/_src/golden/{hud_*,font_*,icon_*}.pxt` | User 2026-11-29 |
| Enemy set M6-3 (6 enemies, 18 strips) | `game/assets/enemies/*.png` + `anims.json` | `procedural` bootstrap (Claude, `tools/art/legacy/bootstrap_enemy_art.py`) → `.pxt` (hand-editable) | `game/assets/_src/enemies/*.pxt` | approved by user (G3, 2026-11-30) |
| Boss set M6-3 (Lychgate Sentinel, Snuffer, Gravewarden; 23 strips) | `game/assets/bosses/*.png` + `anims.json` | `procedural` bootstrap (Claude, `tools/art/legacy/bootstrap_boss_art.py`) → `.pxt` (hand-editable) | `game/assets/_src/bosses/*.pxt` | approved by user (G3, 2026-11-30) |

**Note (M5.5, D-062):** the Golden Set sprites were first drawn by a Python script (`tools/art/legacy/bootstrap_golden_set.py`), not by an image model and not by a human artist. Since Gate G3 the `.pxt` files in `game/assets/_src/golden/` are the source of truth: edit them by hand, then run `python3 game/tools/art/build_assets.py`. The bootstrap script refuses to overwrite them.
| UI fonts (Liberation Serif Regular + Bold) | `game/assets/fonts/LiberationSerif-*.ttf` | third-party font, SIL OFL 1.1 (full Vietnamese coverage) | `game/assets/fonts/LICENSE-Liberation-OFL.txt` | M6-4, pending user review |
| HD HUD/UI art (vessel, wax frame, corner, title bg…) | `game/assets/hd/ui/*.png` | `image-gen` (Gemini, user-supplied) → `tools/art/hd_import.py` | `art-inbox/04_ui_vfx/`, `art-inbox/AI_STUDIO_PROMPTS.md` | G3 approved 2026-11-30 (D-072) |
| HD tiles R0/R1 (fill, lip, side, one-way, spikes) | `game/assets/hd/tiles/*.png` | `image-gen` (Gemini, user-supplied) → `tools/art/hd_tiles.py` (mirror-periodic atlases; water/edge procedural) | `art-inbox/06_tiles/`, `art-inbox/AI_STUDIO_PROMPTS.md` | pending G3 (D-085) |
| HD props: altar, lever, gate, wall, coffin lift, barge, 7 items + Obol, 4 NPC, projectiles, remnant, veil | `game/assets/hd/props/*.png` | `image-gen` (Gemini, user-supplied) → `tools/art/hd_import.py` (`props`) | `art-inbox/07_props/`, `art-inbox/AI_STUDIO_PROMPTS.md` | pending G3 (D-092) |
| SFX set M6-5 (35 sounds, 07 §5.2) | `game/assets/audio/sfx/*.wav` + `sfx_manifest.json` | `procedural` (pure-Python synthesis, no samples, no AI model; deterministic) | `game/tools/audio/synth_sfx.py` | user-approved (2026-12-04, D-079) |
| Music M6-5 (4 loops: title, hub, r1, boss; 07 §5.1) | `game/assets/audio/music/*.ogg` + `music_manifest.json` | `procedural` (pure-Python additive synthesis + ffmpeg/libvorbis encode, composed by Claude; no samples, no generative-audio model; deterministic seeds) | `game/tools/audio/synth_music.py` | pending user listening (D-079) |
