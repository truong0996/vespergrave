class_name MapLayout
extends RefCounted
## Vertical-slice charcoal map layout for R0 + R1 (28 rooms, 04 §5, 05 §5).
## Cell coordinates keep every room non-overlapping and visually aligned to door connections.

const CELLS: Dictionary = {
	# Top track left-to-right: R0 (x=0..6) -> R1 upper (x=7..17)
	"r0_01": {"pos": Vector2i(0, 0), "region": "r0", "links": ["R"], "marks": []},
	"r0_02": {"pos": Vector2i(1, 0), "region": "r0", "links": ["L", "R"], "marks": []},
	"r0_03": {"pos": Vector2i(2, 0), "region": "r0", "links": ["L", "R"], "marks": []},
	"r0_04": {"pos": Vector2i(3, 0), "region": "r0", "links": ["L", "R"], "marks": ["secret"]},
	"r0_05": {"pos": Vector2i(4, 0), "region": "r0", "links": ["L", "R", "D"], "marks": ["altar", "npc", "barge"]},
	"r0_06": {"pos": Vector2i(5, 0), "region": "r0", "links": ["L", "R"], "marks": []},
	"r0_07": {"pos": Vector2i(6, 0), "region": "r0", "links": ["L", "R"], "marks": ["boss"]},
	"r1_01": {"pos": Vector2i(7, 0), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_02": {"pos": Vector2i(8, 0), "region": "r1", "links": ["L", "R", "D"], "marks": ["altar"]},
	"r1_03": {"pos": Vector2i(9, 0), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_04": {"pos": Vector2i(10, 0), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_05": {"pos": Vector2i(11, 0), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_06": {"pos": Vector2i(12, 0), "region": "r1", "links": ["L", "R"], "marks": ["npc"]},
	"r1_07": {"pos": Vector2i(13, 0), "region": "r1", "links": ["L", "R"], "marks": ["boss"]},
	"r1_08": {"pos": Vector2i(14, 0), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_09": {"pos": Vector2i(15, 0), "region": "r1", "links": ["L", "R", "D"], "marks": []},
	"r1_10": {"pos": Vector2i(16, 0), "region": "r1", "links": ["L", "R", "D"], "marks": ["secret"]},
	"r1_11": {"pos": Vector2i(17, 0), "region": "r1", "links": ["L"], "marks": ["secret"]},
	# Sub-level canal (Row 1): Barge + Charcoal Scribe
	"r1_12": {"pos": Vector2i(8, 1), "region": "r1", "links": ["U", "R"], "marks": ["barge"]},
	"r1_13": {"pos": Vector2i(15, 1), "region": "r1", "links": ["L", "U"], "marks": ["npc"]},
	# Lower loop back to Lychgate hub (Row 2)
	"r1_14": {"pos": Vector2i(16, 2), "region": "r1", "links": ["U", "R"], "marks": []},
	"r1_15": {"pos": Vector2i(15, 2), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_16": {"pos": Vector2i(14, 2), "region": "r1", "links": ["L", "R"], "marks": ["secret"]},
	"r1_17": {"pos": Vector2i(13, 2), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_18": {"pos": Vector2i(11, 2), "region": "r1", "links": ["L", "R"], "marks": ["altar"]},
	"r1_19": {"pos": Vector2i(9, 2), "region": "r1", "links": ["L", "R"], "marks": ["boss"]},
	"r1_20": {"pos": Vector2i(7, 2), "region": "r1", "links": ["L", "R"], "marks": []},
	"r1_21": {"pos": Vector2i(4, 2), "region": "r1", "links": ["L", "U"], "marks": []},
}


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
