class_name CombatHud
extends CanvasLayer
## Temporary M2 HUD (09 M2, 08 §9): Wax segments, Flame bar (0..99 with 33/66 ticks), Obol count.
## Listens to EventBus; never holds gameplay logic.

var _wax_box: HBoxContainer
var _flame_fill: ColorRect
var _flame_cap_lock: ColorRect
var _flame_label: Label
var _obol_label: Label
var _wax_segments: Array[ColorRect] = []
var _wax_pip_full: Texture2D = null
var _wax_pip_empty: Texture2D = null
var _banner_box: VBoxContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_timer: float = 0.0


func _init() -> void:
	layer = 10
	_build_ui()


func _ready() -> void:
	EventBus.wax_changed.connect(_on_wax_changed)
	EventBus.flame_changed.connect(_on_flame_changed)
	EventBus.obol_changed.connect(_on_obol_changed)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	refresh()


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0 and _banner_box != null:
			_banner_box.visible = false


func refresh() -> void:
	_on_wax_changed(GameState.wax, GameState.wax_max)
	_on_flame_changed(GameState.flame, GameState.flame_cap)
	_on_obol_changed(GameState.obol)


func _build_ui() -> void:
	_wax_pip_full = GoldenTex.make_atlas_frame("res://assets/_golden/hud_wax_pip.png", 0, 2)
	_wax_pip_empty = GoldenTex.make_atlas_frame("res://assets/_golden/hud_wax_pip.png", 1, 2)

	var root: Control = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = Vector2(8.0, 6.0)
	add_child(root)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 3)
	root.add_child(vbox)

	_wax_box = HBoxContainer.new()
	_wax_box.add_theme_constant_override(&"separation", 3)
	vbox.add_child(_wax_box)

	var flame_row: HBoxContainer = HBoxContainer.new()
	flame_row.add_theme_constant_override(&"separation", 4)
	vbox.add_child(flame_row)

	var vessel_tex: Texture2D = GoldenTex.load_texture("res://assets/_golden/hud_flame_vessel.png")
	if vessel_tex != null:
		var vessel_icon: TextureRect = TextureRect.new()
		vessel_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vessel_icon.texture = vessel_tex
		vessel_icon.stretch_mode = TextureRect.STRETCH_KEEP
		vessel_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flame_row.add_child(vessel_icon)

	var bar_frame: ColorRect = ColorRect.new()
	bar_frame.custom_minimum_size = Vector2(101.0, 8.0)
	bar_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_frame.color = Color("#6e5634")
	bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flame_row.add_child(bar_frame)

	var bar_bg: ColorRect = ColorRect.new()
	bar_bg.position = Vector2(1.0, 1.0)
	bar_bg.size = Vector2(99.0, 6.0)
	bar_bg.color = Color("#1a1726")
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_frame.add_child(bar_bg)

	_flame_fill = ColorRect.new()
	_flame_fill.size = Vector2(0.0, 6.0)
	_flame_fill.color = Color("#f08a2c")
	_flame_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_flame_fill)

	_flame_cap_lock = ColorRect.new()
	_flame_cap_lock.position = Vector2(66.0, 0.0)
	_flame_cap_lock.size = Vector2(33.0, 6.0)
	_flame_cap_lock.color = Color("#4b3754", 0.85)
	_flame_cap_lock.visible = false
	_flame_cap_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_flame_cap_lock)

	for notch_x: float in [33.0, 66.0]:
		var notch: ColorRect = ColorRect.new()
		notch.position = Vector2(notch_x, 0.0)
		notch.size = Vector2(1.0, 6.0)
		notch.color = Color("#0d0b14")
		notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.add_child(notch)

	_flame_label = Label.new()
	_flame_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_flame_label.add_theme_font_size_override(&"font_size", 8)
	_flame_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_flame_label.add_theme_constant_override(&"outline_size", 2)
	flame_row.add_child(_flame_label)

	var obol_row: HBoxContainer = HBoxContainer.new()
	obol_row.add_theme_constant_override(&"separation", 3)
	vbox.add_child(obol_row)

	var obol_tex: Texture2D = GoldenTex.load_texture("res://assets/_golden/icon_obol.png")
	if obol_tex != null:
		var obol_icon: TextureRect = TextureRect.new()
		obol_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		obol_icon.texture = obol_tex
		obol_icon.stretch_mode = TextureRect.STRETCH_KEEP
		obol_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		obol_row.add_child(obol_icon)

	_obol_label = Label.new()
	_obol_label.add_theme_font_size_override(&"font_size", 8)
	_obol_label.add_theme_color_override(&"font_color", Color("#a8844a"))
	_obol_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_obol_label.add_theme_constant_override(&"outline_size", 2)
	obol_row.add_child(_obol_label)

	_banner_box = VBoxContainer.new()
	_banner_box.visible = false
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_box.position = Vector2(120.0, 28.0)
	_banner_box.custom_minimum_size = Vector2(400.0, 40.0)
	add_child(_banner_box)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_size_override(&"font_size", 12)
	_banner_title.add_theme_color_override(&"font_color", Color("#ffc857"))
	_banner_title.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_banner_title.add_theme_constant_override(&"outline_size", 3)
	_banner_box.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override(&"font_size", 8)
	_banner_sub.add_theme_color_override(&"font_color", Color("#f2ead6"))
	_banner_sub.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_banner_sub.add_theme_constant_override(&"outline_size", 2)
	_banner_box.add_child(_banner_sub)


func _on_wax_changed(current: int, max_value: int) -> void:
	while _wax_segments.size() < max_value:
		var seg: ColorRect = ColorRect.new()
		seg.custom_minimum_size = Vector2(8.0, 12.0) if _wax_pip_full != null else Vector2(6.0, 10.0)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _wax_pip_full != null:
			seg.self_modulate.a = 0.0
			var pip: TextureRect = TextureRect.new()
			pip.name = "Pip"
			pip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pip.stretch_mode = TextureRect.STRETCH_KEEP
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seg.add_child(pip)
		_wax_box.add_child(seg)
		_wax_segments.append(seg)
	while _wax_segments.size() > max_value:
		var old: ColorRect = _wax_segments.pop_back()
		old.queue_free()
	for i: int in _wax_segments.size():
		var is_full: bool = i < current
		_wax_segments[i].color = Color("#f2ead6") if is_full else Color("#27243a")
		var pip: TextureRect = _wax_segments[i].get_node_or_null("Pip") as TextureRect
		if pip != null:
			pip.texture = _wax_pip_full if is_full else _wax_pip_empty


func _on_flame_changed(current: int, cap: int) -> void:
	var max_bar: int = maxi(GameState.progression.base_flame_cap, cap)
	var ratio: float = clampf(float(current) / float(maxi(max_bar, 1)), 0.0, 1.0)
	_flame_fill.size.x = roundf(99.0 * ratio)
	_flame_fill.color = Color("#ffc857") if current >= 33 else Color("#c4501f")
	if _flame_cap_lock != null:
		_flame_cap_lock.visible = cap < GameState.progression.base_flame_cap
	_flame_label.text = "%d/%d" % [current, cap]


func _on_obol_changed(amount: int) -> void:
	_obol_label.text = UiText.t("HUD_OBOL", {"n": amount})


func _on_item_picked_up(_pickup_id: String, title: String, subtitle: String) -> void:
	if _banner_box == null:
		return
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_box.visible = true
	_banner_timer = 2.6
