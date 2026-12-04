#!/usr/bin/env python3
"""
Builds all 28 Hollow Knight-scale vertical slice ASCII rooms (R0: r0_01..07, R1: r1_01..21).
Tile scale: 16x16 px (1 screen = 40x22.5 tiles at 640x360).
Physics reachability rules:
  - Normal jump height = 72 px (4.5 tiles) -> max vertical step <= 4 tiles.
  - Normal jump gap = 5 tiles -> standard jumps 3-5 tiles, dash (Flicker) gaps = 7 tiles.
  - Doors L/R are 2 tiles tall directly atop solid floor (#).
  - Doors U/D are 4 tiles wide; every U shaft has stepped climbable platforms (<= 4 tiles/step).
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "rooms" / "ascii"
# r1_02 D <-> r1_12 U is a one-way shortcut (D-066): hatches in both rooms, lever in r1_12.
# Persist id follows RoomBuilder marker names: "<room>/<type>_<x>_<y>".
CANAL_HATCH_LEVER = ("E5", 9, 3)
CANAL_HATCH_FLAG = f"r1_12/lever_{CANAL_HATCH_LEVER[1]}_{CANAL_HATCH_LEVER[2]}"


class RoomCanvas:
    def __init__(self, room_id: str, region: str, name: str, w: int, h: int, tags: str = "", doors: str = ""):
        self.room_id = room_id
        self.region = region
        self.name = name
        self.w = w
        self.h = h
        self.tags = tags if tags else region
        self.doors = doors
        self.entities: dict[str, str] = {}
        self.grid = [["." for _ in range(w)] for _ in range(h)]
        # Outer shell: top 1 row ceiling, bottom 2 rows floor, left/right 1 col walls
        self.fill_rect(0, 0, w - 1, 0, "#")
        self.fill_rect(0, h - 2, w - 1, h - 1, "#")
        self.fill_rect(0, 0, 0, h - 1, "#")
        self.fill_rect(w - 1, 0, w - 1, h - 1, "#")

    @property
    def floor_y(self) -> int:
        return self.h - 3

    def fill_rect(self, x1: int, y1: int, x2: int, y2: int, ch: str) -> None:
        for y in range(max(0, y1), min(self.h, y2 + 1)):
            for x in range(max(0, x1), min(self.w, x2 + 1)):
                self.grid[y][x] = ch

    def hline(self, x1: int, x2: int, y: int, ch: str = "#") -> None:
        self.fill_rect(x1, y, x2, y, ch)

    def vline(self, x: int, y1: int, y2: int, ch: str = "#") -> None:
        self.fill_rect(x, y1, x, y2, ch)

    def platform(self, x1: int, x2: int, y: int, ch: str = "=") -> None:
        self.hline(x1, x2, y, ch)

    def roof(self, x1: int, x2: int, y: int) -> None:
        self.hline(x1, x2, y, "m")

    def spikes(self, x1: int, x2: int, y: int) -> None:
        self.hline(x1, x2, y, "^")

    def pit_water(self, x1: int, x2: int, top_y: int) -> None:
        # Carves a deep-water pit into the bottom floor rows
        self.fill_rect(x1, top_y, x2, self.h - 2, "w")
        self.hline(x1, x2, self.h - 1, "#")

    def shallow_water(self, x1: int, x2: int, y: int) -> None:
        self.hline(x1, x2, y, "~")

    def door_l(self, floor_row: int) -> None:
        self.grid[floor_row - 1][0] = "L"
        self.grid[floor_row][0] = "L"
        self.fill_rect(1, floor_row - 2, 4, floor_row, ".")
        self.hline(0, 4, floor_row + 1, "#")

    def door_r(self, floor_row: int) -> None:
        self.grid[floor_row - 1][self.w - 1] = "R"
        self.grid[floor_row][self.w - 1] = "R"
        self.fill_rect(self.w - 5, floor_row - 2, self.w - 2, floor_row, ".")
        self.hline(self.w - 5, self.w - 1, floor_row + 1, "#")

    def door_u(self, x_start: int, drop_to_y: int | None = None) -> None:
        # 4 tiles wide U at row 0 + alternating stepped climbable ledges (=) every 4 rows
        for x in range(x_start, x_start + 4):
            self.grid[0][x] = "U"
        target_y = drop_to_y if drop_to_y is not None else self.floor_y
        y = 4
        side = 0
        while y < target_y - 1:
            if side % 2 == 0:
                self.platform(max(2, x_start - 3), min(self.w - 3, x_start + 1), y)
            else:
                self.platform(max(2, x_start + 2), min(self.w - 3, x_start + 6), y)
            y += 4
            side += 1

    def door_d(self, x_start: int) -> None:
        for x in range(x_start, x_start + 4):
            self.grid[self.h - 2][x] = "."
            self.grid[self.h - 1][x] = "D"
        # Ensure clean side floor beside D so landing never drops blindly
        self.hline(max(0, x_start - 5), x_start - 1, self.h - 2, "#")
        self.hline(x_start + 4, min(self.w - 1, x_start + 8), self.h - 2, "#")
        self.platform(x_start - 2, x_start + 5, self.h - 5, "=")

    def put_token(self, tok: str, entity_type: str, x: int, y: int) -> None:
        assert len(tok) == 2, f"Bad token {tok}"
        assert 1 <= x <= self.w - 3 and 1 <= y <= self.h - 2, f"{self.room_id}: {tok} out of bounds ({x},{y})"
        assert self.grid[y][x] == "." and self.grid[y][x + 1] == ".", (
            f"{self.room_id}: token {tok} collides at ({x},{y}) -> '{self.grid[y][x]}{self.grid[y][x+1]}'"
        )
        self.grid[y][x] = tok[0]
        self.grid[y][x + 1] = tok[1]
        self.entities[tok] = entity_type

    def put_p(self, x: int, y: int) -> None:
        assert self.grid[y][x] == "."
        self.grid[y][x] = "P"

    def put_altar(self, x: int, y: int) -> None:
        self.grid[y][x] = "A"

    def put_sconce(self, x: int, y: int) -> None:
        self.grid[y][x] = "o"

    def seal_gate(self, gate_tok: str, gate_target: str, gx: int, floor_y: int) -> None:
        # Builds a 2-tile tall corridor under solid # wall so player cannot jump over the Gate
        self.vline(gx, 1, floor_y - 2, "#")
        self.vline(gx + 1, 1, floor_y - 2, "#")
        self.put_token(gate_tok, f"gate:{gate_target}", gx, floor_y)

    def render(self) -> str:
        lines = [
            f"# room: {self.room_id}",
            f"# region: {self.region}",
            f"# name: {self.name}",
            f"# tags: {self.tags}",
            f"# doors: {self.doors}",
        ]
        if self.entities:
            ent_str = " ".join(f"{k}={v}" for k, v in self.entities.items())
            lines.append(f"# entities: {ent_str}")
        else:
            lines.append("# entities:")
        for row in self.grid:
            lines.append("".join(row))
        return "\n".join(lines) + "\n"


def build_r0() -> list[RoomCanvas]:
    rooms: list[RoomCanvas] = []

    # r0_01: Sexton's Chapel (56x26) — Atmospheric awakening shrine with vaulted rafters
    r = RoomCanvas("r0_01", "r0", "Sexton's Chapel", 56, 26, "r0", "R=r0_02:L")
    fy = r.floor_y
    r.door_r(fy)
    r.put_p(6, fy)
    r.put_sconce(12, fy)
    r.put_sconce(28, fy)
    # Tiered nave platforms teaching jump + double-tier exploration
    r.platform(16, 23, fy - 3)
    r.platform(26, 33, fy - 6)
    r.platform(36, 43, fy - 3)
    r.platform(19, 31, fy - 10)
    r.put_token("S1", "safe_point", 9, fy)
    r.put_token("S2", "safe_point", 45, fy)
    rooms.append(r)

    # r0_02: Fallen Bridge (128x36) — Monumental ruined viaduct over dark canal (upper + lower piers)
    r = RoomCanvas("r0_02", "r0", "Fallen Bridge", 128, 36, "r0", "L=r0_01:R  R=r0_03:L")
    fy = r.floor_y
    r.door_l(fy - 4)
    r.door_r(fy - 4)
    r.hline(1, 18, fy - 3, "#")
    r.fill_rect(1, fy - 2, 18, fy + 1, "#")
    r.hline(108, 126, fy - 3, "#")
    r.fill_rect(108, fy - 2, 126, fy + 1, "#")
    # Deep water gorge spans cols 19..107
    r.pit_water(19, 107, fy - 1)
    # Upper ruined bridge piers (3-5 tile gaps!)
    piers = [(23, 30, fy - 4), (34, 41, fy - 7), (46, 55, fy - 6), (60, 68, fy - 9), (73, 82, fy - 7), (87, 94, fy - 5), (99, 104, fy - 4)]
    for x1, x2, y in piers:
        r.fill_rect(x1, y, x2, y + 1, "#")
    # High broken bell-archway overhead (optional scenic high road)
    r.platform(36, 44, fy - 11)
    r.platform(48, 56, fy - 13)
    r.platform(61, 70, fy - 13)
    # Lower dangerous stone stepping pillars hovering just above water
    for x1, x2 in [(21, 25), (30, 35), (41, 46), (52, 57), (64, 69), (75, 81), (86, 92), (98, 103)]:
        r.platform(x1, x2, fy - 2)
    r.put_token("S1", "safe_point", 8, fy - 4)
    r.put_token("S2", "safe_point", 50, fy - 7)
    r.put_token("S3", "safe_point", 75, fy - 8)
    r.put_token("S4", "safe_point", 114, fy - 4)
    r.put_token("E1", "gutterling", 48, fy - 7)
    r.put_token("E2", "gutterling", 79, fy - 8)
    r.put_token("E3", "gutterling", 118, fy - 4)
    rooms.append(r)

    # r0_03: Pricket Rack (116x38) — 2-tier armory crypt with secret wall & upper gallery
    r = RoomCanvas("r0_03", "r0", "Pricket Rack", 116, 38, "r0", "L=r0_02:R  R=r0_04:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.put_sconce(14, fy)
    # Armory shrine holding The Pricket right past entrance
    r.put_token("E1", "pickup:pricket", 16, fy)
    # First cracked barricade (%) teaching Pricket slash (must break to advance east!)
    r.vline(28, 1, fy - 2, "#")
    r.grid[fy - 1][28] = "%"
    r.grid[fy][28] = "%"
    # Multi-tier crypt hall (east of first barricade): sunken floor + raised catwalk
    r.fill_rect(44, fy - 5, 58, fy - 4, "#")
    r.platform(36, 42, fy - 3)
    r.platform(61, 69, fy - 7)
    r.fill_rect(72, fy - 6, 86, fy - 5, "#")
    # Secret high ossuary attic behind 2nd breakable wall (%)
    r.platform(46, 56, fy - 10)
    r.platform(62, 74, fy - 12)
    r.fill_rect(78, fy - 13, 106, fy - 12, "#")
    r.vline(82, 1, fy - 16, "#")
    r.grid[fy - 15][82] = "%"
    r.grid[fy - 14][82] = "%"
    r.platform(88, 96, fy - 3)
    r.spikes(60, 68, fy)
    r.put_token("S1", "safe_point", 7, fy)
    r.put_token("S2", "safe_point", 52, fy)
    r.put_token("S3", "safe_point", 92, fy)
    r.put_token("E2", "gutterling", 38, fy)
    r.put_token("E3", "gutterling", 50, fy - 6)
    r.put_token("E4", "gutterling", 76, fy - 7)
    r.put_token("E5", "gutterling", 96, fy - 14)
    rooms.append(r)

    # r0_04: Rooftop Gutter (144x44) — Soaring gothic rooftops, spike pogo gauntlets & high Wax Shard
    r = RoomCanvas("r0_04", "r0", "Rooftop Gutter", 144, 44, "r0", "L=r0_03:R  R=r0_05:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # Rooftop gutter spike trenches across lower eaves
    r.spikes(18, 29, fy)
    r.platform(21, 25, fy - 4)
    r.fill_rect(32, fy - 4, 44, fy, "#")
    r.spikes(45, 58, fy)
    r.platform(49, 53, fy - 5)
    r.fill_rect(60, fy - 6, 74, fy, "#")
    # High bell-gables (upper rooftop route up to Wax Shard #1)
    r.platform(36, 42, fy - 8)
    r.platform(46, 54, fy - 12)
    r.platform(59, 68, fy - 15)
    r.fill_rect(72, fy - 17, 86, fy - 16, "#")
    # High Wax Shard spire pedestal at y = fy - 18
    r.put_token("E1", "pickup:wax_shard_1", 79, fy - 18)
    # Eastern descent over double spike moat & chimney roofs
    r.spikes(75, 92, fy)
    r.platform(78, 82, fy - 4)
    r.platform(86, 90, fy - 7)
    r.fill_rect(94, fy - 5, 108, fy, "#")
    r.spikes(109, 124, fy)
    r.platform(114, 119, fy - 4)
    r.fill_rect(126, fy - 3, 134, fy, "#")
    r.put_token("S1", "safe_point", 9, fy)
    r.put_token("S2", "safe_point", 38, fy - 5)
    r.put_token("S3", "safe_point", 66, fy - 7)
    r.put_token("S4", "safe_point", 101, fy - 6)
    r.put_token("S5", "safe_point", 137, fy)
    r.put_token("E2", "gloam_crow", 52, fy - 18)
    r.put_token("E3", "gloam_crow", 84, fy - 13)
    r.put_token("E4", "gloam_crow", 116, fy - 10)
    rooms.append(r)

    # r0_05: The Lychgate Hub (84x34) — Grand central hub sanctuary + Barge pier + drop shaft to r1_21
    r = RoomCanvas("r0_05", "r0", "The Lychgate", 84, 34, "r0, hub", "L=r0_04:R  R=r0_06:L  D=r1_21:U")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.put_altar(16, fy)
    r.put_sconce(12, fy)
    r.put_sconce(38, fy)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("E1", "npc_sexton", 24, fy)
    r.put_token("E2", "npc_engraver", 35, fy)
    # Canal pier with Funeral Barge dock
    r.put_token("E3", "funeral_barge", 49, fy)
    # Upper belfry viewing catwalk across hub ceiling
    r.platform(14, 24, fy - 4)
    r.platform(28, 40, fy - 7)
    r.platform(44, 56, fy - 7)
    r.platform(60, 72, fy - 4)
    # Vertical shaft at cols 64..67 dropping safely to r1_21
    r.door_d(64)
    r.put_token("S2", "safe_point", 73, fy)
    rooms.append(r)

    # r0_06: Gate Road (128x36) — Grand double-decked causeway + catacomb bypass leading to Sentinel
    r = RoomCanvas("r0_06", "r0", "Gate Road", 128, 36, "r0", "L=r0_05:R  R=r0_07:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # Split causeway: upper stone overpass (cols 24..96) & lower crypt tunnel underneath
    r.fill_rect(26, fy - 7, 94, fy - 6, "#")
    # Ramp up on the west
    r.platform(14, 21, fy - 3)
    r.platform(20, 25, fy - 6)
    # Ramp/drop on the east + breakable crypt barricade down below
    r.platform(97, 104, fy - 4)
    r.vline(90, fy - 5, fy - 2, "#")
    r.grid[fy - 1][90] = "%"
    r.grid[fy][90] = "%"
    r.spikes(44, 52, fy)
    r.platform(46, 50, fy - 3)
    r.spikes(72, 79, fy)
    r.platform(74, 77, fy - 3)
    r.put_token("S1", "safe_point", 7, fy)
    r.put_token("S2", "safe_point", 60, fy)
    r.put_token("S3", "safe_point", 112, fy)
    r.put_token("E1", "lychgate_guard", 62, fy - 8)
    r.put_token("E2", "pilgrim", 58, fy)
    r.put_token("E3", "gutterling", 34, fy)
    r.put_token("E4", "gloam_crow", 104, fy - 12)
    rooms.append(r)

    # r0_07: Sentinel's Arch (68x28) — Wide boss arena with twin 4-tile stone balconies (06 §5.1)
    r = RoomCanvas("r0_07", "r0", "Sentinel's Arch", 68, 28, "r0, boss", "L=r0_06:R  R=r1_01:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.platform(12, 22, fy - 4)
    r.platform(43, 53, fy - 4)
    r.seal_gate("E2", "E1", 61, fy)
    r.put_token("S1", "safe_point", 5, fy)
    r.put_token("E1", "boss_lychgate_sentinel", 38, fy)
    rooms.append(r)

    return rooms


def build_r1() -> list[RoomCanvas]:
    rooms: list[RoomCanvas] = []

    # r1_01: Rain Gate (132x38) — Stormy Necropolis entry; open sky at L door, terraced roofs & aqueduct
    r = RoomCanvas("r1_01", "r1", "Rain Gate", 132, 38, "r1, rain", "L=r0_07:R  R=r1_02:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.put_token("S1", "safe_point", 6, fy)
    # Courtyard gap at cols 1..15 is intentionally OPEN SKY so rain teaches itself immediately!
    r.roof(16, 25, fy - 4)
    r.roof(34, 43, fy - 4)
    r.fill_rect(48, fy - 5, 62, fy - 4, "#")
    r.platform(38, 46, fy - 3)
    # Upper aqueduct route with partial shelter & Weeping Statues
    r.roof(52, 60, fy - 9)
    r.platform(66, 76, fy - 7)
    r.roof(80, 90, fy - 9)
    r.fill_rect(94, fy - 6, 110, fy - 5, "#")
    r.roof(97, 107, fy - 10)
    # Lower sunken lane with spikes & roof shelter
    r.spikes(68, 76, fy)
    r.platform(70, 74, fy - 3)
    r.roof(113, 123, fy - 4)
    r.put_token("S2", "safe_point", 54, fy - 6)
    r.put_token("S3", "safe_point", 100, fy - 7)
    r.put_token("E1", "weeping_statue", 22, fy)
    r.put_token("E2", "gutterling", 40, fy)
    r.put_token("E3", "weeping_statue", 84, fy)
    r.put_token("E4", "weeping_statue", 102, fy - 7)
    r.put_token("E5", "gutterling", 118, fy)
    rooms.append(r)

    # r1_02: Mourner's Altar (64x30) — Sheltered stone pavilion + Altar 2 + D shaft to Canal Steps
    r = RoomCanvas("r1_02", "r1", "Mourner's Altar", 64, 30, "r1, rain", "L=r1_01:R  R=r1_03:L  D=r1_12:U")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.roof(14, 34, fy - 5)
    r.put_altar(24, fy)
    r.put_sconce(19, fy)
    r.put_sconce(29, fy)
    r.put_token("S1", "safe_point", 9, fy)
    r.door_d(46)
    # One-way: the floor hatch over D only opens from the canal side (lever in r1_12), D-066.
    r.put_token("E1", f"hatch:{CANAL_HATCH_FLAG}", 46, r.h - 2)
    r.put_token("S2", "safe_point", 55, fy)
    rooms.append(r)

    # r1_03: Low Graves I (140x42) — Terraced hillside graveyard: charging CoffinCrawlers & sniper CenserBearers
    r = RoomCanvas("r1_03", "r1", "Low Graves I", 140, 42, "r1, rain", "L=r1_02:R  R=r1_04:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.roof(10, 18, fy - 4)
    # Hillside terraces step eastwards
    r.fill_rect(26, fy - 4, 50, fy, "#")
    r.roof(32, 44, fy - 9)
    r.platform(20, 25, fy - 3)
    r.fill_rect(54, fy - 8, 84, fy - 7, "#")
    r.platform(47, 52, fy - 6)
    r.roof(60, 74, fy - 13)
    # Lower crypt tunnel underneath rows 54..84
    r.spikes(64, 73, fy)
    r.platform(66, 71, fy - 3)
    # Eastern descent terraces
    r.fill_rect(88, fy - 4, 114, fy, "#")
    r.roof(94, 108, fy - 9)
    r.spikes(116, 124, fy)
    r.platform(118, 122, fy - 4)
    r.put_token("S1", "safe_point", 7, fy)
    r.put_token("S2", "safe_point", 57, fy - 9)
    r.put_token("S3", "safe_point", 96, fy - 5)
    r.put_token("S4", "safe_point", 129, fy)
    r.put_token("E1", "coffin_crawler", 36, fy - 5)
    r.put_token("E2", "censer_bearer", 70, fy - 9)
    r.put_token("E3", "gutterling", 60, fy)
    r.put_token("E4", "coffin_crawler", 102, fy - 5)
    rooms.append(r)

    # r1_04: Low Graves II (136x48) — Multi-tier Coffin Lift complex (dual vertical elevators)
    r = RoomCanvas("r1_04", "r1", "Low Graves II", 136, 48, "r1, rain", "L=r1_03:R  R=r1_05:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # 1st Coffin Lift at x=22 ascends to mid gallery (y = fy - 8) and upper mausoleum roof (y = fy - 15)
    r.put_token("E1", "coffin_lift:14", 22, fy)
    r.roof(16, 28, fy - 19)
    r.fill_rect(28, fy - 9, 64, fy - 8, "#")
    r.roof(34, 48, fy - 14)
    # High balcony from upper lift stop
    r.platform(28, 38, fy - 16)
    r.fill_rect(44, fy - 17, 88, fy - 16, "#")
    r.roof(56, 72, fy - 22)
    # 2nd Coffin Lift on eastern chasm (carrying over spike abyss + up to east catwalk)
    r.spikes(68, 92, fy)
    r.platform(74, 80, fy - 4)
    r.put_token("E2", "coffin_lift:12", 98, fy)
    r.fill_rect(104, fy - 9, 122, fy - 8, "#")
    r.platform(104, 112, fy - 4)
    r.roof(108, 120, fy - 14)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 42, fy - 10)
    r.put_token("S3", "safe_point", 64, fy - 18)
    r.put_token("S4", "safe_point", 128, fy)
    r.put_token("E3", "censer_bearer", 56, fy - 10)
    r.put_token("E4", "coffin_crawler", 74, fy - 18)
    r.put_token("E5", "weeping_statue", 112, fy - 10)
    rooms.append(r)

    # r1_05: Low Graves III (144x42) — Stormy spike/water canyon + dual routes
    r = RoomCanvas("r1_05", "r1", "Low Graves III", 144, 42, "r1, rain", "L=r1_04:R  R=r1_06:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # Lower spike & water gorge
    r.spikes(18, 30, fy)
    r.platform(22, 27, fy - 4)
    r.pit_water(34, 62, fy - 1)
    r.roof(36, 44, fy - 5)
    r.platform(48, 56, fy - 3)
    r.fill_rect(64, fy - 5, 84, fy, "#")
    r.roof(68, 80, fy - 10)
    # Upper stormy sky-arches across the entire canyon
    r.platform(26, 36, fy - 8)
    r.platform(41, 51, fy - 11)
    r.roof(55, 65, fy - 13)
    r.platform(70, 82, fy - 13)
    r.platform(87, 98, fy - 10)
    # Eastern grave pit before Bell-house
    r.spikes(88, 114, fy)
    r.platform(92, 98, fy - 4)
    r.roof(102, 110, fy - 6)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 72, fy - 6)
    r.put_token("S3", "safe_point", 122, fy)
    r.put_token("E1", "coffin_crawler", 74, fy - 6)
    r.put_token("E2", "censer_bearer", 76, fy - 14)
    r.put_token("E3", "weeping_statue", 128, fy)
    rooms.append(r)

    # r1_06: Collapsed Bell-house (76x36) — Ruined belfry spire shelter holding Grout + rafters
    r = RoomCanvas("r1_06", "r1", "Collapsed Bell-house", 76, 36, "r1", "L=r1_05:R  R=r1_07:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.put_sconce(22, fy)
    r.put_sconce(52, fy)
    # High collapsed belfry rafters (Grout refuses to climb up there!)
    r.platform(16, 26, fy - 4)
    r.platform(30, 46, fy - 8)
    r.platform(50, 60, fy - 4)
    r.platform(34, 42, fy - 12)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("E1", "npc_grout", 37, fy)
    r.put_token("S2", "safe_point", 66, fy)
    rooms.append(r)

    # r1_07: Crow Field (72x28) — Wide moonlit storm arena for Snuffer #1 -> drops Flicker (`dash`)
    r = RoomCanvas("r1_07", "r1", "Crow Field", 72, 28, "r1, rain, boss", "L=r1_06:R  R=r1_08:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.roof(14, 24, fy - 5)
    r.roof(40, 50, fy - 5)
    r.seal_gate("E2", "E1", 65, fy)
    r.put_token("S1", "safe_point", 6, fy)
    r.put_token("E1", "boss_snuffer_1", 34, fy)
    r.put_token("E3", "pickup:dash", 55, fy)
    rooms.append(r)

    # r1_08: Sunken Rows I (152x42) — Flicker Dash Gauntlet (7-tile chasms + aerial crow bridges)
    r = RoomCanvas("r1_08", "r1", "Sunken Rows I", 152, 42, "r1, rain", "L=r1_07:R  R=r1_09:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # Chasm 1: 7 tiles water (cols 18..24)
    r.pit_water(18, 24, fy - 1)
    r.fill_rect(25, fy - 2, 36, fy + 1, "#")
    r.roof(27, 34, fy - 6)
    # Chasm 2: 7 tiles spike/water abyss (cols 37..43)
    r.pit_water(37, 43, fy - 1)
    r.fill_rect(44, fy - 4, 58, fy, "#")
    # Chasm 3: elevated 7-tile leap (cols 59..65) to pillar (66..76)
    r.pit_water(59, 65, fy - 1)
    r.fill_rect(66, fy - 6, 76, fy, "#")
    r.roof(68, 75, fy - 11)
    # Dual high/low dash corridor (cols 77..136)
    r.pit_water(77, 114, fy - 1)
    r.platform(84, 90, fy - 6)
    r.platform(98, 105, fy - 8)
    r.platform(115, 122, fy - 5)
    # High aerial dash route
    r.platform(79, 86, fy - 12)
    r.platform(94, 101, fy - 14)
    r.platform(109, 116, fy - 11)
    r.fill_rect(126, fy - 2, 138, fy, "#")
    r.roof(128, 136, fy - 6)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 50, fy - 5)
    r.put_token("S3", "safe_point", 70, fy - 7)
    r.put_token("S4", "safe_point", 130, fy - 3)
    r.put_token("E1", "gloam_crow", 40, fy - 10)
    r.put_token("E2", "weeping_statue", 72, fy - 7)
    r.put_token("E3", "gloam_crow", 96, fy - 13)
    r.put_token("E4", "weeping_statue", 142, fy)
    rooms.append(r)

    # r1_09: Sunken Rows II (148x48) — 3-tier flooded necropolis + sealed Beeswax Ring vault behind Gloam Veil
    r = RoomCanvas("r1_09", "r1", "Sunken Rows II", 148, 48, "r1, rain", "L=r1_08:R  R=r1_10:L  D=r1_13:U")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # Lower flooded vault with stepped islands & 7-tile dash gaps
    r.pit_water(18, 46, fy - 1)
    r.fill_rect(26, fy - 3, 33, fy, "#")
    r.fill_rect(47, fy - 3, 62, fy, "#")
    r.roof(49, 59, fy - 7)
    r.pit_water(63, 98, fy - 1)
    r.fill_rect(71, fy - 4, 80, fy, "#")
    r.fill_rect(88, fy - 3, 95, fy, "#")
    # High vaulted ceiling sanctum housing Beeswax Ring #1 behind an enclosed Gloam Veil chamber!
    r.platform(36, 44, fy - 7)
    r.platform(46, 54, fy - 11)
    r.fill_rect(56, fy - 14, 90, fy - 13, "#")
    r.roof(58, 70, fy - 19)
    # Enclosed vault at cols 72..90 rows fy-20..fy-14 sealed by 2 G tiles at col 72
    r.hline(72, 90, fy - 20, "#")
    r.vline(90, fy - 20, fy - 14, "#")
    r.vline(72, fy - 19, fy - 17, "#")
    r.grid[fy - 16][72] = "G"
    r.grid[fy - 15][72] = "G"
    r.put_token("E3", "pickup:beeswax_ring_1", 81, fy - 15)
    # Eastern descent + drop shaft D=r1_13:U
    r.door_d(118)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 53, fy - 4)
    r.put_token("S3", "safe_point", 64, fy - 15)
    r.put_token("S4", "safe_point", 106, fy)
    r.put_token("S5", "safe_point", 136, fy)
    r.put_token("E1", "weeping_statue", 56, fy - 4)
    r.put_token("E2", "gloam_crow", 80, fy - 9)
    r.put_token("E4", "weeping_statue", 108, fy)
    rooms.append(r)

    # r1_10: Sunken Rows III (144x46) — Grand crossroads: upper catwalk, D=r1_14:U shaft, & 2x BreakableWall -> r1_11
    r = RoomCanvas("r1_10", "r1", "Sunken Rows III", 144, 46, "r1, rain", "L=r1_09:R  R=r1_11:L  D=r1_14:U")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # Main lower crossing + mid-level stone catwalks
    r.spikes(22, 34, fy)
    r.platform(25, 31, fy - 4)
    r.fill_rect(38, fy - 5, 68, fy - 4, "#")
    r.roof(44, 60, fy - 10)
    r.platform(30, 36, fy - 3)
    # Second tier upper gallery
    r.platform(46, 56, fy - 14)
    r.fill_rect(62, fy - 14, 96, fy - 13, "#")
    r.roof(72, 88, fy - 19)
    r.platform(98, 108, fy - 10)
    r.platform(108, 118, fy - 5)
    # Drop shaft D=r1_14:U at cols 112..115
    r.door_d(112)
    # Eastern secret breakable wall (`%` x2) concealing exit R -> r1_11!
    r.vline(136, 1, fy - 2, "#")
    r.grid[fy - 1][136] = "%"
    r.grid[fy][136] = "%"
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 50, fy - 6)
    r.put_token("S3", "safe_point", 80, fy - 15)
    r.put_token("S4", "safe_point", 126, fy)
    r.put_token("E1", "pilgrim", 56, fy - 6)
    r.put_token("E2", "weeping_statue", 78, fy)
    r.put_token("E3", "lychgate_guard", 82, fy - 15)
    rooms.append(r)

    # r1_11: Forgotten Crypt (96x34) — Subterranean secret crypt; 1 gloam_rat swarm + Ember Shot dais + upper loop
    r = RoomCanvas("r1_11", "r1", "Forgotten Crypt", 96, 34, "r1, secret", "L=r1_10:R")
    fy = r.floor_y
    r.door_l(fy)
    r.put_sconce(16, fy)
    r.put_sconce(64, fy)
    # Entry dash over crypt spike pit
    r.spikes(22, 31, fy)
    r.platform(24, 29, fy - 4)
    # Vaulted crypt dais guarded by Gloam Rat swarm (exactly 1 E token -> 4 rats)
    r.fill_rect(42, fy - 3, 78, fy, "#")
    r.put_token("E2", "gloam_rat", 48, fy - 4)
    r.put_token("E1", "pickup:spell_shot", 68, fy - 4)
    # Scenic upper vault rafter path looping back west
    r.platform(70, 82, fy - 7)
    r.platform(52, 64, fy - 9)
    r.platform(34, 46, fy - 9)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 86, fy)
    rooms.append(r)

    # r1_12: Canal Steps (100x54) — Monumental 3-story subterranean canal tower down to Funeral Barge
    r = RoomCanvas("r1_12", "r1", "Canal Steps", 100, 54, "r1", "U=r1_02:D  R=r1_13:L")
    fy = r.floor_y
    r.door_r(fy)
    r.door_u(12, fy)
    # Hatch under U=r1_02:D + its lever on the first climbing ledge (D-066).
    r.put_token("E4", f"hatch:{CANAL_HATCH_FLAG}", 12, 1)
    r.put_token(CANAL_HATCH_LEVER[0], "lever", CANAL_HATCH_LEVER[1], CANAL_HATCH_LEVER[2])
    # Upper & middle brick canal stone tiers spiraling down from U=r1_02:D
    r.fill_rect(26, 12, 86, 13, "#")
    r.platform(18, 25, 16)
    r.fill_rect(14, 24, 72, 25, "#")
    r.platform(74, 84, 20)
    r.platform(20, 32, 29)
    r.fill_rect(28, 36, 86, 37, "#")
    r.platform(82, 92, 42)
    r.platform(72, 80, 46)
    # Canal deep & shallow water basins below
    r.pit_water(60, 74, fy - 1)
    r.platform(63, 71, fy - 3)
    r.shallow_water(18, 48, fy)
    r.put_sconce(16, fy - 1)
    r.put_sconce(52, fy)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 48, 23)
    r.put_token("S3", "safe_point", 88, fy)
    r.put_token("E1", "funeral_barge", 34, fy - 1)
    r.put_token("E2", "gutterling", 44, 11)
    r.put_token("E3", "censer_bearer", 56, 35)
    rooms.append(r)

    # r1_13: Epitaph Market (96x50) — Multi-story underground market stalls + Charcoal Scribe + climb to r1_09
    r = RoomCanvas("r1_13", "r1", "Epitaph Market", 96, 50, "r1", "L=r1_12:R  U=r1_09:D")
    fy = r.floor_y
    r.door_l(fy)
    r.door_u(68, fy)
    # Market scaffolding tiers climbing to U
    r.put_sconce(28, fy)
    r.put_sconce(44, fy)
    r.put_token("E1", "npc_scribe", 36, fy)
    r.fill_rect(14, fy - 9, 54, fy - 8, "#")
    r.platform(10, 16, fy - 4)
    r.platform(48, 56, fy - 5)
    r.fill_rect(24, fy - 18, 66, fy - 17, "#")
    r.platform(56, 65, fy - 13)
    r.platform(16, 25, fy - 14)
    r.fill_rect(12, fy - 27, 56, fy - 26, "#")
    r.platform(48, 58, fy - 22)
    r.platform(58, 68, fy - 31)
    r.platform(46, 55, fy - 35)
    r.put_token("S1", "safe_point", 7, fy)
    r.put_token("S2", "safe_point", 30, fy - 10)
    r.put_token("S3", "safe_point", 40, fy - 19)
    r.put_token("E2", "gutterling", 44, fy - 10)
    r.put_token("E3", "coffin_crawler", 38, fy - 28)
    rooms.append(r)

    # r1_14: High Mausoleums I (152x54) — Showstopper mega-mausoleum: dual long CoffinLifts + 3 vertical tiers
    r = RoomCanvas("r1_14", "r1", "High Mausoleums I", 152, 54, "r1, rain", "U=r1_10:D  R=r1_15:L")
    fy = r.floor_y
    r.door_r(fy)
    r.door_u(14, fy)
    # Grand vertical lift shaft on the west (x=28) rising 20 tiles + eastern lift at x=116
    r.put_token("E1", "coffin_lift:18", 28, fy)
    r.fill_rect(34, fy - 10, 82, fy - 9, "#")
    r.roof(44, 62, fy - 15)
    r.fill_rect(34, fy - 22, 92, fy - 21, "#")
    r.roof(50, 70, fy - 27)
    r.fill_rect(42, fy - 33, 108, fy - 32, "#")
    r.platform(34, 42, fy - 28)
    r.roof(64, 84, fy - 38)
    # Lower flooded & spiked nave under cols 46..106
    r.spikes(52, 68, fy)
    r.platform(56, 64, fy - 4)
    r.pit_water(84, 106, fy - 1)
    r.platform(92, 98, fy - 4)
    # Eastern descent tower with 2nd CoffinLift
    r.put_token("E3", "coffin_lift:14", 116, fy)
    r.fill_rect(122, fy - 11, 144, fy - 10, "#")
    r.roof(126, 138, fy - 16)
    r.platform(122, 130, fy - 5)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 42, fy - 11)
    r.put_token("S3", "safe_point", 60, fy - 23)
    r.put_token("S4", "safe_point", 76, fy - 34)
    r.put_token("S5", "safe_point", 136, fy)
    r.put_token("E2", "gloam_rat", 72, fy)
    r.put_token("E4", "censer_bearer", 76, fy - 11)
    r.put_token("E5", "weeping_statue", 64, fy - 23)
    r.put_token("E6", "coffin_crawler", 86, fy - 34)
    rooms.append(r)

    # r1_15: High Mausoleums II (152x44) — Stormy sky-viaduct: dash gaps + scarce roofs + sniper towers
    r = RoomCanvas("r1_15", "r1", "High Mausoleums II", 152, 44, "r1, rain", "L=r1_14:R  R=r1_16:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.spikes(18, 42, fy)
    r.platform(21, 27, fy - 4)
    r.roof(32, 38, fy - 6)
    r.fill_rect(44, fy - 6, 62, fy, "#")
    r.roof(47, 58, fy - 11)
    # Sky bridges (7-tile dash gaps over lower spike canyon)
    r.spikes(63, 126, fy)
    r.fill_rect(68, fy - 9, 78, fy - 8, "#")
    r.fill_rect(86, fy - 12, 98, fy - 11, "#")
    r.roof(88, 96, fy - 17)
    r.fill_rect(106, fy - 9, 118, fy - 8, "#")
    r.roof(109, 116, fy - 14)
    # Safe low stepping stones in spike pit for recovery/alternative climb
    r.platform(70, 75, fy - 4)
    r.platform(88, 95, fy - 4)
    r.platform(108, 115, fy - 4)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 52, fy - 7)
    r.put_token("S3", "safe_point", 92, fy - 13)
    r.put_token("S4", "safe_point", 136, fy)
    r.put_token("E1", "censer_bearer", 55, fy - 7)
    r.put_token("E2", "gloam_crow", 78, fy - 15)
    r.put_token("E3", "censer_bearer", 112, fy - 10)
    r.put_token("E4", "gloam_crow", 128, fy - 11)
    rooms.append(r)

    # r1_16: High Mausoleums III (148x48) — Twin-spire mausoleum leading up to Wax Shard #2
    r = RoomCanvas("r1_16", "r1", "High Mausoleums III", 148, 48, "r1, rain", "L=r1_15:R  R=r1_17:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.roof(14, 26, fy - 5)
    # Central courtyard + twin spire climb to Wax Shard #2
    r.fill_rect(34, fy - 5, 58, fy - 4, "#")
    r.platform(26, 32, fy - 3)
    r.roof(40, 52, fy - 10)
    # West spire ascent
    r.platform(36, 44, fy - 14)
    r.platform(48, 56, fy - 18)
    r.fill_rect(60, fy - 20, 86, fy - 19, "#")
    r.roof(68, 80, fy - 25)
    r.put_token("E3", "pickup:wax_shard_2", 74, fy - 21)
    # East wing (Coffin Crawlers + Weeping Statues + spike pit under east arch)
    r.spikes(74, 96, fy)
    r.platform(78, 84, fy - 4)
    r.platform(89, 94, fy - 4)
    r.fill_rect(98, fy - 6, 126, fy - 5, "#")
    r.roof(104, 118, fy - 11)
    r.put_token("S1", "safe_point", 7, fy)
    r.put_token("S2", "safe_point", 44, fy - 6)
    r.put_token("S3", "safe_point", 64, fy - 21)
    r.put_token("S4", "safe_point", 136, fy)
    r.put_token("E1", "coffin_crawler", 46, fy - 6)
    r.put_token("E2", "weeping_statue", 112, fy - 7)
    r.put_token("E4", "coffin_crawler", 110, fy)
    rooms.append(r)

    # r1_17: High Mausoleums IV (160x52) — Fortress Gauntlet: locked east Gate -> ascend upper keep -> Sigil + Lever!
    r = RoomCanvas("r1_17", "r1", "High Mausoleums IV", 160, 52, "r1, rain", "L=r1_16:R  R=r1_18:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # East exit sealed by Gate E4 controlled by Lever E3 atop upper parapet!
    r.seal_gate("E4", "E3", 148, fy)
    # Lower fortress floor with guards and ascent ramp
    r.roof(16, 30, fy - 5)
    r.spikes(44, 60, fy)
    r.platform(48, 56, fy - 4)
    r.fill_rect(64, fy - 6, 104, fy - 5, "#")
    r.platform(57, 63, fy - 3)
    r.roof(70, 86, fy - 11)
    # Climb tower -> middle tier (cols 30..136) -> upper keep parapet (cols 60..142)
    r.platform(92, 102, fy - 14)
    r.fill_rect(44, fy - 17, 134, fy - 16, "#")
    r.roof(52, 68, fy - 22)
    r.platform(34, 42, fy - 14)
    # High west spire holding Sigil of the Grave-Seer
    r.platform(46, 54, fy - 25)
    r.fill_rect(20, fy - 29, 44, fy - 28, "#")
    r.roof(24, 38, fy - 34)
    r.put_token("E2", "pickup:sigil_grave_seer", 31, fy - 30)
    # High east parapet holding Lever E3 (pulling opens Gate E4 far below)
    r.platform(80, 92, fy - 21)
    r.fill_rect(96, fy - 26, 138, fy - 25, "#")
    r.roof(116, 132, fy - 31)
    r.put_token("E3", "lever", 126, fy - 27)
    r.put_token("S1", "safe_point", 8, fy)
    r.put_token("S2", "safe_point", 76, fy - 7)
    r.put_token("S3", "safe_point", 58, fy - 18)
    r.put_token("S4", "safe_point", 104, fy - 27)
    r.put_token("S5", "safe_point", 142, fy)
    r.put_token("E1", "lychgate_guard", 82, fy - 7)
    r.put_token("E5", "censer_bearer", 92, fy - 18)
    r.put_token("E6", "lychgate_guard", 112, fy - 27)
    rooms.append(r)

    # r1_18: Hilltop Altar (68x30) — Quiet storm sanctuary + Altar 3 before Gravewarden
    r = RoomCanvas("r1_18", "r1", "Hilltop Altar", 68, 30, "r1, rain", "L=r1_17:R  R=r1_19:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.roof(20, 44, fy - 5)
    r.put_altar(32, fy)
    r.put_sconce(26, fy)
    r.put_sconce(38, fy)
    r.platform(14, 22, fy - 4)
    r.platform(44, 52, fy - 4)
    r.put_token("S1", "safe_point", 9, fy)
    r.put_token("S2", "safe_point", 56, fy)
    rooms.append(r)

    # r1_19: The Open Grave (84x32) — Epic 3-tier Gravewarden cemetery arena (0 / 3 / 6 tiles, 2 roofs)
    r = RoomCanvas("r1_19", "r1", "The Open Grave", 84, 32, "r1, rain, boss", "L=r1_18:R  R=r1_20:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    # 0 tile floor + 3-tile stone mausoleum shelters + 6-tile high catwalk beam (06 §5.2)
    r.roof(14, 26, fy - 3)
    r.roof(52, 64, fy - 3)
    r.platform(32, 46, fy - 6)
    r.seal_gate("E2", "E1", 76, fy)
    r.put_token("S1", "safe_point", 6, fy)
    r.put_token("E1", "boss_gravewarden", 44, fy)
    rooms.append(r)

    # r1_20: Bell Shard Shrine (64x28) — Sacred vaulted chamber; Bell Shard 1 + Ignite + 2x GloamVeil (G)
    r = RoomCanvas("r1_20", "r1", "Bell Shard Shrine", 64, 28, "r1", "L=r1_19:R  R=r1_21:L")
    fy = r.floor_y
    r.door_l(fy)
    r.door_r(fy)
    r.put_sconce(16, fy)
    r.put_sconce(38, fy)
    r.fill_rect(18, fy - 2, 42, fy, "#")
    r.platform(12, 17, fy - 2)
    r.platform(43, 47, fy - 2)
    r.put_token("E1", "pickup:bell_shard_1", 24, fy - 3)
    r.put_token("E2", "pickup:ignite", 34, fy - 3)
    # Exactly 2 stacked GloamVeil blocks sealing east door R under solid masonry
    r.vline(52, 1, fy - 2, "#")
    r.grid[fy - 1][52] = "G"
    r.grid[fy][52] = "G"
    r.put_token("S1", "safe_point", 6, fy)
    rooms.append(r)

    # r1_21: Veiled Shortcut (96x54) — Vertical shaft connecting R1 end back up to Hub (`r0_05:D`)
    # East half (cols >= 42) climbs safely all the way to U (zero softlock if dropped early from r0_05!).
    # West door `L=r1_20:R` is sealed by a tall GloamVeil barrier (cols 22) until burned with Ignite!
    r = RoomCanvas("r1_21", "r1", "Veiled Shortcut", 96, 54, "r1", "L=r1_20:R  U=r0_05:D")
    fy = r.floor_y
    r.door_l(fy)
    r.door_u(56, fy)
    r.vline(22, 1, fy - 5, "#")
    for gy in range(fy - 4, fy + 1):
        r.grid[gy][22] = "G"
    # Stepped gothic climb platforms rising gracefully from floor up to U=r0_05:D
    r.fill_rect(36, fy - 10, 84, fy - 9, "#")
    r.platform(28, 35, fy - 5)
    r.fill_rect(30, fy - 20, 74, fy - 19, "#")
    r.platform(76, 86, fy - 14)
    r.fill_rect(40, fy - 30, 84, fy - 29, "#")
    r.platform(30, 38, fy - 25)
    r.platform(46, 58, fy - 34)
    r.platform(56, 68, fy - 38)
    r.platform(46, 56, fy - 42)
    r.platform(58, 66, fy - 46)
    r.put_sconce(12, fy)
    r.put_sconce(60, fy)
    r.put_token("S1", "safe_point", 7, fy)
    r.put_token("S2", "safe_point", 50, fy)
    # Hot Wax (`wall_cling`) — slice finale reward on the r1_20 side of the veil (the east half is open
    # from the hub via r0_05 D, so it would be reachable before Gravewarden). Optional, gates nothing (D-077)
    r.put_token("E1", "pickup:wall_cling", 16, fy)
    rooms.append(r)

    return rooms


# The lower loop runs WEST from under r1_10 back toward the hub (r1_21 U = r0_05 D), so its rooms are
# authored east-facing below and mirrored here: L<->R doors swap, tokens keep their reading order.
# The room comments above describe the pre-mirror layout ("west" there means east in game). D-067.
LOWER_LOOP_MIRRORED = {f"r1_{n}" for n in range(14, 22)}


def mirror_room(rc: RoomCanvas) -> None:
    tokens = []
    for y, row in enumerate(rc.grid):
        x = 0
        while x < rc.w - 1:
            pair = row[x] + row[x + 1]
            if pair in rc.entities:
                tokens.append((pair, x, y))
                x += 2
            else:
                x += 1
    swap = {"L": "R", "R": "L"}
    rc.grid = [[swap.get(c, c) for c in reversed(row)] for row in rc.grid]
    for pair, x, y in tokens:
        nx = rc.w - 2 - x
        rc.grid[y][nx] = pair[0]
        rc.grid[y][nx + 1] = pair[1]
    parts = []
    for part in rc.doors.split():
        own, target = part.split("=")
        troom, tdoor = target.split(":")
        if troom in LOWER_LOOP_MIRRORED:
            tdoor = swap.get(tdoor, tdoor)
        parts.append(f"{swap.get(own, own)}={troom}:{tdoor}")
    rc.doors = "  ".join(parts)


def main() -> None:
    all_rooms = build_r0() + build_r1()
    for rc in all_rooms:
        if rc.room_id in LOWER_LOOP_MIRRORED:
            mirror_room(rc)
    assert len(all_rooms) == 28, f"Expected 28 rooms, got {len(all_rooms)}"
    total_w = 0
    mega_count = 0
    for rc in all_rooms:
        out_dir = ROOT / rc.region
        out_dir.mkdir(parents=True, exist_ok=True)
        path = out_dir / f"{rc.room_id}.txt"
        path.write_text(rc.render(), encoding="utf-8")
        total_w += rc.w
        if rc.w >= 120:
            mega_count += 1
        print(f"Wrote {rc.room_id:6s} ({rc.w:3d}x{rc.h:2d}, {rc.w/40.0:.1f}x{rc.h/22.5:.1f} screens) entities={len(rc.entities)}")
    print(f"Done: 28 rooms, avg_width={total_w/28.0:.1f} tiles, >=120-wide mega-rooms={mega_count}")


if __name__ == "__main__":
    main()
