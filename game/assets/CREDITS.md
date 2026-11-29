# Vespergrave Asset Provenance & AI Disclosure Log

Per `investigate/12-ai-art-pipeline.md` §9, every visual/audio asset shipped in `game/assets/` is tracked here for provenance, reproducibility, and Steam AI-content disclosure.

- **Moodboard policy:** reference images in `investigate/moodboard/` are inspiration only and are **never** passed as `img2img` inputs.
- **Tooling policy (Q20 / D-021):** hybrid free-first (`.pxt` text sprites + built-in `image-generator` / procedural value studies + `game/tools/art/` quantization & validation).

| Asset | Path | Method (`.pxt` / `image-gen` / `procedural`) | Prompt / Source | Approved (Date) |
|---|---|---|---|---|
| Vesper 32 Master Palette | `game/assets/palette/vesper32.json` | authored spec (`11 §4`, `12 §3`) | `investigate/11-visual-design-language.md` | pending G3 |
