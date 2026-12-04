class_name PlayerCombat
extends RefCounted
## Player combat action layer (08 §3.2): Pricket slash A/B, recoil, pogo, Parry/Clash,
## Remelt tap-vs-hold, Ember Shot, hurt i-frames & blink. Numbers come from CombatTuning.

signal slash_started(direction: Vector2, variant: int)
signal pogo_triggered
signal spell_cast(spell_id: String)

var player: Player
var tuning: CombatTuning

var slash_hitbox: Hitbox
var hurtbox: Hurtbox
var slash_visual: Polygon2D
var _parry_spark: Polygon2D
var _spark_frames: int = 0

var slash_variant: int = 1 ## Alternates 0 (A) / 1 (B); toggled before each swing, so the first one is A
var slash_dir: Vector2 = Vector2.RIGHT
var slash_buffer_frames: int = 0
var slash_startup_frames: int = 0
var slash_active_frames: int = 0
var slash_cooldown_frames: int = 0
var recoil_frames: int = 0
var iframe_frames: int = 0
var pending_remelt_frames: int = 0

var _recoil_vel_x: float = 0.0
var _cast_hold_frames: int = 0
var _slash_info: DamageInfo = null
var _slash_reach: float = 40.0 ## body centre -> far edge of the slash hitbox, for the smear radius
var _pogo_done: bool = false
var _recoil_done: bool = false
var _shield_clanged: bool = false
var _handled_enemy_hitboxes: Array[Hitbox] = []
var _parried_or_clashed_entities: Array[Node] = []


func _init(owner_player: Player, combat_tuning: CombatTuning) -> void:
	player = owner_player
	tuning = combat_tuning
	_setup_nodes()


func _setup_nodes() -> void:
	slash_hitbox = player.get_node_or_null("SlashHitbox") as Hitbox
	if slash_hitbox == null:
		slash_hitbox = Hitbox.new()
		slash_hitbox.name = "SlashHitbox"
		slash_hitbox.owner_entity = player
		slash_hitbox.auto_deliver = false
		slash_hitbox.collision_layer = CombatLayers.LAYER_PLAYER_HITBOX
		slash_hitbox.collision_mask = CombatLayers.LAYER_ENEMY_HURTBOX | CombatLayers.LAYER_ENEMY_HITBOX | CombatLayers.LAYER_POGO_SURFACE
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		shape.shape = RectangleShape2D.new()
		slash_hitbox.add_child(shape)
		player.add_child(slash_hitbox)

	hurtbox = player.get_node_or_null("PlayerHurtbox") as Hurtbox
	if hurtbox == null:
		hurtbox = Hurtbox.new()
		hurtbox.name = "PlayerHurtbox"
		hurtbox.owner_entity = player
		hurtbox.collision_layer = CombatLayers.LAYER_PLAYER_HURTBOX
		hurtbox.collision_mask = CombatLayers.LAYER_ENEMY_HITBOX
		var hshape: CollisionShape2D = CollisionShape2D.new()
		hshape.name = "CollisionShape2D"
		var hrect: RectangleShape2D = RectangleShape2D.new()
		hrect.size = player.tuning.hurtbox_size
		hshape.shape = hrect
		hurtbox.add_child(hshape)
		player.add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hurtbox_hit)

	var visual_root: Node = player.get_node_or_null("Visual")
	if visual_root != null:
		slash_visual = visual_root.get_node_or_null("SlashVisual") as Polygon2D
		if slash_visual == null:
			slash_visual = Polygon2D.new()
			slash_visual.name = "SlashVisual"
			slash_visual.color = Color("#f2ead6")
			slash_visual.visible = false
			visual_root.add_child(slash_visual)
		_parry_spark = visual_root.get_node_or_null("ParrySpark") as Polygon2D
		if _parry_spark == null:
			_parry_spark = Polygon2D.new()
			_parry_spark.name = "ParrySpark"
			_parry_spark.top_level = true
			_parry_spark.z_index = 100
			_parry_spark.color = Color("#fff4c2")
			_parry_spark.polygon = PackedVector2Array([
				Vector2(0, -10), Vector2(3, -3), Vector2(10, 0), Vector2(3, 3),
				Vector2(0, 10), Vector2(-3, 3), Vector2(-10, 0), Vector2(-3, -3),
			])
			_parry_spark.visible = false
			visual_root.add_child(_parry_spark)


func set_hurtbox_invulnerable(value: bool) -> void:
	if hurtbox != null:
		hurtbox.invulnerable = value


func start_iframes() -> void:
	var ticks: int = Engine.physics_ticks_per_second
	iframe_frames = maxi(roundi(tuning.player_iframe_time * ticks), 1)
	set_hurtbox_invulnerable(true)


func reset_action_state() -> void:
	slash_buffer_frames = 0
	slash_startup_frames = 0
	slash_active_frames = 0
	slash_cooldown_frames = 0
	recoil_frames = 0
	_cast_hold_frames = 0
	pending_remelt_frames = 0
	if slash_hitbox != null:
		slash_hitbox.deactivate()
	if slash_visual != null:
		slash_visual.visible = false


func is_slashing() -> bool:
	return slash_startup_frames > 0 or slash_active_frames > 0


func step() -> void:
	var ticks: int = Engine.physics_ticks_per_second
	_update_iframes()
	_update_spark()
	_update_recoil()
	slash_cooldown_frames = maxi(slash_cooldown_frames - 1, 0)
	slash_buffer_frames = maxi(slash_buffer_frames - 1, 0)

	var snap: InputSnapshot = player.input()
	if snap.attack_pressed:
		slash_buffer_frames = maxi(roundi(tuning.slash_buffer_time * ticks), 1)

	if _can_act():
		_step_slash(snap, ticks)
		_step_cast_or_remelt(snap, ticks)
	else:
		_cast_hold_frames = 0


func _can_act() -> bool:
	return not player.state_name in [&"hurt", &"dead", &"flicker", &"wall_slide", &"remelt"]


func _step_slash(snap: InputSnapshot, ticks: int) -> void:
	if slash_buffer_frames > 0 and slash_cooldown_frames == 0 and not is_slashing():
		_begin_slash(snap, ticks)
	if slash_startup_frames > 0:
		slash_startup_frames -= 1
		if slash_startup_frames == 0:
			_activate_slash(ticks)
	if slash_active_frames > 0:
		_process_slash_overlaps()
		slash_active_frames -= 1
		if slash_active_frames == 0:
			_deactivate_slash()


func _begin_slash(snap: InputSnapshot, ticks: int) -> void:
	slash_buffer_frames = 0
	slash_variant = 1 - slash_variant
	slash_dir = _resolve_slash_dir(snap)
	slash_startup_frames = maxi(roundi(tuning.slash_startup_time * ticks), 0)
	slash_cooldown_frames = maxi(roundi(tuning.slash_cooldown * ticks), 1)
	_pogo_done = false
	_recoil_done = false
	_shield_clanged = false
	_handled_enemy_hitboxes.clear()
	_parried_or_clashed_entities.clear()
	_configure_slash_geometry()
	slash_started.emit(slash_dir, slash_variant)
	if slash_startup_frames == 0:
		_activate_slash(ticks)


func _activate_slash(ticks: int) -> void:
	slash_active_frames = maxi(roundi(tuning.slash_active_time * ticks), 1)
	var dmg: int = tuning.pricket_damage(GameState.pricket_level)
	_slash_info = DamageInfo.create(dmg, player, slash_dir, tuning.slash_knockback, DamageInfo.Kind.SLASH, false)
	slash_hitbox.collision_mask = CombatLayers.LAYER_ENEMY_HURTBOX | CombatLayers.LAYER_ENEMY_HITBOX
	if slash_dir == Vector2.DOWN:
		slash_hitbox.collision_mask |= CombatLayers.LAYER_POGO_SURFACE
	slash_hitbox.activate(_slash_info)
	# The old white Polygon2D (`slash_visual`) is superseded by the HD crescent smear (D-071); it stays hidden.
	Fx.slash(player, slash_dir, slash_variant, _slash_reach)


func _deactivate_slash() -> void:
	slash_hitbox.deactivate()
	_slash_info = null
	if slash_visual != null:
		slash_visual.visible = false


func _resolve_slash_dir(snap: InputSnapshot) -> Vector2:
	if snap.move_y <= -0.5:
		return Vector2.UP
	if snap.move_y >= 0.5 and not player.is_on_floor():
		return Vector2.DOWN
	return Vector2(float(player.facing), 0.0)


func _configure_slash_geometry() -> void:
	var shape_node: CollisionShape2D = slash_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	var rect: RectangleShape2D = shape_node.shape as RectangleShape2D
	var reach_mult: float = SigilData.combined_mult(&"slash_reach_mult") # Long Spike (+25% reach, 04 §3)
	var offset_mult: float = SigilData.combined_mult(&"slash_offset_mult")
	var size: Vector2
	var offset: Vector2
	if slash_dir == Vector2.UP:
		size = Vector2(tuning.slash_vert_size.x, tuning.slash_vert_size.y * reach_mult)
		offset = Vector2(0.0, tuning.slash_up_offset * offset_mult)
	elif slash_dir == Vector2.DOWN:
		size = Vector2(tuning.slash_vert_size.x, tuning.slash_vert_size.y * reach_mult)
		offset = Vector2(0.0, tuning.slash_down_offset * offset_mult)
	else:
		size = Vector2(tuning.slash_horiz_size.x * reach_mult, tuning.slash_horiz_size.y)
		offset = Vector2(slash_dir.x * tuning.slash_horiz_offset * offset_mult, 0.0)
	rect.size = size
	slash_hitbox.position = offset
	_slash_reach = absf(offset.x) + size.x * 0.5 if slash_dir.y == 0.0 else absf(offset.y) + size.y * 0.5
	if slash_visual != null:
		slash_visual.position = offset
		slash_visual.polygon = _build_slash_polygon(size, slash_dir, slash_variant)


static func _build_slash_polygon(size: Vector2, dir: Vector2, variant: int) -> PackedVector2Array:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	if dir.y == 0.0:
		var flip_y: float = -1.0 if variant == 1 else 1.0
		var sx: float = dir.x
		return PackedVector2Array([
			Vector2(-hx * 0.6 * sx, -hy * 0.8 * flip_y),
			Vector2(hx * 0.7 * sx, -hy * 0.4 * flip_y),
			Vector2(hx * sx, 0.1 * hy * flip_y),
			Vector2(hx * 0.4 * sx, hy * 0.8 * flip_y),
			Vector2(-hx * 0.4 * sx, hy * 0.4 * flip_y),
		])
	var sy: float = dir.y
	var flip_x: float = -1.0 if variant == 1 else 1.0
	return PackedVector2Array([
		Vector2(-hx * 0.8 * flip_x, -hy * 0.5 * sy),
		Vector2(0.0, hy * sy),
		Vector2(hx * 0.8 * flip_x, -hy * 0.3 * sy),
		Vector2(hx * 0.3 * flip_x, -hy * 0.7 * sy),
	])


func _process_slash_overlaps() -> void:
	if _slash_info == null or not slash_hitbox.active:
		return
	var areas: Array[Area2D] = slash_hitbox.current_overlaps()
	for area: Area2D in areas:
		if area is Hitbox and area != slash_hitbox:
			_handle_enemy_hitbox_overlap(area as Hitbox)
	for area: Area2D in areas:
		if area is Hurtbox and area != hurtbox:
			_handle_enemy_hurtbox_overlap(area as Hurtbox)
	if slash_dir == Vector2.DOWN and not _pogo_done:
		for area: Area2D in areas:
			if (area.collision_layer & CombatLayers.LAYER_POGO_SURFACE) != 0:
				_trigger_pogo()
				break


func _handle_enemy_hitbox_overlap(other: Hitbox) -> void:
	if not other.active or other.is_contact_hitbox or _handled_enemy_hitboxes.has(other):
		return
	_handled_enemy_hitboxes.append(other)
	if not other.parryable:
		return
	if other.owner_entity != null and not _parried_or_clashed_entities.has(other.owner_entity):
		_parried_or_clashed_entities.append(other.owner_entity)
	if other.damage_info != null and other.damage_info.attack_id > 0:
		hurtbox.ignore_attack_id(other.damage_info.attack_id)
	var perfect: bool = other.is_in_parry_window(tuning.parry_window_frames)
	if perfect:
		GameState.add_flame(tuning.parry_flame_gain)
		player.air_dash_used = false
		player.air_jump_used = false
		if other is Projectile:
			(other as Projectile).deflect(slash_dir, tuning.parry_projectile_damage_mult)
		elif other.owner_entity != null and other.owner_entity.has_method("on_parried"):
			other.owner_entity.call("on_parried", tuning.parry_stun_small, slash_dir)
		_show_spark(other.global_position)
		Hitstop.freeze_combat(tuning.parry_hitstop, player, [other.owner_entity])
		CameraRig.shake_current(player.get_tree(), tuning.parry_screenshake_intensity, tuning.parry_screenshake_duration)
		EventBus.parry_triggered.emit(true, other.global_position)
	else:
		var push_dir: float = -slash_dir.x if slash_dir.x != 0.0 else signf(player.global_position.x - other.global_position.x)
		if push_dir == 0.0:
			push_dir = -float(player.facing)
		apply_recoil(push_dir, tuning.clash_knockback_speed, tuning.clash_knockback_duration)
		if other.owner_entity != null and other.owner_entity.has_method("on_clashed"):
			other.owner_entity.call("on_clashed", slash_dir, tuning.clash_knockback_speed, tuning.clash_knockback_duration)
		Hitstop.freeze_combat(tuning.clash_hitstop, player, [other.owner_entity])
		EventBus.parry_triggered.emit(false, other.global_position)


func _handle_enemy_hurtbox_overlap(target_hurtbox: Hurtbox) -> void:
	if target_hurtbox.owner_entity != null and _parried_or_clashed_entities.has(target_hurtbox.owner_entity):
		return
	if target_hurtbox.owner_entity != null and target_hurtbox.owner_entity.has_method("is_attack_shielded"):
		if bool(target_hurtbox.owner_entity.call("is_attack_shielded", slash_dir, player.global_position)):
			# A blocked swing stays blocked for this entity even if its guard drops next frame.
			if not _parried_or_clashed_entities.has(target_hurtbox.owner_entity):
				_parried_or_clashed_entities.append(target_hurtbox.owner_entity)
			if not _shield_clanged:
				_shield_clanged = true
				Fx.clang(player.get_tree(), _blow_point(target_hurtbox), slash_dir)
				Sfx.play(&"hit_armor")
				if slash_dir == Vector2.DOWN and not _pogo_done:
					_trigger_pogo()
				elif slash_dir.y == 0.0:
					apply_recoil(-slash_dir.x, tuning.clash_knockback_speed, tuning.clash_knockback_duration)
				Hitstop.freeze_combat(tuning.clash_hitstop, player, [target_hurtbox.owner_entity])
			return
	if target_hurtbox.receive_hit(slash_hitbox, _slash_info):
		Fx.hit(player.get_tree(), _blow_point(target_hurtbox), slash_dir)
		Sfx.play(&"hit_flesh")
		if target_hurtbox.grants_flame:
			var flame_gain: int = tuning.flame_hit_gain + SigilData.total_flame_per_hit_bonus() # Kindling bonus/hit (04 §3)
			GameState.add_flame(flame_gain)
		Hitstop.freeze_combat(tuning.hit_enemy_hitstop, player, [target_hurtbox.owner_entity])
		if slash_dir == Vector2.DOWN and not _pogo_done:
			_trigger_pogo()
		elif slash_dir.y == 0.0 and not _recoil_done:
			_recoil_done = true
			apply_recoil(-slash_dir.x, tuning.slash_recoil_speed, tuning.slash_recoil_duration)


## Where the blow lands: on the target's side nearest to the blade, not at its centre.
func _blow_point(target_hurtbox: Hurtbox) -> Vector2:
	return slash_hitbox.global_position.lerp(target_hurtbox.global_position, 0.65)


func _trigger_pogo() -> void:
	_pogo_done = true
	player.velocity.y = tuning.pogo_velocity
	player.air_dash_used = false
	player.air_jump_used = false
	if player.state_name == &"glide":
		player.request_state(&"fall")
	pogo_triggered.emit()


func apply_recoil(dir_x: float, speed: float, duration: float) -> void:
	if dir_x == 0.0:
		return
	var ticks: int = Engine.physics_ticks_per_second
	_recoil_vel_x = signf(dir_x) * speed
	recoil_frames = maxi(roundi(duration * ticks), 1)
	player.velocity.x = _recoil_vel_x


func _update_recoil() -> void:
	if recoil_frames <= 0:
		return
	player.velocity.x = _recoil_vel_x
	recoil_frames -= 1


func _step_cast_or_remelt(snap: InputSnapshot, ticks: int) -> void:
	var tap_frames: int = maxi(roundi(tuning.remelt_tap_threshold * ticks), 1)
	if snap.cast_pressed:
		if not player.is_on_floor() or GameState.wax >= GameState.wax_max or absf(snap.move_x) > 0.5 or GameState.flame < tuning.remelt_cost:
			_try_cast_ember_shot(snap)
			return
		_cast_hold_frames = 1
		return
	if _cast_hold_frames <= 0:
		return
	if not snap.cast_held or absf(snap.move_x) > 0.5 or not player.is_on_floor():
		_cast_hold_frames = 0
		_try_cast_ember_shot(snap)
		return
	_cast_hold_frames += 1
	if _cast_hold_frames > tap_frames:
		pending_remelt_frames = _cast_hold_frames
		_cast_hold_frames = 0
		player.request_state(&"remelt")


func _try_cast_ember_shot(snap: InputSnapshot) -> bool:
	var level: int = GameState.get_spell_level("spell_shot")
	if level <= 0 or not GameState.spend_flame(tuning.ember_shot_cost):
		return false
	var dir: int = int(signf(snap.move_x)) if absf(snap.move_x) >= 0.5 else player.facing
	if dir == 0:
		dir = 1
	var dmg: int = tuning.ember_shot_damage_lv2 if level >= 2 else tuning.ember_shot_damage_lv1
	var pierce: int = -1 if level >= 2 else tuning.ember_shot_pierce_lv1
	var proj: Projectile = Projectile.new()
	# Spells live in the room so they freeze with hitstop and are freed on room change (08 §3.3).
	var container: Node = RoomManager.current_room if is_instance_valid(RoomManager.current_room) else player.get_parent()
	if container == null:
		container = player.get_tree().current_scene
	container.add_child(proj)
	proj.launch(
		player.global_position + Vector2(dir * 10.0, -2.0),
		Vector2(dir * tuning.ember_shot_speed, 0.0),
		dmg,
		player,
		true,
		false,
		pierce,
		tuning.ember_shot_lifetime,
		tuning.ember_shot_size
	)
	spell_cast.emit("spell_shot")
	return true


func _on_hurtbox_hit(info: DamageInfo, _hitbox: Hitbox) -> void:
	player.take_damage(info)


func _update_iframes() -> void:
	var visual: CanvasItem = player.get_node_or_null("Visual") as CanvasItem
	if iframe_frames <= 0:
		set_hurtbox_invulnerable(player.state_name == &"dead")
		if visual != null:
			visual.visible = true
		return
	iframe_frames -= 1
	set_hurtbox_invulnerable(true)
	if visual != null:
		var interval: int = maxi(tuning.player_blink_interval_frames, 1)
		visual.visible = (iframe_frames / interval) % 2 == 0
	if iframe_frames == 0:
		set_hurtbox_invulnerable(false)
		if visual != null:
			visual.visible = true


func _show_spark(world_pos: Vector2) -> void:
	if _parry_spark == null:
		return
	_parry_spark.global_position = world_pos
	_parry_spark.visible = true
	_spark_frames = 8
	Fx.parry(player.get_tree(), world_pos, slash_dir)


func _update_spark() -> void:
	if _spark_frames <= 0 or _parry_spark == null:
		return
	_spark_frames -= 1
	if _spark_frames == 0:
		_parry_spark.visible = false
