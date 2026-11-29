"""Shared Vesper 32 palette loader, OKLab color math, and .pxt parser/writer."""

from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from pathlib import Path
from typing import Iterable

DEFAULT_PALETTE_PATH: Path = (
    Path(__file__).resolve().parents[2] / "assets" / "palette" / "vesper32.json"
)

_TYPE_PRIORITY: tuple[str, ...] = (
    "boss",
    "tile",
    "parallax_layer",
    "font",
    "icon",
    "vfx",
    "ui",
    "prop",
    "enemy",
    "npc",
    "character",
)


def _srgb_channel_to_linear(channel_255: int) -> float:
    c: float = channel_255 / 255.0
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def _cbrt(x: float) -> float:
    if x < 0.0:
        return -((-x) ** (1.0 / 3.0))
    return x ** (1.0 / 3.0)


def srgb_to_oklab(r: int, g: int, b: int) -> tuple[float, float, float]:
    """Convert 8-bit sRGB (0..255) to Björn Ottosson OKLab (L, a, b)."""
    lr: float = _srgb_channel_to_linear(r)
    lg: float = _srgb_channel_to_linear(g)
    lb: float = _srgb_channel_to_linear(b)

    l_lms: float = 0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb
    m_lms: float = 0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb
    s_lms: float = 0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb

    l_: float = _cbrt(l_lms)
    m_: float = _cbrt(m_lms)
    s_: float = _cbrt(s_lms)

    L: float = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
    a: float = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
    b_val: float = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    return (L, a, b_val)


def oklab_dist_sq(a: tuple[float, float, float], b: tuple[float, float, float]) -> float:
    dl: float = a[0] - b[0]
    da: float = a[1] - b[1]
    db: float = a[2] - b[2]
    return dl * dl + da * da + db * db


class Palette:
    """Loaded Vesper 32 palette and validation rules."""

    def __init__(self, path: Path | str | None = None) -> None:
        resolved: Path = Path(path) if path is not None else DEFAULT_PALETTE_PATH
        self.path: Path = resolved
        with resolved.open("r", encoding="utf-8") as fh:
            data: dict = json.load(fh)

        self.name: str = str(data["name"])
        self.display_name: str = str(data.get("display_name", self.name))
        self.transparent_symbol: str = str(data.get("transparent_symbol", "."))
        self.outline_id: str = str(data.get("outline_id", "N0"))
        self.outline_symbol: str = str(data.get("outline_symbol", "0"))

        self.colors: list[dict] = list(data["colors"])
        self.by_symbol: dict[str, dict] = {}
        self.by_id: dict[str, dict] = {}
        self.by_rgb: dict[tuple[int, int, int], dict] = {}
        self.oklab_by_id: dict[str, tuple[float, float, float]] = {}

        for entry in self.colors:
            rgb_tuple: tuple[int, int, int] = (
                int(entry["rgb"][0]),
                int(entry["rgb"][1]),
                int(entry["rgb"][2]),
            )
            entry["rgb_tuple"] = rgb_tuple
            self.by_symbol[str(entry["symbol"])] = entry
            self.by_id[str(entry["id"])] = entry
            self.by_rgb[rgb_tuple] = entry
            self.oklab_by_id[str(entry["id"])] = srgb_to_oklab(*rgb_tuple)

        self.ramps: dict[str, dict] = dict(data.get("ramps", {}))
        self.limits: dict[str, int] = {
            str(k): int(v) for k, v in dict(data.get("limits", {})).items()
        }
        self.rules: dict = dict(data.get("rules", {}))
        self.regions: dict = dict(data.get("regions", {}))

    def forbidden_ramps(self, tags: Iterable[str] | None = None) -> set[str]:
        tag_set: set[str] = {t.strip().lower() for t in (tags or []) if t.strip()}
        forbidden_map: dict = dict(self.rules.get("forbidden_ramps_by_tag", {}))
        result: set[str] = set()
        for tag, ramps in forbidden_map.items():
            if tag.lower() in tag_set:
                for ramp in ramps:
                    result.add(str(ramp).upper())
        return result

    def allowed_colors(
        self,
        tags: Iterable[str] | None = None,
        allowed_ramps: Iterable[str] | None = None,
    ) -> list[dict]:
        forbidden: set[str] = self.forbidden_ramps(tags)
        allowed_set: set[str] | None = None
        if allowed_ramps is not None:
            allowed_set = {r.strip().upper() for r in allowed_ramps if r.strip()}
        candidates: list[dict] = []
        for entry in self.colors:
            ramp: str = str(entry["ramp"]).upper()
            if ramp in forbidden:
                continue
            if allowed_set is not None and ramp not in allowed_set:
                continue
            candidates.append(entry)
        return candidates

    def nearest_color(
        self,
        rgb: tuple[int, int, int],
        candidates: list[dict] | None = None,
    ) -> dict:
        pool: list[dict] = candidates if candidates is not None else self.colors
        if not pool:
            raise ValueError("No candidate colors available for quantization")
        target: tuple[float, float, float] = srgb_to_oklab(*rgb)
        best_entry: dict = pool[0]
        best_dist: float = math.inf
        for entry in pool:
            dist: float = oklab_dist_sq(target, self.oklab_by_id[str(entry["id"])])
            if dist < best_dist:
                best_dist = dist
                best_entry = entry
        return best_entry

    def infer_asset_type(
        self,
        tags: Iterable[str] | None = None,
        explicit_type: str | None = None,
    ) -> str:
        if explicit_type:
            cleaned: str = explicit_type.strip().lower()
            if cleaned in self.limits:
                return cleaned
            return cleaned
        tag_set: set[str] = {t.strip().lower() for t in (tags or []) if t.strip()}
        for candidate in _TYPE_PRIORITY:
            if candidate in tag_set:
                return candidate
        return "character"

    def limit_for(
        self,
        tags: Iterable[str] | None = None,
        explicit_type: str | None = None,
    ) -> int:
        asset_type: str = self.infer_asset_type(tags, explicit_type)
        return self.limits.get(asset_type, 8)

    def selective_outline_ids(self) -> set[str]:
        ids: set[str] = {str(self.rules.get("outline_color_id", self.outline_id))}
        for item in self.rules.get("selective_outline_light_ids", []):
            ids.add(str(item))
        return ids


@dataclass
class PxtAsset:
    """Parsed .pxt sprite/tile sheet."""

    name: str
    width: int
    height: int
    palette_name: str
    tags: list[str]
    frames: list[list[str]]
    asset_type: str | None = None
    fps: int | None = None
    extra_headers: dict[str, str] = field(default_factory=dict)


def parse_pxt(path: Path | str, palette: Palette | None = None) -> PxtAsset:
    """Parse and validate a .pxt file."""
    pal: Palette = palette if palette is not None else Palette()
    file_path: Path = Path(path)
    raw_lines: list[str] = file_path.read_text(encoding="utf-8").splitlines()

    headers: dict[str, str] = {}
    frames: list[list[str]] = []
    current_frame: list[str] | None = None
    saw_frame_marker: bool = False

    for line_no, raw in enumerate(raw_lines, start=1):
        line: str = raw.rstrip("\r")
        if line.startswith("#") and current_frame is None and not saw_frame_marker:
            body: str = line[1:].strip()
            if ":" in body:
                key, value = body.split(":", 1)
                headers[key.strip().lower()] = value.strip()
            continue
        if line.startswith("--- frame") and line.endswith("---"):
            saw_frame_marker = True
            if current_frame is not None:
                frames.append(current_frame)
            current_frame = []
            continue
        if not line.strip():
            continue
        if current_frame is None:
            current_frame = []
        current_frame.append(line)

    if current_frame is not None:
        frames.append(current_frame)

    if "size" not in headers or "x" not in headers["size"].lower():
        raise ValueError(f"{file_path}: missing '# size: WxH' header")
    w_str, h_str = headers["size"].lower().split("x", 1)
    width: int = int(w_str.strip())
    height: int = int(h_str.strip())
    if width <= 0 or height <= 0:
        raise ValueError(f"{file_path}: invalid size {width}x{height}")

    palette_name: str = headers.get("palette", pal.name)
    if palette_name != pal.name:
        raise ValueError(
            f"{file_path}: palette '{palette_name}' does not match '{pal.name}'"
        )

    if "frames" in headers:
        expected_frames: int = int(headers["frames"])
        if len(frames) != expected_frames:
            raise ValueError(
                f"{file_path}: header declares {expected_frames} frames, found {len(frames)}"
            )
    if not frames:
        raise ValueError(f"{file_path}: no frame pixel rows found")

    valid_symbols: set[str] = {pal.transparent_symbol} | set(pal.by_symbol.keys())
    for f_idx, rows in enumerate(frames):
        if len(rows) != height:
            raise ValueError(
                f"{file_path}: frame {f_idx} has {len(rows)} rows, expected {height}"
            )
        for r_idx, row in enumerate(rows):
            if len(row) != width:
                raise ValueError(
                    f"{file_path}: frame {f_idx} row {r_idx} has length {len(row)}, expected {width}"
                )
            for c_idx, ch in enumerate(row):
                if ch not in valid_symbols:
                    raise ValueError(
                        f"{file_path}: frame {f_idx} ({c_idx},{r_idx}) unknown symbol '{ch}'"
                    )

    tags: list[str] = [
        t.strip() for t in headers.get("tags", "").split(",") if t.strip()
    ]
    fps: int | None = int(headers["fps"]) if "fps" in headers else None
    asset_type: str | None = headers.get("type") or None
    known_keys: set[str] = {"asset", "size", "palette", "tags", "frames", "fps", "type"}
    extra: dict[str, str] = {
        k: v for k, v in headers.items() if k not in known_keys
    }

    return PxtAsset(
        name=headers.get("asset", file_path.stem),
        width=width,
        height=height,
        palette_name=palette_name,
        tags=tags,
        frames=frames,
        asset_type=asset_type,
        fps=fps,
        extra_headers=extra,
    )


def write_pxt(asset: PxtAsset, path: Path | str) -> None:
    """Serialize a PxtAsset to disk."""
    out_path: Path = Path(path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    lines: list[str] = [
        f"# asset: {asset.name}",
        f"# size: {asset.width}x{asset.height}",
        f"# palette: {asset.palette_name}",
    ]
    if asset.asset_type:
        lines.append(f"# type: {asset.asset_type}")
    lines.append(f"# tags: {', '.join(asset.tags)}")
    lines.append(f"# frames: {len(asset.frames)}")
    if asset.fps is not None:
        lines.append(f"# fps: {asset.fps}")
    for k, v in asset.extra_headers.items():
        lines.append(f"# {k}: {v}")

    for idx, frame in enumerate(asset.frames):
        lines.append(f"--- frame {idx} ---")
        lines.extend(frame)

    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
