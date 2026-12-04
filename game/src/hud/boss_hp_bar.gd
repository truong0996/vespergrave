class_name BossHpBar
extends CanvasLayer
## Bottom-center boss HP + stagger bar + intro title banner (06 §4, 09 M4).

var _container: VBoxContainer
var _name_label: Label
var _hp_fill: ColorRect
var _stagger_fill: ColorRect
var _max_hp: int = 1
var _stagger_max: int = 1
var _bar_width: float = 280.0


func _init() -> void:
	layer = 11
	_build_ui()


func setup(boss_name: String, max_hp: int, stagger_threshold: int) -> void:
	_max_hp = maxi(max_hp, 1)
	_stagger_max = maxi(stagger_threshold, 1)
	_name_label.text = UiText.t(boss_name).to_upper() # boss_name is a strings.csv key
	update_values(max_hp, 0)
	visible = true


func update_values(hp: int, stagger: int) -> void:
	var hp_ratio: float = clampf(float(hp) / float(_max_hp), 0.0, 1.0)
	_hp_fill.size.x = roundf(_bar_width * hp_ratio)
	var stag_ratio: float = clampf(float(stagger) / float(_stagger_max), 0.0, 1.0)
	_stagger_fill.size.x = roundf(_bar_width * stag_ratio)


func _build_ui() -> void:
	var anchor: Control = Control.new()
	anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.offset_top = -34.0
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.add_child(center)

	# Dark bronze-bordered backing (same look as the menu panels) so the name and bars read over busy floor tiles.
	var backing: PanelContainer = PanelContainer.new()
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0745, 0.0667, 0.1137, 0.82)
	style.border_color = Color(0.4314, 0.3373, 0.2039, 1.0)
	style.set_border_width_all(1)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 3.0
	backing.add_theme_stylebox_override(&"panel", style)
	center.add_child(backing)

	_container = VBoxContainer.new()
	_container.add_theme_constant_override(&"separation", 2)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.add_child(_container)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override(&"font_size", 9)
	_name_label.add_theme_color_override(&"font_color", Color("#f2ead6"))
	_name_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_name_label.add_theme_constant_override(&"outline_size", 2)
	_container.add_child(_name_label)

	var hp_bg: ColorRect = ColorRect.new()
	hp_bg.custom_minimum_size = Vector2(_bar_width, 6.0)
	hp_bg.color = Color("#1a1726")
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.add_child(hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.size = Vector2(_bar_width, 6.0)
	_hp_fill.color = Color("#8e2c3a") # Rose crimson HP bar
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_fill)

	var stag_bg: ColorRect = ColorRect.new()
	stag_bg.custom_minimum_size = Vector2(_bar_width, 2.0)
	stag_bg.color = Color("#0d0b14")
	stag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.add_child(stag_bg)

	_stagger_fill = ColorRect.new()
	_stagger_fill.size = Vector2(0.0, 2.0)
	_stagger_fill.color = Color("#ffc857")
	_stagger_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stag_bg.add_child(_stagger_fill)
