class_name CombatHud
extends CanvasLayer
## HUD (M6-4): Wax niches (WaxDisplay), Flame vessel (FlameVessel, 0..99 with 33/66 ticks), Soul gauge, Obol count.
## Listens to EventBus; never holds gameplay logic.

var _vessel: FlameVessel
var _wax_display: WaxDisplay
var _flame_label: Label
var _soul_gauge: SoulGauge
var _soul_key: Label
var _obol_label: Label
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
	EventBus.soul_changed.connect(_on_soul_changed)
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
	_on_soul_changed(GameState.soul, GameState.soul_max())
	_on_obol_changed(GameState.obol)


func _build_ui() -> void:
	var root: Control = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = Vector2(8.0, 6.0)
	add_child(root)

	_vessel = FlameVessel.new()
	root.add_child(_vessel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	column.position = Vector2(42.0, 2.0)
	root.add_child(column)

	_wax_display = WaxDisplay.new()
	column.add_child(_wax_display)

	var info_row: HBoxContainer = HBoxContainer.new()
	info_row.add_theme_constant_override(&"separation", 8)
	column.add_child(info_row)

	_flame_label = Label.new()
	_flame_label.add_theme_font_size_override(&"font_size", 9)
	_flame_label.add_theme_color_override(&"font_color", Color("#ffc857"))
	_flame_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_flame_label.add_theme_constant_override(&"outline_size", 2)
	info_row.add_child(_flame_label)

	_soul_gauge = SoulGauge.new()
	info_row.add_child(_soul_gauge)

	_soul_key = Label.new()
	_soul_key.add_theme_font_size_override(&"font_size", 8)
	_soul_key.add_theme_color_override(&"font_color", SoulGauge.COLOR_FULL)
	_soul_key.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_soul_key.add_theme_constant_override(&"outline_size", 2)
	_soul_key.visible = false
	info_row.add_child(_soul_key)

	var obol_tex: Texture2D = GoldenTex.load_texture("res://assets/_golden/icon_obol.png")
	if obol_tex != null:
		var obol_icon: TextureRect = TextureRect.new()
		obol_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		obol_icon.texture = obol_tex
		obol_icon.stretch_mode = TextureRect.STRETCH_KEEP
		obol_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_row.add_child(obol_icon)

	_obol_label = Label.new()
	_obol_label.add_theme_font_size_override(&"font_size", 9)
	_obol_label.add_theme_color_override(&"font_color", Color("#c9a35e"))
	_obol_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_obol_label.add_theme_constant_override(&"outline_size", 2)
	info_row.add_child(_obol_label)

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
	_wax_display.set_wax(current, max_value)
	if _soul_gauge != null:
		_on_soul_changed(GameState.soul, GameState.soul_max())


func _on_flame_changed(current: int, cap: int) -> void:
	_vessel.set_flame(current, cap)
	_flame_label.text = "%d/%d" % [current, cap]


func _on_soul_changed(current: int, max_value: int) -> void:
	_soul_gauge.set_soul(current, max_value)
	# A ready segment tells the player which key heals (it follows the rebinding in Settings).
	_soul_key.visible = GameState.can_afford_heal() and GameState.wax < GameState.wax_max
	_soul_key.text = "[%s]" % SettingsConfig.get_action_key_label("heal")


func _on_obol_changed(amount: int) -> void:
	_obol_label.text = UiText.t("HUD_OBOL", {"n": amount})


func _on_item_picked_up(_pickup_id: String, title: String, subtitle: String) -> void:
	if _banner_box == null:
		return
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_box.visible = true
	_banner_timer = 2.6
