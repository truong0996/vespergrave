extends Node
## Dev tool: enemy death melt effect (11 §8) at three moments, for three body sizes, in one PNG.
##   xvfb-run -a godot --path <abs>/game --resolution 1280x720 res://tools/death_shots.tscn -- --out=/abs/file.png
## Layout (640x360 logical): rows = moments (early / middle / late), columns = small / medium / large body.

const MOMENTS: Array[int] = [4, 16, 40] ## physics frames after the death
const BODIES: Array[Vector2] = [Vector2(14.0, 12.0), Vector2(22.0, 30.0), Vector2(46.0, 50.0)]

var _fx_root: Node2D


func _ready() -> void:
	var out_path: String = "user://death_states.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.substr(6)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#23202e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var floor_rect: ColorRect = ColorRect.new()
	floor_rect.color = Color("#3b3a46")
	floor_rect.position = Vector2(0.0, 250.0)
	floor_rect.size = Vector2(640.0, 110.0)
	add_child(floor_rect)
	_fx_root = Node2D.new()
	add_child(_fx_root)
	Fx.container_override = _fx_root
	var frames: Array[Image] = []
	for i: int in 4: # warm-up: the first rendered frame is blank
		await get_tree().process_frame
	for i: int in BODIES.size():
		var centre: Vector2 = Vector2(110.0 + 210.0 * float(i), 250.0 - BODIES[i].y * 0.5)
		Fx.enemy_death(get_tree(), centre, BODIES[i])
	var elapsed: int = 0
	for moment: int in MOMENTS:
		while elapsed < moment:
			await get_tree().physics_frame
			elapsed += 1
		await get_tree().process_frame
		frames.append(get_viewport().get_texture().get_image())
	var w: int = frames[0].get_width()
	var h: int = frames[0].get_height()
	var sheet: Image = Image.create(w * frames.size(), h, false, frames[0].get_format())
	for i: int in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i(w * i, 0))
	sheet.save_png(out_path)
	print("saved ", out_path)
	Fx.container_override = null
	get_tree().quit()
