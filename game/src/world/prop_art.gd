class_name PropArt
extends RefCounted
## D-092: HD world props (altar, lever, gate, pickups, NPCs, projectiles...) imported by `tools/art/hd_import.py`
## into `assets/hd/props/` with a `props.json` manifest (texture, size px, scale 1/3, anchor px). `make_sprite()`
## returns a ready Sprite2D whose node origin is the prop's world anchor (bottom-centre, centre or top-centre),
## or null in pixel-art mode / when the prop is missing, so callers keep their Polygon2D fallback.

const DIR: String = "res://assets/hd/props/"

static var _meta: Dictionary = {}


static func manifest() -> Dictionary:
	if _meta.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "props.json"))
		if parsed is Dictionary:
			_meta = parsed
	return _meta


static func has_prop(prop: String) -> bool:
	return ArtMode.hd() and manifest().has(prop)


static func texture(prop: String) -> Texture2D:
	if not has_prop(prop):
		return null
	return GoldenTex.load_texture(DIR + str(manifest()[prop]["texture"]))


## Size of the prop in world units (null-safe: zero when unknown).
static func size_units(prop: String) -> Vector2:
	if not manifest().has(prop):
		return Vector2.ZERO
	var m: Dictionary = manifest()[prop]
	var s: float = float(m["scale"])
	return Vector2(float(m["size"][0]) * s, float(m["size"][1]) * s)


## Sprite2D whose position (0, 0) is the prop's anchor; `scale` already 1/density. Null when unavailable.
static func make_sprite(prop: String) -> Sprite2D:
	var tex: Texture2D = texture(prop)
	if tex == null:
		return null
	var m: Dictionary = manifest()[prop]
	var sc: float = float(m["scale"])
	var spr: Sprite2D = Sprite2D.new()
	spr.name = "Prop_" + prop
	spr.texture = tex
	spr.centered = false
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(-float(m["anchor"][0]) * sc, -float(m["anchor"][1]) * sc)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return spr


## Wraps `make_sprite` in a Node2D so the caller can flip/rotate/scale around the anchor (projectiles, NPCs).
static func make_holder(prop: String) -> Node2D:
	var spr: Sprite2D = make_sprite(prop)
	if spr == null:
		return null
	var holder: Node2D = Node2D.new()
	holder.name = "Prop"
	holder.add_child(spr)
	return holder
