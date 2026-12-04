extends GutTest
## D-092: HD prop manifest + sprite factory.

const EXPECTED: Array[String] = [
	"altar", "lever_off", "lever_on", "wall_intact", "wall_cracked", "gate", "coffin_lift", "barge",
	"item_flicker", "item_ignite", "item_hot_wax", "item_ember", "item_wax_shard", "item_bell_shard", "item_ring", "obol",
	"npc_sexton", "npc_scribe", "npc_grout", "npc_engraver",
	"bolt_thorn", "bolt_smoke", "shockwave", "mound", "ember_shot", "ember_impact", "remnant", "veil",
]


func after_each() -> void:
	ArtMode.force_pixel = false


func test_every_prop_is_in_the_manifest_and_loads() -> void:
	for prop: String in EXPECTED:
		assert_true(PropArt.has_prop(prop), "%s in manifest" % prop)
		assert_not_null(PropArt.texture(prop), "%s texture loads" % prop)


func test_sprite_is_scaled_to_world_units_and_anchored() -> void:
	var spr: Sprite2D = PropArt.make_sprite("altar")
	assert_not_null(spr)
	autofree(spr)
	assert_almost_eq(spr.scale.x, 1.0 / 3.0, 0.001)
	var units: Vector2 = PropArt.size_units("altar")
	assert_almost_eq(units.y, 30.0, 0.5, "altar is 30 units tall")
	# bottom-centre anchor: the sprite's bottom edge sits at y = 0
	assert_almost_eq(spr.position.y + units.y, 0.0, 0.01)
	assert_almost_eq(spr.position.x + units.x * 0.5, 0.0, 0.01)
	var gate: Vector2 = PropArt.size_units("gate")
	assert_almost_eq(gate.y, 32.0, 0.5)


func test_pixel_art_mode_returns_null_so_polygons_stay() -> void:
	ArtMode.force_pixel = true
	assert_null(PropArt.make_sprite("altar"))
	assert_false(PropArt.has_prop("altar"))
	assert_null(PropArt.make_sprite("nope"))
