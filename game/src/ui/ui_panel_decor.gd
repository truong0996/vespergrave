class_name UiPanelDecor
extends Control
## Draws the HD corner ornament (M6-4) on the four corners of a menu PanelContainer.
## Usage: `UiPanelDecor.attach(panel)`. Ignores the mouse and never affects layout size.

const CORNER_PATH: String = "res://assets/hd/ui/hud_corner.png"
const CORNER_SIZE: Vector2 = Vector2(18.0, 18.7)  # 78x81 sprite px / ~4.3, keeps menus uncluttered
const OUTSET: float = 3.0

static var _corner_tex: Texture2D = null


static func attach(panel: Container) -> UiPanelDecor:
	var decor: UiPanelDecor = UiPanelDecor.new()
	panel.add_child(decor)
	return decor


static func corner_texture() -> Texture2D:
	if _corner_tex == null and ResourceLoader.exists(CORNER_PATH):
		_corner_tex = load(CORNER_PATH) as Texture2D
	return _corner_tex


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = false


func _ready() -> void:
	resized.connect(queue_redraw)
	get_parent().resized.connect(queue_redraw)


func _draw() -> void:
	var tex: Texture2D = corner_texture()
	var parent_control: Control = get_parent() as Control
	if tex == null or parent_control == null:
		return
	# Panel containers inset this node by the style margins: draw relative to the panel's outer edge.
	var o: Vector2 = -position + Vector2(-OUTSET, -OUTSET)
	var w: float = parent_control.size.x + OUTSET * 2.0
	var h: float = parent_control.size.y + OUTSET * 2.0
	var s: Vector2 = CORNER_SIZE
	# Mirror the one corner sprite with a flipping transform (negative rect sizes are not normalised).
	var corners: Array[Array] = [
		[o, Vector2(1.0, 1.0)],
		[o + Vector2(w, 0.0), Vector2(-1.0, 1.0)],
		[o + Vector2(0.0, h), Vector2(1.0, -1.0)],
		[o + Vector2(w, h), Vector2(-1.0, -1.0)],
	]
	for corner: Array in corners:
		draw_set_transform(corner[0] as Vector2, 0.0, corner[1] as Vector2)
		draw_texture_rect(tex, Rect2(Vector2.ZERO, s), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
