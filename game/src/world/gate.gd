class_name Gate
extends StaticBody2D
## Persistent gate controlled by a Lever or flag (`required_flag`, 08 §3.4).
## Automatically opens on `_ready()` or whenever `EventBus.persist_flag_changed` sets its flag.

@export var required_flag: String = ""
@export var size: Vector2 = Vector2(16.0, 32.0)

var is_open: bool = false


func _ready() -> void:
	collision_layer = CombatLayers.LAYER_WORLD
	collision_mask = 0
	var col: CollisionShape2D = CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	col.shape = rect
	add_child(col)

	if not _add_hd_visual():
		var visual: ColorRect = ColorRect.new()
		visual.position = -size * 0.5
		visual.size = size
		visual.color = Color("#3d3020")
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(visual)

	EventBus.persist_flag_changed.connect(_on_flag_changed)
	if required_flag != "" and GameState.has_flag(required_flag):
		open()


## HD art (D-092): an upright portcullis for the standard 16x32 gate, the coffin-lid plank stretched for a hatch.
func _add_hd_visual() -> bool:
	if size.is_equal_approx(Vector2(16.0, 32.0)):
		var spr: Sprite2D = PropArt.make_sprite("gate")
		if spr == null:
			return false
		spr.position.y += size.y * 0.5 # anchored bottom-centre
		add_child(spr)
		return true
	var tex: Texture2D = PropArt.texture("coffin_lift")
	if tex == null:
		return false
	var plank: Sprite2D = Sprite2D.new()
	plank.texture = tex
	plank.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	plank.scale = size / tex.get_size()
	add_child(plank)
	return true


func _on_flag_changed(flag_id: String, value: Variant) -> void:
	if flag_id == required_flag and bool(value):
		Sfx.play(&"door") # live unlock only: opening on room load stays silent
		open()


func open() -> void:
	if is_open:
		return
	is_open = true
	queue_free()
