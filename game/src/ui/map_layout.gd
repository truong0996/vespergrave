class_name MapLayout
extends RefCounted
## Proportional vertical-slice charcoal map layout for all 28 R0 + R1 rooms (04 §5, 05 §5).
## Each room's `rect` uses screen units (1.0 x 1.0 = 40x22.5 tiles) matching its real `.txt` size,
## laid out without overlaps across upper track (y~0), canal sub-level (y~2.4), and lower loop (y~5.1).
## U/D neighbours sit under their door's real column; the lower loop runs west (rooms mirrored, D-067).
## Two links are longer than the rooms between them and are drawn as TUNNELS instead of being faked.

const CELLS: Dictionary = {
	# Top track left-to-right: R0 (r0_01..07) -> R1 upper (r1_01..11)
	"r0_01": {"pos": Vector2i(0, 0), "rect": Rect2(0.0, 0.5, 1.4, 1.2), "region": "r0", "links": ["R"], "marks": []},
	"r0_02": {"pos": Vector2i(1, 0), "rect": Rect2(1.6, 0.3, 3.2, 1.6), "region": "r0", "links": ["L", "R"], "marks": []},
	"r0_03": {"pos": Vector2i(2, 0), "rect": Rect2(5.0, 0.2, 2.9, 1.7), "region": "r0", "links": ["L", "R"], "marks": []},
	"r0_04": {"pos": Vector2i(3, 0), "rect": Rect2(8.1, 0.0, 3.6, 2.0), "region": "r0", "links": ["L", "R"], "marks": ["secret"]},
	"r0_05": {"pos": Vector2i(4, 0), "rect": Rect2(11.9, 0.4, 2.1, 1.5), "region": "r0", "links": ["L", "R", "D"], "marks": ["altar", "npc", "barge"]},
	"r0_06": {"pos": Vector2i(5, 0), "rect": Rect2(14.2, 0.3, 3.2, 1.6), "region": "r0", "links": ["L", "R"], "marks": []},
	"r0_07": {"pos": Vector2i(6, 0), "rect": Rect2(17.6, 0.6, 1.7, 1.2), "region": "r0", "links": ["L", "R"], "marks": ["boss"]},
	"r1_01": {"pos": Vector2i(7, 0), "rect": Rect2(19.5, 0.2, 3.3, 1.7), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_02": {"pos": Vector2i(8, 0), "rect": Rect2(23.0, 0.5, 1.6, 1.3), "region": "r1", "links": ["L", "R", "D"], "marks": ["altar"]},
	"r1_03": {"pos": Vector2i(9, 0), "rect": Rect2(24.8, 0.1, 3.5, 1.9), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_04": {"pos": Vector2i(10, 0), "rect": Rect2(28.5, 0.0, 3.4, 2.1), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_05": {"pos": Vector2i(11, 0), "rect": Rect2(32.1, 0.1, 3.6, 1.9), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_06": {"pos": Vector2i(12, 0), "rect": Rect2(35.9, 0.3, 1.9, 1.6), "region": "r1", "links": ["L", "R"], "marks": ["npc"]},
	"r1_07": {"pos": Vector2i(13, 0), "rect": Rect2(38.0, 0.6, 1.8, 1.2), "region": "r1", "links": ["L", "R"], "marks": ["boss"]},
	"r1_08": {"pos": Vector2i(14, 0), "rect": Rect2(40.0, 0.1, 3.8, 1.9), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_09": {"pos": Vector2i(15, 0), "rect": Rect2(44.0, 0.0, 3.7, 2.1), "region": "r1", "links": ["L", "R", "D"], "marks": []},
	"r1_10": {"pos": Vector2i(16, 0), "rect": Rect2(47.9, 0.0, 3.6, 2.0), "region": "r1", "links": ["L", "R", "D"], "marks": ["secret"]},
	"r1_11": {"pos": Vector2i(17, 0), "rect": Rect2(51.7, 0.4, 2.4, 1.5), "region": "r1", "links": ["L"], "marks": ["secret"]},
	# Sub-level canal (Row 1): Funeral Barge + Charcoal Scribe
	"r1_12": {"pos": Vector2i(8, 1), "rect": Rect2(23.85, 2.4, 2.5, 2.4), "region": "r1", "links": ["U", "R"], "marks": ["barge"]},
	"r1_13": {"pos": Vector2i(15, 1), "rect": Rect2(26.55, 2.4, 2.4, 2.2), "region": "r1", "links": ["L", "U"], "marks": ["npc"]},
	# Lower mausoleum loop: r1_14 under r1_10 D, then west back toward the Lychgate hub (Row 2)
	"r1_21": {"pos": Vector2i(4, 2), "rect": Rect2(26.6, 5.1, 2.4, 2.4), "region": "r1", "links": ["R", "U"], "marks": []},
	"r1_20": {"pos": Vector2i(7, 2), "rect": Rect2(29.2, 5.6, 1.6, 1.2), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_19": {"pos": Vector2i(9, 2), "rect": Rect2(31.0, 5.5, 2.1, 1.4), "region": "r1", "links": ["L", "R"], "marks": ["boss"]},
	"r1_18": {"pos": Vector2i(11, 2), "rect": Rect2(33.3, 5.6, 1.7, 1.3), "region": "r1", "links": ["L", "R"], "marks": ["altar"]},
	"r1_17": {"pos": Vector2i(13, 2), "rect": Rect2(35.2, 5.1, 4.0, 2.3), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_16": {"pos": Vector2i(14, 2), "rect": Rect2(39.4, 5.2, 3.7, 2.1), "region": "r1", "links": ["L", "R"], "marks": ["secret"]},
	"r1_15": {"pos": Vector2i(15, 2), "rect": Rect2(43.3, 5.3, 3.8, 2.0), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_14": {"pos": Vector2i(16, 2), "rect": Rect2(47.3, 5.1, 3.8, 2.4), "region": "r1", "links": ["U", "L"], "marks": []},
}


## Long vertical links drawn as dashed tunnels (screen units, door to door).
const TUNNELS: Array[Dictionary] = [
	{"rooms": ["r1_13", "r1_09"], "points": [Vector2(28.3, 2.4), Vector2(28.3, 2.25), Vector2(47.0, 2.25), Vector2(47.0, 2.1)]},
	{"rooms": ["r1_21", "r0_05"], "points": [Vector2(27.55, 5.1), Vector2(27.55, 4.95), Vector2(13.55, 4.95), Vector2(13.55, 1.9)]},
]


## A tunnel shows once both ends are on the map and Taper has walked it or owns either end's chart.
static func is_tunnel_visible(tunnel: Dictionary) -> bool:
	var ends: Array = tunnel["rooms"]
	for room_id: String in ends:
		if not is_room_visible(room_id):
			return false
	var walked: bool = GameState.has_room_visited(str(ends[0])) and GameState.has_room_visited(str(ends[1]))
	return walked or GameState.has_region_map(str(get_cell(str(ends[0]))["region"])) or GameState.has_region_map(str(get_cell(str(ends[1]))["region"]))


static func get_cell(room_id: String) -> Dictionary:
	return CELLS.get(room_id, {})


static func is_room_visible(room_id: String) -> bool:
	if GameState.has_room_visited(room_id):
		return true
	var info: Dictionary = get_cell(room_id)
	if info.is_empty():
		return false
	return GameState.has_region_map(str(info["region"]))


static func is_room_sketch_only(room_id: String) -> bool:
	var info: Dictionary = get_cell(room_id)
	if info.is_empty():
		return true
	return GameState.has_room_visited(room_id) and not GameState.has_region_map(str(info["region"]))
