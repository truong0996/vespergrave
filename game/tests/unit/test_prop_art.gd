extends GutTest
## D-092: HD prop manifest + sprite factory.

const EXPECTED: Array[String] = [
	"altar", "lever_off", "lever_on", "wall_intact", "wall_cracked", "gate", "coffin_lift", "barge",
	"item_pricket", "sigil_grave_seer", "sigil_kindling", "sigil_long_spike", "sigil_quick_melt",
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
	assert_almost_eq(units.y, 32.0, 0.5, "altar is 32 units tall")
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


func test_pickups_map_to_item_icons_and_fall_back_to_the_diamond() -> void:
	assert_eq(Pickup.prop_for("dash"), "item_flicker")
	assert_eq(Pickup.prop_for("wax_shard_2"), "item_wax_shard")
	assert_eq(Pickup.prop_for("bell_shard_1"), "item_bell_shard")
	assert_eq(Pickup.prop_for("pricket"), "item_pricket")
	assert_eq(Pickup.prop_for("sigil_quick_melt"), "sigil_quick_melt")
	assert_eq(Pickup.prop_for("mystery"), "", "unknown id -> polygon diamond")
	var p: Pickup = Pickup.new()
	p.pickup_id = "wall_cling"
	add_child_autofree(p)
	assert_not_null(p._visual.get_node_or_null("Prop_item_hot_wax"), "HD icon built")
	var q: Pickup = Pickup.new()
	q.pickup_id = "mystery"
	add_child_autofree(q)
	assert_true(q._visual is Polygon2D, "unknown ids keep the diamond")


func test_world_props_build_hd_sprites() -> void:
	var altar: VotiveAltar = VotiveAltar.new()
	add_child_autofree(altar)
	assert_not_null(altar.get_node_or_null("Prop_altar"))
	assert_eq(altar._hd_flames.size(), 3)
	for f: FxCandleFlame in altar._hd_flames:
		assert_false(f.visible, "unlit altar has no flames")
	var lever: Lever = Lever.new()
	add_child_autofree(lever)
	assert_true(lever._hd_off.visible)
	assert_false(lever._hd_on.visible)
	var gate: Gate = Gate.new()
	add_child_autofree(gate)
	assert_not_null(gate.get_node_or_null("Prop_gate"))
	var npc: NpcActor = NpcActor.new()
	npc.npc_id = "npc_grout"
	add_child_autofree(npc)
	assert_not_null(npc.get_node_or_null("Prop/Prop_npc_grout"))


func test_projectile_art_follows_side_and_parryability() -> void:
	var enemy: Projectile = Projectile.new()
	add_child_autofree(enemy)
	enemy.launch(Vector2.ZERO, Vector2(50, 0), 1, null, false)
	assert_not_null(enemy.get_node_or_null("Prop/Prop_bolt_thorn"), "unparryable straight bolt")
	assert_false(enemy._visual.visible, "polygon hidden under HD art")
	var parry: Projectile = Projectile.new()
	add_child_autofree(parry)
	parry.launch(Vector2.ZERO, Vector2(50, 0), 1, null, false, true)
	assert_not_null(parry.get_node_or_null("Prop/Prop_ember_shot"))
	assert_eq(parry._hd.modulate, Color(1.0, 0.92, 0.55), "parryable telegraph is gold")
	parry.deflect(Vector2.LEFT)
	assert_eq(parry._hd.modulate, Color.WHITE)
	var wave: Projectile = Projectile.new()
	wave.art_id = "shockwave"
	add_child_autofree(wave)
	wave.launch(Vector2.ZERO, Vector2(-50, 0), 1, null, false)
	assert_not_null(wave.get_node_or_null("Prop/Prop_shockwave"))


func test_ember_impact_spawns_and_cleans_up() -> void:
	var holder: Node2D = Node2D.new()
	add_child_autofree(holder)
	Fx.container_override = holder
	Fx.ember_impact(get_tree(), Vector2(10, 20))
	Fx.container_override = null
	var burst: Node = holder.get_node_or_null("Prop")
	assert_not_null(burst)
	assert_eq((burst as Node2D).global_position, Vector2(10, 20))
	await get_tree().create_timer(0.5).timeout
	assert_false(is_instance_valid(burst), "burst frees itself")


func test_player_projectile_bursts_on_wall_hit() -> void:
	var holder: Node2D = Node2D.new()
	add_child_autofree(holder)
	Fx.container_override = holder
	var shot: Projectile = Projectile.new()
	holder.add_child(shot)
	shot.launch(Vector2(5, 5), Vector2(100, 0), 1, null, true)
	shot._on_body_entered(null)
	Fx.container_override = null
	assert_not_null(holder.get_node_or_null("Prop"), "ember impact spawned in the container")
