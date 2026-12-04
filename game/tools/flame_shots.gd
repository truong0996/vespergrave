extends Node
## Dev tool: renders Taper's wick flame in each expressive state side by side (11 §8).
##   xvfb-run -a godot --path game --resolution 1280x720 res://tools/flame_shots.tscn -- --out=/abs/file.png
## States: Flame 0 | half | full | parry burst (just fired) | burst fading | hit tremble.

const SCALE: float = 3.5 ## on top of the 640x360 logical viewport
const STATES: PackedStringArray = ["flame 0", "flame 50", "flame 99", "parry burst", "burst fading", "hit tremble"]


func _ready() -> void:
	var out_path: String = "user://flame_states.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.substr(6)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#14111d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var flames: Array[FxCandleFlame] = []
	for i: int in STATES.size():
		var holder: Node2D = Node2D.new()
		holder.position = Vector2(55.0 + 105.0 * float(i), 190.0)
		holder.scale = Vector2(SCALE, SCALE)
		add_child(holder)
		var flame: FxCandleFlame = FxCandleFlame.new()
		holder.add_child(flame)
		flames.append(flame)
		var label: Label = Label.new()
		label.text = STATES[i]
		label.add_theme_font_size_override(&"font_size", 9)
		label.position = Vector2(25.0 + 105.0 * float(i), 205.0)
		add_child(label)
	flames[0].fill = 0.0
	flames[1].fill = 0.5
	flames[2].fill = 1.0
	flames[3].burst()
	flames[4].burst()
	flames[5].tremble()
	for i: int in 30: # let the smoothing settle
		await get_tree().process_frame
	flames[4]._burst_left = flames[4].tuning.candle_flame_burst_time * 0.4
	flames[3]._burst_left = flames[3].tuning.candle_flame_burst_time
	flames[5]._tremble_left = flames[5].tuning.candle_flame_tremble_time * 0.7
	await get_tree().process_frame
	await get_tree().process_frame
	flames[3]._burst_left = flames[3].tuning.candle_flame_burst_time
	flames[5]._tremble_left = flames[5].tuning.candle_flame_tremble_time * 0.7
	get_viewport().get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()
