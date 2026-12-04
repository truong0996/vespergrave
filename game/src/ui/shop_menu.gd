class_name ShopMenu
extends CanvasLayer
## Modal NPC vendor UI (`npc_sexton`, `npc_engraver`, `npc_scribe`, 09 M4-9).
## Reads ShopCatalog `.tres` resources, deducts Obol via GameState, updates flags, and saves.

signal item_purchased(item_id: String)
signal shop_closed(npc_id: String)

const SHOPS_DIR: String = "res://data/shops"

var _catalog: ShopCatalog = null
var _title_label: Label
var _obol_label: Label
var _list_box: VBoxContainer


func _init() -> void:
	layer = 38
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group(&"shop_menu")
	_build_ui()


static func get_or_create(context: Node) -> ShopMenu:
	var tree: SceneTree = context.get_tree()
	var existing: ShopMenu = tree.get_first_node_in_group(&"shop_menu") as ShopMenu
	if existing != null:
		return existing
	var menu: ShopMenu = ShopMenu.new()
	var parent_target: Node = context.get_parent()
	if parent_target == null:
		parent_target = tree.current_scene
	if parent_target == null:
		parent_target = tree.root
	parent_target.add_child(menu)
	return menu


func open_shop(npc_id: String) -> bool:
	var path: String = "%s/%s.tres" % [SHOPS_DIR, npc_id]
	if not ResourceLoader.exists(path):
		return false
	_catalog = load(path) as ShopCatalog
	if _catalog == null:
		return false
	visible = true
	get_tree().paused = true
	_refresh()
	return true


func close() -> void:
	if not visible:
		return
	var closed_id: String = _catalog.npc_id if _catalog != null else ""
	visible = false
	get_tree().paused = false
	shop_closed.emit(closed_id)


func buy_item(item_id: String) -> bool:
	if _catalog == null:
		return false
	for item: ShopItemData in _catalog.items:
		if item.item_id == item_id:
			return _attempt_buy(item)
	return false


func is_item_sold(item: ShopItemData) -> bool:
	if GameState.has_flag("bought_%s" % item.item_id):
		return true
	match item.category:
		"sigil":
			return GameState.sigils_owned.has(item.target_id)
		"map_region":
			return GameState.has_region_map(item.target_id)
		"flag":
			return GameState.has_flag(item.target_id)
	return false


func _attempt_buy(item: ShopItemData) -> bool:
	if is_item_sold(item):
		return false
	if not GameState.spend_obol(item.price):
		return false
	GameState.set_flag("bought_%s" % item.item_id, true)
	match item.category:
		"wax_shard":
			GameState.grant_wax_shard()
		"beeswax_ring":
			GameState.grant_inch()
		"sigil":
			if not GameState.sigils_owned.has(item.target_id):
				GameState.sigils_owned.append(item.target_id)
		"map_region":
			GameState.grant_region_map(item.target_id)
		"flag":
			GameState.set_flag(item.target_id, true)
	SaveSystem.save_slot()
	Sfx.play(&"buy")
	item_purchased.emit(item.item_id)
	if visible:
		_refresh()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	var keep_focus: int = maxi(UiFocus.focused_index(self), 0)
	if _catalog == null:
		return
	_title_label.text = tr(_catalog.title_key)
	_obol_label.text = UiText.t("HUD_OBOL", {"n": GameState.obol})
	for child: Node in _list_box.get_children():
		child.queue_free()
	for item: ShopItemData in _catalog.items:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		_list_box.add_child(row)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_col)

		var name_lbl: Label = Label.new()
		name_lbl.text = tr(item.title_key)
		name_lbl.add_theme_font_size_override(&"font_size", 9)
		name_lbl.add_theme_color_override(&"font_color", Color("#f2ead6"))
		info_col.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = tr(item.desc_key)
		desc_lbl.add_theme_font_size_override(&"font_size", 7)
		desc_lbl.add_theme_color_override(&"font_color", Color("#a89f91"))
		info_col.add_child(desc_lbl)

		var price_lbl: Label = Label.new()
		price_lbl.text = UiText.t("UI_PRICE", {"n": item.price})
		price_lbl.add_theme_font_size_override(&"font_size", 8)
		price_lbl.add_theme_color_override(&"font_color", Color("#ffc857"))
		row.add_child(price_lbl)

		var sold: bool = is_item_sold(item)
		var btn: Button = Button.new()
		btn.add_theme_font_size_override(&"font_size", 8)
		btn.text = tr("UI_SOLD") if sold else tr("UI_BUY")
		btn.disabled = sold or GameState.obol < item.price
		var bound_item: ShopItemData = item
		btn.pressed.connect(func() -> void: _attempt_buy(bound_item))
		row.add_child(btn)
	UiFocus.focus_button(self, keep_focus)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	UiPanelDecor.attach(panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.custom_minimum_size = Vector2(380.0, 0.0)
	root.add_theme_constant_override(&"separation", 6)
	panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override(&"font_size", 11)
	_title_label.add_theme_color_override(&"font_color", Color("#ffc857"))
	header.add_child(_title_label)

	_obol_label = Label.new()
	_obol_label.add_theme_font_size_override(&"font_size", 9)
	_obol_label.add_theme_color_override(&"font_color", Color("#f2ead6"))
	header.add_child(_obol_label)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override(&"separation", 5)
	root.add_child(_list_box)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)

	var close_btn: Button = Button.new()
	close_btn.text = tr("UI_CLOSE")
	close_btn.add_theme_font_size_override(&"font_size", 8)
	close_btn.pressed.connect(close)
	footer.add_child(close_btn)
