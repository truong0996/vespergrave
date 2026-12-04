extends GutTest
## M6-4: FlameVessel, WaxDisplay, UiPanelDecor, project theme (HD HUD + menus).


func test_flame_vessel_fill_tracks_level_and_color() -> void:
	var vessel: FlameVessel = FlameVessel.new()
	add_child_autofree(vessel)
	vessel.set_flame(0, 99)
	assert_false(vessel._fill.visible, "empty bell shows no fire")
	vessel.set_flame(20, 99)
	assert_eq(vessel._fill.color.r, FlameVessel.COLOR_F1.r, "F1 colour below 33")
	vessel.set_flame(50, 99)
	assert_eq(vessel._fill.color.r, FlameVessel.COLOR_F2.r, "F2 colour from 33")
	vessel.set_flame(90, 99)
	assert_eq(vessel._fill.color.r, FlameVessel.COLOR_F3.r, "F3 colour from 66")
	assert_true(vessel._fill.visible)


func test_flame_vessel_fill_height_is_monotonic_and_stays_inside_the_bell() -> void:
	var low: PackedVector2Array = FlameVessel.band_polygon(0.0, 30.0)
	var high: PackedVector2Array = FlameVessel.band_polygon(0.0, 80.0)
	var low_top: float = 1000.0
	var high_top: float = 1000.0
	for p: Vector2 in low:
		low_top = minf(low_top, p.y)
	for p: Vector2 in high:
		high_top = minf(high_top, p.y)
	assert_lt(high_top, low_top, "more flame fills higher")
	for p: Vector2 in high:
		assert_gt(p.x, 0.0)
		assert_lt(p.x, 108.0, "inside the 108 px wide sprite")


func test_flame_vessel_cap_lock_only_when_cap_is_reduced() -> void:
	var vessel: FlameVessel = FlameVessel.new()
	add_child_autofree(vessel)
	vessel.set_flame(10, 99)
	assert_false(vessel._locked.visible)
	vessel.set_flame(10, 66)
	assert_true(vessel._locked.visible)


func test_wax_display_slots_follow_current_and_max() -> void:
	var wax: WaxDisplay = WaxDisplay.new()
	add_child_autofree(wax)
	wax.set_wax(3, 5)
	assert_eq(wax.slot_count(), 5)
	assert_true(wax.is_slot_full(0))
	assert_true(wax.is_slot_full(2))
	assert_false(wax.is_slot_full(3))
	wax.set_wax(5, 5)
	assert_true(wax.is_slot_full(4), "5th niche is filled with a cropped candle")
	assert_false(wax.is_slot_full(5), "out of range is never full")


func test_wax_display_adds_a_second_frame_above_five() -> void:
	var wax: WaxDisplay = WaxDisplay.new()
	add_child_autofree(wax)
	wax.set_wax(7, 7)
	assert_eq(wax.slot_count(), 10, "two frames of five niches")
	assert_true(wax.is_slot_full(6))
	assert_false(wax.is_slot_full(7), "niches beyond wax_max are never full")
	var one_frame_height: float = WaxDisplay.FRAME_SIZE.y / WaxDisplay.PX_PER_UNIT
	assert_gt(wax.size.y, one_frame_height, "taller than a single frame")
	wax.set_wax(7, 5)
	assert_eq(wax.slot_count(), 5, "shrinks back to one frame")


func test_panel_decor_attaches_and_ignores_the_mouse() -> void:
	var panel: PanelContainer = PanelContainer.new()
	add_child_autofree(panel)
	var decor: UiPanelDecor = UiPanelDecor.attach(panel)
	assert_eq(decor.get_parent(), panel)
	assert_eq(decor.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_not_null(UiPanelDecor.corner_texture(), "corner sprite loads")


func test_project_theme_uses_liberation_serif_with_vietnamese_glyphs() -> void:
	var theme: Theme = load("res://assets/ui/vesper_theme.tres") as Theme
	assert_not_null(theme)
	var font: Font = theme.default_font
	assert_not_null(font)
	for ch: String in ["ạ", "ế", "ữ", "đ", "Ư", "ợ", "ỳ"]:
		assert_true(font.has_char(ch.unicode_at(0)), "has glyph %s" % ch)
	assert_eq(ProjectSettings.get_setting("gui/theme/custom"), "res://assets/ui/vesper_theme.tres")
