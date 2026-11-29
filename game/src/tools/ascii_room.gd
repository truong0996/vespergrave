class_name AsciiRoom
extends RefCounted
## Parsed ASCII room source (08 §6). Pure data + validation, no scene nodes.
##
## Format: `# key: value` header lines (room, region, name, tags, doors, entities), then the grid.
## One character = one 16 px tile. `E1..E9` / `S1..S9` entity tokens take TWO characters.
## Doors: `L` = column 0, `R` = last column, `U` = first row, `D` = last row; one contiguous run per letter,
## and the `doors` header must map each letter used (`L=r0_01:R`).

const TILE: int = 16
const HEADER_KEYS: PackedStringArray = ["room", "region", "name", "tags", "doors", "entities"]
## Every valid grid character from the 08 §6 table (entity tokens are handled separately).
const GRID_CHARS: String = ".#=^~w%GCHmLRUDPAo"
## Characters that stand for an entity of a fixed type (placeholder markers until those systems exist).
const CHAR_ENTITY_TYPES: Dictionary = {
	"%": "breakable_wall", "G": "gloam_veil", "C": "cracked_floor",
	"H": "iron_ring", "A": "votive_altar", "o": "sconce",
}

var room_id: String = ""
var region_id: String = ""
var room_name: String = ""
var tags: PackedStringArray = PackedStringArray()
## door letter -> {"room": String, "door": String}
var doors: Dictionary = {}
## token (E1, S1...) -> entity type name
var entities: Dictionary = {}
## Grid rows with entity tokens blanked to "." (both cells they cover).
var rows: PackedStringArray = PackedStringArray()
## [{"token": "S1", "type": "safe_point", "x": int, "y": int}]
var tokens: Array[Dictionary] = []
var width: int = 0
var height: int = 0
var errors: PackedStringArray = PackedStringArray()


static func parse(text: String) -> AsciiRoom:
	var room: AsciiRoom = AsciiRoom.new()
	var raw_rows: PackedStringArray = PackedStringArray()
	for raw_line: String in text.split("\n"):
		var line: String = raw_line.strip_edges(false, true) # drops \r and trailing blanks
		if line.is_empty():
			continue
		if line.begins_with("# "):
			room._parse_header(line.substr(2))
		else:
			raw_rows.append(line)
	room._parse_grid(raw_rows)
	room._validate()
	return room


func is_valid() -> bool:
	return errors.is_empty()


func cell(x: int, y: int) -> String:
	return rows[y][x]


## All cells of one door letter, in reading order. Empty when the letter is unused.
func door_cells(letter: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] == letter:
				out.append(Vector2i(x, y))
	return out


func _parse_header(body: String) -> void:
	var colon: int = body.find(":")
	if colon < 0:
		errors.append("header line without ':': '# %s'" % body)
		return
	var key: String = body.substr(0, colon).strip_edges()
	var value: String = body.substr(colon + 1).strip_edges()
	if not HEADER_KEYS.has(key):
		errors.append("unknown header key '%s'" % key)
		return
	match key:
		"room": room_id = value
		"region": region_id = value
		"name": room_name = value
		"tags": tags = _split_words(value.replace(",", " "))
		"doors": _parse_doors(value)
		"entities": _parse_entities(value)


func _parse_doors(value: String) -> void:
	for pair: String in _split_words(value):
		var colon: int = pair.find(":")
		if pair.find("=") != 1 or colon < 3 or not "LRUD".contains(pair[0]):
			errors.append("bad doors entry '%s' (expected L=room_id:R)" % pair)
			continue
		doors[pair[0]] = {"room": pair.substr(2, colon - 2), "door": pair.substr(colon + 1)}


func _parse_entities(value: String) -> void:
	for pair: String in _split_words(value):
		if pair.find("=") != 2 or not _is_token(pair.substr(0, 2)) or pair.length() < 4:
			errors.append("bad entities entry '%s' (expected E1=type)" % pair)
			continue
		entities[pair.substr(0, 2)] = pair.substr(3)


func _parse_grid(raw_rows: PackedStringArray) -> void:
	height = raw_rows.size()
	if height == 0:
		errors.append("no grid rows")
		return
	width = raw_rows[0].length()
	for y: int in height:
		var src: String = raw_rows[y]
		if src.length() != width:
			errors.append("row %d has %d columns, expected %d" % [y, src.length(), width])
		var out: String = ""
		var x: int = 0
		while x < src.length():
			var c: String = src[x]
			if x + 1 < src.length() and _is_token(src.substr(x, 2)):
				var token: String = src.substr(x, 2)
				tokens.append({"token": token, "type": str(entities.get(token, "")), "x": x, "y": y})
				out += ".."
				x += 2
				continue
			if not GRID_CHARS.contains(c):
				errors.append("unknown character '%s' at row %d col %d" % [c, y, x])
				c = "."
			out += c
			x += 1
		rows.append(out)


func _validate() -> void:
	if room_id.is_empty():
		errors.append("missing '# room:' header")
	if region_id.is_empty():
		errors.append("missing '# region:' header")
	for y: int in rows.size():
		if rows[y].length() != width:
			return # ragged grid already reported; skip checks that index into it
	if height == 0:
		return
	for t: Dictionary in tokens:
		if str(t["type"]).is_empty():
			errors.append("entity %s at row %d col %d is not declared in '# entities:'" % [t["token"], t["y"], t["x"]])
	var spawns: int = 0
	for row: String in rows:
		spawns += row.count("P")
	if spawns > 1:
		errors.append("%d player spawns 'P' (max 1)" % spawns)
	for letter: String in ["L", "R", "U", "D"]:
		_validate_door(letter)
	for letter: String in doors:
		if door_cells(letter).is_empty():
			errors.append("'# doors:' declares %s but the grid has no '%s'" % [letter, letter])


func _validate_door(letter: String) -> void:
	var cells: Array[Vector2i] = door_cells(letter)
	if cells.is_empty():
		return
	if not doors.has(letter):
		errors.append("door '%s' is in the grid but missing from '# doors:'" % letter)
	for c: Vector2i in cells:
		var on_edge: bool = (
			(letter == "L" and c.x == 0) or (letter == "R" and c.x == width - 1)
			or (letter == "U" and c.y == 0) or (letter == "D" and c.y == height - 1))
		if not on_edge:
			errors.append("door '%s' at row %d col %d is not on its edge" % [letter, c.y, c.x])
			return
	var vertical: bool = letter == "L" or letter == "R"
	for i: int in range(1, cells.size()):
		if cells[i] - cells[i - 1] != (Vector2i(0, 1) if vertical else Vector2i(1, 0)):
			errors.append("door '%s' must be one contiguous run" % letter)
			return


static func _split_words(value: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for w: String in value.split(" ", false):
		var t: String = w.strip_edges()
		if not t.is_empty():
			out.append(t)
	return out


static func _is_token(s: String) -> bool:
	if s.length() != 2 or (s[0] != "E" and s[0] != "S"):
		return false
	var d: String = s[1]
	return (d >= "0" and d <= "9") or (d >= "a" and d <= "z")
