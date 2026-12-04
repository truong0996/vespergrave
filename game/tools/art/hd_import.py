#!/usr/bin/env python3
"""HD art importer (D-071): turns the raw Gemini images in `<repo>/art-inbox/` into game-ready HD assets.

Config: `game/assets/_src/hd/hd_art.json` (the source of truth; re-run after changing it or replacing an image).

Per character set (Taper, enemies, bosses):
  1. chroma-key the flat #00FF00 background -> soft alpha, despill green near the edge, erode 1 px;
  2. split a pose sheet into poses by connected components (each blob goes to the grid cell holding its
     centroid, so smoke wisps that cross a cell border stay with their owner);
  3. scale every pose so the reference pose is `ref_height` output px tall (3 px per world unit, D-071);
  4. compose strips whose frames all share one size with the foot at bottom-centre, and write `anims.json`
     in the same format as the pixel strips (+ `scale` = 1/density, `hd` = true) so `TaperAnimator` and
     `EnemyAnim` can drive them unchanged.
Backgrounds: key (mid/near), resize to 1920x1080 and make horizontally tileable with a cross-fade band.
UI: key + trim only (layout decided when the HUD is built).
Props (D-092): world objects/items/NPCs/projectiles from grid sheets -> one trimmed PNG per prop at
`height_u`/`width_u`/`fit_u` world units (3 px/unit) + `props.json` (size, scale, anchor px) for `PropArt`.

Pure PIL on purpose (same as the other `tools/art/` scripts). Usage:
  python game/tools/art/hd_import.py            # everything
  python game/tools/art/hd_import.py taper ui   # only these sets
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

GAME = Path(__file__).resolve().parents[2]
REPO = GAME.parent
CONFIG = GAME / "assets" / "_src" / "hd" / "hd_art.json"

KEY_LO = 40  # G - max(R, B) at or below this is fully opaque
KEY_HI = 100  # ... at or above this is fully transparent
DESPILL_RADIUS = 4
BLOCK = 4  # connected components run on a BLOCK x downsampled mask
DENSITY = 3  # output px per world unit (D-071)
SHEET_BG = (26, 23, 38)  # #1a1726, Vesper N1 (contact sheets)


# --- keying ------------------------------------------------------------------------------------------------

def chroma_key(img: Image.Image, erode: bool = True) -> Image.Image:
    """Flat #00FF00 background -> RGBA with soft edges and no green fringe."""
    rgb = img.convert("RGB")
    r, g, b = rgb.split()
    mx = ImageChops.lighter(r, b)
    green = ImageChops.subtract(g, mx)
    span = KEY_HI - KEY_LO
    alpha = green.point(lambda v: 255 if v <= KEY_LO else (0 if v >= KEY_HI else int(255 * (KEY_HI - v) / span)))
    # Despill only near the background so painted greens (moss) inside the sprite survive.
    bg = alpha.point(lambda v: 255 if v < 250 else 0)
    zone = bg.filter(ImageFilter.MaxFilter(DESPILL_RADIUS * 2 + 1))
    g = Image.composite(ImageChops.darker(g, mx), g, zone)
    if erode:
        alpha = alpha.filter(ImageFilter.MinFilter(3))
    out = Image.merge("RGBA", (r, g, b, alpha))
    return clear_transparent(out)


def clear_transparent(img: Image.Image) -> Image.Image:
    """Zero the colour of fully transparent pixels (keeps PNGs small, no green under alpha 0)."""
    a = img.getchannel("A")
    black = Image.new("RGBA", img.size, (0, 0, 0, 0))
    return Image.composite(img, black, a.point(lambda v: 255 if v > 0 else 0))


def resize(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Premultiplied Lanczos resize (no dark/green halos from transparent pixels)."""
    if img.mode != "RGBA":
        return img.resize(size, Image.LANCZOS)
    return img.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def apply_patches(img: Image.Image, patches: list[dict]) -> Image.Image:
    """Source fix-ups before keying. `copy_row`: fill a rect with the pixel column values of row `src_y`
    (paints over objects in front of a vertical-bar fence); `erase_rows`: key out rows [y0, y1] (ground lines);
    `fill`: flat colour polygon; `pad`: grow the canvas with key-green; `paste`: graft a keyed,
    scaled piece of another image (see below)."""
    img = img.convert("RGB").copy()
    px = img.load()
    for p in patches:
        kind = p["type"]
        if kind == "copy_row":
            x0, y0, x1, y1 = p["rect"]
            for y in range(y0, y1 + 1):
                for x in range(x0, x1 + 1):
                    px[x, y] = px[x, p["src_y"]]
        elif kind == "erase_rows":
            y0, y1 = p["rows"]
            ImageDraw.Draw(img).rectangle((0, y0, img.width - 1, y1), fill=(0, 255, 0))
        elif kind == "fill":
            ImageDraw.Draw(img).polygon([tuple(v) for v in p["polygon"]], fill=tuple(p["color"]))
        elif kind == "pad":
            # Grow the canvas with flat key-green (room for a part that the source cropped at its border).
            l, t, r, b = (p.get(k, 0) for k in ("left", "top", "right", "bottom"))
            grown = Image.new("RGB", (img.width + l + r, img.height + t + b), (0, 255, 0))
            grown.paste(img, (l, t))
            img = grown
            px = img.load()
        elif kind == "paste":
            # Graft part of another image (e.g. the tip of a weapon that was cropped in this one): `rect` of
            # `file` is keyed, scaled by `scale` and pasted at `at`; only its opaque pixels land, and the left
            # `feather` px fade in so the seam disappears.
            donor = Image.open(REPO / p["file"]).crop(tuple(p["rect"]))
            donor = chroma_key(donor, erode=False)
            scale = p.get("scale", 1.0)
            donor = resize(donor, (max(1, round(donor.width * scale)), max(1, round(donor.height * scale))))
            feather = p.get("feather", 0)
            if feather:
                ramp = Image.linear_gradient("L").rotate(90, expand=True).resize((feather, donor.height))
                a = donor.getchannel("A")
                mask = Image.new("L", donor.size, 255)
                mask.paste(ramp, (0, 0))
                donor.putalpha(ImageChops.multiply(a, mask))
            img = img.convert("RGBA")
            img.alpha_composite(donor, (p["at"][0], p["at"][1]))
            img = img.convert("RGB")
            px = img.load()
        else:
            raise ValueError(f"unknown patch {kind}")
    return img


# --- pose slicing ----------------------------------------------------------------------------------------------

def _components(alpha: Image.Image) -> tuple[list[dict], list[list[int]], tuple[int, int]]:
    """8-connected blobs of the solid mask on a BLOCK-downsampled grid."""
    w, h = alpha.size
    sw, sh = w // BLOCK, h // BLOCK
    solid = alpha.point(lambda v: 255 if v >= 128 else 0).filter(ImageFilter.MaxFilter(BLOCK + 1))
    small = solid.resize((sw, sh), Image.NEAREST).load()
    labels = [[0] * sw for _ in range(sh)]
    comps: list[dict] = []
    for y in range(sh):
        for x in range(sw):
            if small[x, y] == 0 or labels[y][x]:
                continue
            lid = len(comps) + 1
            labels[y][x] = lid
            queue = deque([(x, y)])
            area = 0
            sx = sy = 0
            while queue:
                cx, cy = queue.popleft()
                area += 1
                sx += cx
                sy += cy
                for dy in (-1, 0, 1):
                    ny = cy + dy
                    if ny < 0 or ny >= sh:
                        continue
                    row = labels[ny]
                    for dx in (-1, 0, 1):
                        nx = cx + dx
                        if 0 <= nx < sw and not row[nx] and small[nx, ny]:
                            row[nx] = lid
                            queue.append((nx, ny))
            comps.append({"id": lid, "area": area, "cx": (sx / area + 0.5) * BLOCK, "cy": (sy / area + 0.5) * BLOCK})
    return comps, labels, (sw, sh)


def slice_poses(rgba: Image.Image, cols: int, rows: int, names: list[str],
                min_area: int = 4) -> dict[str, tuple[Image.Image, tuple[int, int]]]:
    """Split a cols x rows pose sheet; returns pose name -> (tight RGBA crop at source resolution, crop origin)."""
    alpha = rgba.getchannel("A")
    if cols * rows == 1:
        bbox = alpha.getbbox()
        return {names[0]: (rgba.crop(bbox), (bbox[0], bbox[1]))}
    comps, labels, (sw, sh) = _components(alpha)
    cell_w, cell_h = rgba.width / cols, rgba.height / rows
    owner_of: dict[int, int] = {}
    for c in comps:
        if c["area"] < min_area:
            continue
        col = min(int(c["cx"] / cell_w), cols - 1)
        row = min(int(c["cy"] / cell_h), rows - 1)
        owner_of[c["id"]] = row * cols + col + 1
    owner = Image.new("L", (sw, sh), 0)
    opx = owner.load()
    for y in range(sh):
        for x in range(sw):
            lid = labels[y][x]
            if lid:
                opx[x, y] = owner_of.get(lid, 0)
    owner_full = owner.resize((sw * BLOCK, sh * BLOCK), Image.NEAREST)
    canvas = Image.new("L", rgba.size, 0)
    canvas.paste(owner_full, (0, 0))
    out: dict[str, Image.Image] = {}
    for i, name in enumerate(names):
        if not name:
            continue
        mask = canvas.point(lambda v, k=i + 1: 255 if v == k else 0).filter(ImageFilter.MaxFilter(BLOCK * 2 + 1))
        a = ImageChops.darker(alpha, mask)
        bbox = a.getbbox()
        if bbox is None:
            raise ValueError(f"pose {name} is empty")
        pose = rgba.copy()
        pose.putalpha(a)
        out[name] = (clear_transparent(pose.crop(bbox)), (bbox[0], bbox[1]))
    return out


def detect_wick(crop: Image.Image) -> tuple[float, float] | None:
    """Wick tip of a Taper pose (crop px): the candle top is the first row from the top whose ivory-wax run is
    at least half as wide as the widest run in the upper half (hands/arms are narrower); the wick is the dark
    stroke climbing from there."""
    w, h = crop.size
    px = crop.load()

    def ivory(c: tuple) -> bool:
        r, g, b, a = c
        return a > 200 and r > 150 and g > 125 and b > 70 and r - b > 35

    def best_run(y: int) -> tuple[int, int]:
        best = (0, 0)
        run_start = -1
        for x in range(w + 1):
            on = x < w and ivory(px[x, y])
            if on and run_start < 0:
                run_start = x
            elif not on and run_start >= 0:
                if x - run_start > best[1] - best[0]:
                    best = (run_start, x)
                run_start = -1
        return best

    runs = [best_run(y) for y in range(h // 2)]
    widest = max(b - a for a, b in runs)
    if widest == 0:
        return None
    top = next(y for y, (a, b) in enumerate(runs) if b - a >= widest * 0.5)
    cx = (runs[top][0] + runs[top][1]) / 2.0
    band = max(3, int((runs[top][1] - runs[top][0]) * 0.8))
    tip = (cx, float(top))
    gap = 0
    y = top - 1
    while y >= 0 and gap <= 3:
        xs = [x for x in range(max(0, int(cx) - band), min(w, int(cx) + band + 1))
              if px[x, y][3] > 128 and sum(px[x, y][:3]) < 330 and not ivory(px[x, y])]
        if xs:
            cx = sum(xs) / len(xs)
            tip = (cx, float(y))
            band = max(3, int(band * 0.9))
            gap = 0
        elif any(ivory(px[x, y]) for x in range(max(0, int(cx) - band), min(w, int(cx) + band + 1))):
            gap = 0  # still climbing the rounded candle top
        else:
            gap += 1
        y -= 1
    return tip


def foot_x(alpha: Image.Image, mode: str) -> float:
    """x of the feet: centroid of the bottom 8% rows (`feet`) or the bbox centre (`center`, fliers)."""
    w, h = alpha.size
    if mode == "center":
        return w / 2.0
    band = max(2, int(h * 0.08))
    px = alpha.load()
    total = sx = 0
    for y in range(h - band, h):
        for x in range(w):
            if px[x, y] >= 128:
                total += 1
                sx += x
    return sx / total if total else w / 2.0


# --- character sets --------------------------------------------------------------------------------------------

def lift_tones(img: Image.Image, lift: dict) -> Image.Image:
    """Brightens a too-dark sprite (alpha untouched): `gamma` < 1 lifts shadows, then `brightness`, then an
    optional `tint` [r,g,b] blended in by `tint_amount` (only over visible texels)."""
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A")
    gamma = lift.get("gamma", 1.0)
    lut = [round(255.0 * (v / 255.0) ** gamma) for v in range(256)]
    rgb = rgba.convert("RGB").point(lut * 3)
    rgb = ImageEnhance.Brightness(rgb).enhance(lift.get("brightness", 1.0))
    if lift.get("tint"):
        rgb = Image.blend(rgb, Image.new("RGB", rgb.size, tuple(lift["tint"])), lift.get("tint_amount", 0.0))
    rgb.putalpha(alpha)
    return clear_transparent(rgb)


def build_character_set(name: str, cfg: dict, density: int) -> dict:
    out_dir = GAME / cfg["out"]
    out_dir.mkdir(parents=True, exist_ok=True)
    poses: dict[str, dict] = {}  # name -> {img, foot, flame}
    scale_of: dict[str, float] = {}  # pose name -> source px -> output px factor
    for src in cfg["sources"]:
        raw = Image.open(REPO / src["file"])
        if src.get("crop"):  # one pose cut out of a sheet (before patches, so patch coordinates are crop-local)
            raw = raw.crop(tuple(src["crop"]))
        raw = apply_patches(raw, src.get("patches", []))
        rgba = chroma_key(raw, erode=src.get("erode", True))
        cols, rows = src.get("layout", [1, 1])
        crops = slice_poses(rgba, cols, rows, src["poses"])
        if "ref_pose" in src:
            factor = src["ref_height"] / crops[src["ref_pose"]][0].height
        else:
            factor = scale_of[src["scale_as"]]
        factor *= src.get("scale_mult", 1.0)
        flame_src = src.get("flame", {})
        for pname, (crop, origin) in crops.items():
            scale_of[pname] = factor
            size = (max(1, round(crop.width * factor)), max(1, round(crop.height * factor)))
            img = resize(crop, size)
            if "lift" in src:
                img = lift_tones(img, src["lift"])
            fx = foot_x(img.getchannel("A"), cfg.get("foot", "feet")) + cfg.get("foot_dx", {}).get(pname, 0)
            # Flame/lantern anchors are given in source-image px; convert to the scaled crop.
            flame = None
            if pname in flame_src:
                flame = ((flame_src[pname][0] - origin[0]) * factor, (flame_src[pname][1] - origin[1]) * factor)
            elif cfg.get("flame") == "wick":
                tip = detect_wick(crop)
                if tip is not None:
                    flame = (tip[0] * factor, tip[1] * factor)
            poses[pname] = {"img": img, "foot": fx, "flame": flame, "factor": factor, "src": src["file"],
                            "origin": origin}
    half = math.ceil(max(max(p["foot"], p["img"].width - p["foot"]) for p in poses.values())) + 2
    frame_w = half * 2
    frame_h = max(p["img"].height for p in poses.values()) + 2
    manifest: dict[str, dict] = {}
    prefix = cfg["prefix"]
    for anim, spec in cfg["anims"].items():
        pose_list = spec["poses"]
        strip = Image.new("RGBA", (frame_w * len(pose_list), frame_h), (0, 0, 0, 0))
        flames: list = []
        for i, pname in enumerate(pose_list):
            p = poses[pname]
            ox = i * frame_w + round(half - p["foot"])
            oy = frame_h - p["img"].height
            strip.alpha_composite(p["img"], (ox, oy))
            if p["flame"] is not None and pname not in spec.get("no_flame", []):
                flames.append([round(ox - i * frame_w + p["flame"][0]), round(oy + p["flame"][1])])
            else:
                flames.append(None)
        file = f"{prefix}_{anim}.png" if prefix else f"{anim}.png"
        strip.save(out_dir / file, optimize=True)
        entry = {
            "texture": file,
            "frames": len(pose_list),
            "fps": spec.get("fps", 8),
            "loop": spec.get("loop", False),
            "anchor_foot": [[half, frame_h - 1]] * len(pose_list),
            "scale": round(1.0 / density, 6),
            "hd": True,
        }
        if any(f is not None for f in flames):
            entry["anchor_flame"] = flames
        manifest[f"{prefix}_{anim}" if prefix else anim] = entry
    return {"manifest": manifest, "poses": poses, "frame": (frame_w, frame_h), "out_dir": out_dir}


# --- backgrounds / UI -------------------------------------------------------------------------------------------

def make_tileable(img: Image.Image, width: int, band: int) -> Image.Image:
    """`img` is width + band wide; cross-fade its last `band` columns into the first ones -> seamless `width`."""
    mode = img.mode
    work = img.convert("RGBa") if mode == "RGBA" else img.convert("RGB")
    out = work.crop((0, 0, width, work.height))
    head = work.crop((0, 0, band, work.height))
    tail = work.crop((width, 0, width + band, work.height))
    ramp = Image.linear_gradient("L").rotate(90, expand=True).resize((band, work.height))  # 0 at the left edge (pure tail) -> 255 at the right (pure head)
    out.paste(Image.composite(head, tail, ramp), (0, 0))
    return out.convert("RGBA") if mode == "RGBA" else out


def build_background(name: str, cfg: dict, out_dir: Path) -> Path:
    raw = apply_patches(Image.open(REPO / cfg["file"]), cfg.get("patches", []))
    img = chroma_key(raw, erode=False) if cfg.get("key", False) else raw.convert("RGB")
    w, h = cfg.get("size", [1920, 1080])
    if cfg.get("crop"):
        img = img.crop(tuple(cfg["crop"]))
    # `content_scale` 1/n: the tile is w/n x h/n, repeated n times along the bottom of a transparent w x h canvas
    # (smaller props, same 640-unit repeat as the pixel layers).
    copies = round(1.0 / cfg.get("content_scale", 1.0))
    tw, th = w // copies, h // copies
    band = cfg.get("tile_band", 0) // copies
    img = resize(img, (tw + band, th))
    if band:
        img = make_tileable(img, tw, band)
    if copies > 1:
        canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        tile = img.convert("RGBA")
        for i in range(copies):
            canvas.alpha_composite(tile, (i * tw, h - th))
        img = canvas
    tone = cfg.get("tone")
    if tone:
        rgb = img.convert("RGB")
        rgb = ImageEnhance.Color(rgb).enhance(tone.get("saturation", 1.0))
        rgb = ImageEnhance.Brightness(rgb).enhance(tone.get("brightness", 1.0))
        rgb = ImageEnhance.Contrast(rgb).enhance(tone.get("contrast", 1.0))
        if tone.get("tint"):
            tint = Image.new("RGB", rgb.size, tuple(tone["tint"]))
            rgb = Image.blend(rgb, tint, tone.get("tint_amount", 0.0))
        if img.mode == "RGBA":
            rgb.putalpha(img.getchannel("A"))
            img = clear_transparent(rgb)
        else:
            img = rgb
    out = out_dir / f"{name}.png"
    img.save(out, optimize=True)
    return out


def build_ui(name: str, cfg: dict, out_dir: Path) -> Path:
    raw = apply_patches(Image.open(REPO / cfg["file"]), cfg.get("patches", []))
    if cfg.get("key", True):
        img = chroma_key(raw)
        img = img.crop(img.getchannel("A").getbbox())
    else:
        img = raw.convert("RGB")
    if cfg.get("size"):
        img = resize(img, tuple(cfg["size"]))
    if cfg.get("width_units"):
        # HUD sprite: the WHOLE trimmed image is `ref_width_units` world units wide at 3 px/unit (drawn 1:1 on the
        # 1080p screen by a Control scaled 1/3); `crop` (trimmed-image px) is applied after scaling.
        factor = cfg.get("ref_width_units", cfg["width_units"]) * DENSITY / img.width
        crop = [round(v * factor) for v in cfg["crop"]] if cfg.get("crop") else None
        img = resize(img, (round(img.width * factor), round(img.height * factor)))
        if crop:
            img = img.crop(tuple(crop))
    out = out_dir / f"{name}.png"
    img.save(out, optimize=True)
    return out


# --- props -------------------------------------------------------------------------------------------------------

def trim_ground_line(img: Image.Image, rows: int = 10) -> Image.Image:
    """Removes the thin ground line the generator draws under a prop: in the last `rows` pixel rows, alpha outside
    the horizontal extent of the prop 12 px above its bottom edge is cleared."""
    a = img.getchannel("A")
    bbox = a.getbbox()
    if bbox is None:
        return img
    ref_y = max(bbox[1], bbox[3] - 1 - 12)
    px = a.load()
    xs = [x for x in range(img.width) if px[x, ref_y] > 128]
    if not xs:
        return img
    x0, x1 = min(xs) - 1, max(xs) + 1
    out = img.copy()
    opx = out.load()
    for y in range(max(bbox[1], bbox[3] - rows), bbox[3]):
        for x in range(img.width):
            if x < x0 or x > x1:
                opx[x, y] = (0, 0, 0, 0)
    return out


def anchor_px(size: tuple[int, int], item: dict) -> list[float]:
    """World origin inside the trimmed image: `bottom` (default) / `center` / `top` centre, or `anchor_frac`."""
    w, h = size
    if "anchor_frac" in item:
        return [w * item["anchor_frac"][0], h * item["anchor_frac"][1]]
    mode = item.get("anchor", "bottom")
    return {"bottom": [w / 2, float(h)], "center": [w / 2, h / 2], "top": [w / 2, 0.0]}[mode]


def build_props(cfg: dict, out_dir: Path) -> dict:
    """All sheets in `cfg["sheets"]` -> trimmed PNGs in `out_dir`; returns the manifest {name: {...}}."""
    manifest: dict[str, dict] = {}
    factors: dict[str, float] = {}
    for sheet in cfg["sheets"]:
        raw = apply_patches(Image.open(REPO / sheet["file"]), sheet.get("patches", []))
        rgba = chroma_key(raw, erode=sheet.get("erode", True))
        cols, rows = sheet.get("layout", [1, 1])
        names = [it["name"] for it in sheet["items"]]
        crops = slice_poses(rgba, cols, rows, names)
        for item in sheet["items"]:
            name = item["name"]
            crop, origin = crops[name]
            if "crop" in item:  # sheet-px box [x0, y0, x1, y1]
                x0, y0, x1, y1 = item["crop"]
                crop = crop.crop((x0 - origin[0], y0 - origin[1], x1 - origin[0], y1 - origin[1]))
                bbox = crop.getchannel("A").getbbox()
                crop = crop.crop(bbox)
            if item.get("ground_trim"):
                crop = trim_ground_line(crop)
                crop = crop.crop(crop.getchannel("A").getbbox())
            if "fit_u" in item:
                size = (round(item["fit_u"][0] * DENSITY), round(item["fit_u"][1] * DENSITY))
                factors[name] = size[1] / crop.height
            else:
                if "scale_as" in item:
                    factor = factors[item["scale_as"]]
                elif "height_u" in item:
                    factor = item["height_u"] * DENSITY / crop.height
                else:
                    factor = item["width_u"] * DENSITY / crop.width
                factors[name] = factor
                size = (max(1, round(crop.width * factor)), max(1, round(crop.height * factor)))
            img = resize(crop, size)
            if "lift" in item:
                img = lift_tones(img, item["lift"])
            out_dir.mkdir(parents=True, exist_ok=True)
            file = f"{name}.png"
            img.save(out_dir / file, optimize=True)
            manifest[name] = {"texture": file, "size": list(img.size), "scale": round(1.0 / DENSITY, 6),
                              "anchor": anchor_px(img.size, item)}
    return manifest


# --- contact sheets ----------------------------------------------------------------------------------------------

def contact_sheet(result: dict, path: Path, zoom: float = 1.0) -> None:
    """Every strip of a set on N1 with foot (cyan) and flame/lantern (orange) anchors."""
    manifest, out_dir = result["manifest"], result["out_dir"]
    fw, fh = result["frame"]
    rows = []
    for key, e in manifest.items():
        strip = Image.open(out_dir / e["texture"])
        rows.append((key, e, strip))
    max_w = max(s.width for _, _, s in rows) + 160
    sheet = Image.new("RGB", (max_w, sum(s.height + 6 for _, _, s in rows) + 6), SHEET_BG)
    d = ImageDraw.Draw(sheet)
    y = 6
    for key, e, strip in rows:
        d.text((4, y + 2), key, fill=(220, 210, 190))
        d.text((4, y + 14), f"{e['frames']}f {e['fps']}fps" + (" loop" if e["loop"] else ""), fill=(140, 140, 160))
        sheet.paste(strip, (156, y), strip)
        for i in range(e["frames"]):
            ox = 156 + i * fw
            d.rectangle((ox, y, ox + fw - 1, y + fh - 1), outline=(60, 56, 80))
            fx, fy = e["anchor_foot"][i]
            d.line((ox + fx - 3, y + fy, ox + fx + 3, y + fy), fill=(80, 220, 230))
            flames = e.get("anchor_flame")
            if flames and flames[i] is not None:
                ax, ay = flames[i]
                d.line((ox + ax - 3, y + ay, ox + ax + 3, y + ay), fill=(255, 140, 40))
                d.line((ox + ax, y + ay - 3, ox + ax, y + ay + 3), fill=(255, 140, 40))
        y += strip.height + 6
    if zoom != 1.0:
        sheet = sheet.resize((round(sheet.width * zoom), round(sheet.height * zoom)), Image.LANCZOS)
    sheet.save(path, optimize=True)


def pose_sheet(result: dict, path: Path, zoom: int = 2, cols: int = 6) -> None:
    """Every unique pose once (frame-sized cell, foot at bottom-centre) at `zoom`x, for G3 review."""
    poses = result["poses"]
    fw, fh = result["frame"]
    half = fw // 2
    names = list(poses)
    cols = min(cols, len(names))
    rows = math.ceil(len(names) / cols)
    cw, ch = fw * zoom, fh * zoom + 16
    sheet = Image.new("RGB", (cols * cw, rows * ch), SHEET_BG)
    d = ImageDraw.Draw(sheet)
    for k, n in enumerate(names):
        p = poses[n]
        x, y = (k % cols) * cw, (k // cols) * ch
        img = p["img"].resize((p["img"].width * zoom, p["img"].height * zoom), Image.LANCZOS)
        ox = x + round((half - p["foot"]) * zoom)
        oy = y + 16 + fh * zoom - img.height
        sheet.paste(img, (ox, oy), img)
        d.rectangle((x, y + 16, x + cw - 1, y + ch - 1), outline=(60, 56, 80))
        d.text((x + 3, y + 2), n, fill=(220, 210, 190))
        d.line((x + half * zoom - 6, y + ch - 2, x + half * zoom + 6, y + ch - 2), fill=(80, 220, 230))
        if p["flame"] is not None:
            ax, ay = ox + p["flame"][0] * zoom, oy + p["flame"][1] * zoom
            d.line((ax - 5, ay, ax + 5, ay), fill=(255, 140, 40))
            d.line((ax, ay - 5, ax, ay + 5), fill=(255, 140, 40))
    sheet.save(path, optimize=True)


def flat_sheet(files: list[Path], path: Path, bg: tuple[int, int, int] = SHEET_BG, cell_w: int = 480) -> None:
    ims = [Image.open(f).convert("RGBA") for f in files]
    cols = 3
    th = [round(cell_w * i.height / i.width) for i in ims]
    rows = math.ceil(len(ims) / cols)
    row_h = [max(th[r * cols:(r + 1) * cols]) + 18 for r in range(rows)]
    sheet = Image.new("RGB", (cols * (cell_w + 8) + 8, sum(row_h) + 8), bg)
    d = ImageDraw.Draw(sheet)
    y = 8
    for r in range(rows):
        for c in range(cols):
            k = r * cols + c
            if k >= len(ims):
                break
            im = resize(ims[k], (cell_w, th[k]))
            x = 8 + c * (cell_w + 8)
            d.text((x, y), files[k].name, fill=(220, 210, 190))
            sheet.paste(im, (x, y + 14), im)
        y += row_h[r]
    sheet.save(path, optimize=True)


# --- main ----------------------------------------------------------------------------------------------------------

def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("sets", nargs="*", help="set names from hd_art.json (default: all)")
    args = ap.parse_args(argv)
    cfg = json.loads(CONFIG.read_text(encoding="utf-8"))
    density = int(cfg["density"])
    wanted = set(args.sets)
    for name, sc in cfg["character_sets"].items():
        if wanted and name not in wanted:
            continue
        res = build_character_set(name, sc, density)
        man_path = res["out_dir"] / "anims.json"
        # Several sets may share one directory (enemies): merge, replacing this set's keys.
        merged = json.loads(man_path.read_text(encoding="utf-8")) if man_path.exists() else {}
        merged = {k: v for k, v in merged.items() if not k.startswith(sc["prefix"] + "_")}
        merged.update(res["manifest"])
        man_path.write_text(json.dumps(dict(sorted(merged.items())), indent=1) + "\n", encoding="utf-8")
        sheet_dir = GAME / cfg["contact_dir"]
        sheet_dir.mkdir(parents=True, exist_ok=True)
        contact_sheet(res, sheet_dir / f"strips_{name}.png")
        pose_sheet(res, sheet_dir / f"poses_{name}.png", zoom=sc.get("sheet_zoom", 2))
        print(f"{name}: {len(res['manifest'])} strips, frame {res['frame'][0]}x{res['frame'][1]} -> {res['out_dir']}")
    if (not wanted or "props" in wanted) and "props" in cfg:
        pdir = GAME / cfg["props"]["out"]
        man = build_props(cfg["props"], pdir)
        (pdir / "props.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
        sheet_dir = GAME / cfg["contact_dir"]
        sheet_dir.mkdir(parents=True, exist_ok=True)
        flat_sheet([pdir / m["texture"] for m in man.values()], sheet_dir / "props.png")
        print(f"props: {len(man)} images -> {pdir}")
    for group in ("backgrounds", "ui"):
        if wanted and group not in wanted:
            continue
        gcfg = cfg[group]
        out_dir = GAME / gcfg["out"]
        out_dir.mkdir(parents=True, exist_ok=True)
        files = []
        for name, item in gcfg["items"].items():
            files.append((build_background if group == "backgrounds" else build_ui)(name, item, out_dir))
        sheet_dir = GAME / cfg["contact_dir"]
        sheet_dir.mkdir(parents=True, exist_ok=True)
        flat_sheet(files, sheet_dir / f"{group}.png")
        print(f"{group}: {len(files)} images -> {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
