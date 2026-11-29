class_name Gravewarden
extends BossBase
## The Gravewarden — R1 Boss (06 §5.2):
## HP 140, Stagger every 35 dmg, Phases: P1 (100-60%), P2 (60-25%), P3 (< 25%).
## Attacks:
##  1. Shovel Sweep (P1+): 0.55s parryable warm telegraph -> 96x24px horizontal sweep; punish 0.7s.
##  2. Grave Toss (P1+): 0.5s telegraph -> arcing dirt clod (parryable deflect); P2: 2 clods + 1 unparryable tombstone.
##  3. Murder of Crows (P1+): 0.6s telegraph -> summons 3 crows (5 in P2+) spaced over 1.2s punish window; 1-hit (+Flame).
##  4. Dig Under (P2+): 0.7s underground mound under player -> unparryable upward 64px shovel erupt; punish 0.9s.
##  5. Open the Graves (P3 once): 1.0s ground slam -> 3 Gutterlings in waves + heavy rain (-4 Flame/s outdoors) + 2s Gloam puddles.

enum State { IDLE, TELEGRAPH, ACTIVE, CHANNEL_CROWS, DIG_MOUND, OPEN_GRAVES, PUNISH }

var ai_state: State = State.IDLE
var current_attack: StringName = &""
var heavy_rain_active: bool = false

var _state_frames: int = 0
var _did_open_graves: bool = false
var _pending_open_graves: bool = false
var _lantern: Polygon2D = null
var _shovel: Polygon2D = null
var _crow_queue: int = 0
var _crow_timer_frames: int = 0
var _dig_target_pos: Vector2 = Vector2.ZERO
var _mound_visual: Polygon2D = null
var _rain_accum: float = 0.0
var _puddle_cooldown: float = 2.8
var _wave_cooldown: float = 10.0
var _summons: Array[Node] = []
var _puddles: Array[Hitbox] = []
var _crow_data: EnemyData = null
var _gutterling_data: EnemyData = null


func _ready() -> void:
	boss_display_name = "BOSS_GRAVEWARDEN"
	stagger_threshold = 35
	super._ready()
	_init_minion_data()


func _exit_tree() -> void:
	_clear_summons()
	super._exit_tree()


func _init_minion_data() -> void:
	_crow_data = EnemyData.new()
	_crow_data.enemy_id = "grave_crow"
	_crow_data.max_hp = 1
	_crow_data.contact_damage = 1
	_crow_data.attack_damage = 1
	_crow_data.obol_reward = 0
	_crow_data.move_speed = 90.0
	_crow_data.detect_range = 900.0
	_crow_data.telegraph_time = 0.25
	_crow_data.swoop_speed = 235.0
	_crow_data.body_size = Vector2(14, 12)
	_crow_data.has_gravity = false
	_gutterling_data = ResourceLoader.load("res://data/enemies/gutterling.tres") as EnemyData


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#444c44")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	_shovel = Polygon2D.new()
	_shovel.name = "Shovel"
	_shovel.color = Color("#707a88")
	_shovel.polygon = PackedVector2Array([
		Vector2(hx - 2.0, -hy + 4.0),
		Vector2(hx + 6.0, -hy + 4.0),
		Vector2(hx + 8.0, hy - 2.0),
		Vector2(hx - 4.0, hy - 2.0),
	])
	visual.add_child(_shovel)
	_lantern = Polygon2D.new()
	_lantern.name = "StormLantern"
	_lantern.color = Color("#e28f3d")
	_lantern.polygon = PackedVector2Array([
		Vector2(-hx - 5.0, 2.0),
		Vector2(-hx + 1.0, 2.0),
		Vector2(-hx + 1.0, 12.0),
		Vector2(-hx - 5.0, 12.0),
	])
	visual.add_child(_lantern)


func desired_phase_for_ratio(hp_ratio: float) -> int:
	if hp_ratio < 0.25:
		return 3
	if hp_ratio <= 0.60:
		return 2
	return 1


func on_phase_entered(new_phase: int) -> void:
	if new_phase >= 3:
		if _lantern != null:
			_lantern.color = Color("#9a84a0")
		if not _did_open_graves:
			_pending_open_graves = true
			_start_open_the_graves()


func on_staggered() -> void:
	_restore_from_underground()
	ai_state = State.IDLE
	current_attack = &""
	visual.scale = Vector2(float(facing), 0.85)
	_refresh_contact_hitbox()


func on_stagger_recovered() -> void:
	visual.scale = Vector2(float(facing), 1.0)
	if _pending_open_graves and not _did_open_graves:
		_start_open_the_graves()
		return
	_enter_idle(16)


func ai_step(delta: float) -> void:
	if heavy_rain_active:
		_step_p3_hazards(delta)
	if _pending_open_graves and not _did_open_graves and ai_state != State.OPEN_GRAVES:
		_start_open_the_graves()
	var p: Player = _find_player()
	match ai_state:
		State.IDLE:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_choose_next_attack(p)
		State.TELEGRAPH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			var parry_hint: bool = current_attack in [&"shovel_sweep", &"grave_toss"]
			if parry_hint and _state_frames <= 6:
				show_telegraph(true, true, Vector2(facing * 18.0, 0.0))
			if _state_frames <= 0:
				_begin_active(p)
		State.ACTIVE:
			_step_active(delta)
		State.CHANNEL_CROWS:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			_crow_timer_frames -= 1
			if _crow_queue > 0 and _crow_timer_frames <= 0:
				_spawn_single_crow(p)
				_crow_queue -= 1
				_crow_timer_frames = roundi(0.4 * Engine.physics_ticks_per_second) # 06 §5.2: one crow every 0.4 s
			if _state_frames <= 0:
				_enter_idle(14)
		State.DIG_MOUND:
			velocity = Vector2.ZERO
			_state_frames -= 1
			if _state_frames <= 0:
				_emerge_from_dig()
		State.OPEN_GRAVES:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_execute_open_the_graves()
		State.PUNISH:
			apply_gravity(delta)
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				_enter_idle(14)


func _enter_idle(frames: int) -> void:
	ai_state = State.IDLE
	_state_frames = frames


func _choose_next_attack(p: Player) -> void:
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 6.0:
			facing = 1 if dx > 0.0 else -1
	var dist: float = absf(p.global_position.x - global_position.x) if p != null else 120.0
	var weights: Dictionary = {
		&"shovel_sweep": 3.0 if dist < 110.0 else 1.2,
		&"grave_toss": 2.4 if dist >= 80.0 else 1.4,
		&"murder_of_crows": 1.6,
	}
	if phase >= 2:
		weights[&"dig_under"] = 2.2 if dist >= 96.0 else 1.3
	current_attack = pick_weighted_attack(weights)
	start_attack(current_attack, p)


## Public helper so both AI selection and deterministic tests can trigger any move.
func start_attack(attack_id: StringName, p: Player = null) -> void:
	current_attack = attack_id
	var ticks: int = Engine.physics_ticks_per_second
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 6.0:
			facing = 1 if dx > 0.0 else -1
	match attack_id:
		&"shovel_sweep":
			ai_state = State.TELEGRAPH
			_state_frames = roundi(0.55 * ticks)
		&"grave_toss":
			ai_state = State.TELEGRAPH
			_state_frames = roundi(0.50 * ticks)
		&"murder_of_crows":
			ai_state = State.TELEGRAPH
			_state_frames = roundi(0.60 * ticks)
			show_telegraph(false, true, Vector2(-facing * 12.0, 4.0))
		&"dig_under":
			_begin_dig_under(p)
		&"open_the_graves":
			_start_open_the_graves()


func _begin_active(p: Player) -> void:
	show_telegraph(true, false)
	var ticks: int = Engine.physics_ticks_per_second
	match current_attack:
		&"shovel_sweep":
			ai_state = State.ACTIVE
			contact_hitbox.deactivate()
			_state_frames = roundi(0.16 * ticks)
			_activate_box(Vector2(96.0, 24.0), Vector2(facing * 48.0, 6.0), true)
			velocity.x = facing * 65.0
		&"grave_toss":
			_fire_grave_toss(p)
			ai_state = State.PUNISH
			_state_frames = roundi(0.5 * ticks)
		&"murder_of_crows":
			ai_state = State.CHANNEL_CROWS
			_crow_queue = 5 if phase >= 2 else 3
			_crow_timer_frames = 1
			_state_frames = roundi(1.2 * ticks)


func _step_active(delta: float) -> void:
	apply_gravity(delta)
	if current_attack == &"shovel_sweep":
		move_and_slide()
	else:
		velocity.x = 0.0
		move_and_slide()
	_state_frames -= 1
	if _state_frames <= 0:
		attack_hitbox.deactivate()
		_refresh_contact_hitbox()
		velocity.x = 0.0
		var punish_sec: float = 0.9 if current_attack == &"dig_under" else 0.7
		ai_state = State.PUNISH
		_state_frames = roundi(punish_sec * Engine.physics_ticks_per_second)


func _activate_box(size: Vector2, offset: Vector2, parryable_flag: bool) -> void:
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	(ashape.shape as RectangleShape2D).size = size
	attack_hitbox.position = offset
	var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, parryable_flag)
	attack_hitbox.activate(info)


func _fire_grave_toss(p: Player) -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var target_x: float = p.global_position.x if p != null else global_position.x + facing * 140.0
	_spawn_arc_projectile(container, target_x, -210.0, true, Vector2(10.0, 10.0))
	if phase >= 2:
		_spawn_arc_projectile(container, target_x + facing * 42.0, -240.0, true, Vector2(10.0, 10.0))
		_spawn_arc_projectile(container, target_x - facing * 24.0, -270.0, false, Vector2(16.0, 20.0))


func _spawn_arc_projectile(container: Node, target_x: float, up_vel: float, parryable_flag: bool, size: Vector2) -> void:
	var proj: Projectile = Projectile.new()
	container.add_child(proj)
	var grav: float = 460.0
	var flight_t: float = maxf(2.0 * absf(up_vel) / grav, 0.45)
	var vx: float = clampf((target_x - global_position.x) / flight_t, -260.0, 260.0)
	if absf(vx) < 55.0:
		vx = facing * 90.0
	proj.arc_gravity = grav
	proj.launch(
		global_position + Vector2(facing * 14.0, -8.0),
		Vector2(vx, up_vel),
		data.attack_damage,
		self,
		false,
		parryable_flag,
		0,
		2.5,
		size
	)
	_summons.append(proj)


func _spawn_single_crow(p: Player) -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var crow: GloamCrow = GloamCrow.new()
	crow.data = _crow_data
	var offset_x: float = randf_range(-44.0, 44.0)
	var spawn_pos: Vector2 = global_position + Vector2(offset_x, -52.0)
	var room: Room = container as Room
	if room != null:
		spawn_pos.x = clampf(spawn_pos.x, room.bounds.position.x + 36.0, room.bounds.end.x - 36.0)
		spawn_pos.y = maxf(spawn_pos.y, room.bounds.position.y + 36.0)
	crow.position = container.to_local(spawn_pos)
	container.add_child(crow)
	_summons.append(crow)
	if p != null:
		crow.facing = 1 if p.global_position.x > crow.global_position.x else -1


func _begin_dig_under(p: Player) -> void:
	ai_state = State.DIG_MOUND
	current_attack = &"dig_under"
	_state_frames = roundi(0.7 * Engine.physics_ticks_per_second)
	contact_hitbox.deactivate()
	hurtbox.set_deferred(&"monitorable", false)
	visual.visible = false
	_dig_target_pos = global_position
	if p != null:
		var room: Room = get_parent() as Room
		var tx: float = p.global_position.x
		if room != null:
			tx = clampf(tx, room.bounds.position.x + 32.0, room.bounds.end.x - 32.0)
		_dig_target_pos = Vector2(tx, global_position.y)
	_spawn_dig_mound(_dig_target_pos)


func _spawn_dig_mound(pos: Vector2) -> void:
	if _mound_visual != null and is_instance_valid(_mound_visual):
		_mound_visual.queue_free()
	var container: Node = get_parent()
	if container == null:
		return
	_mound_visual = Polygon2D.new()
	_mound_visual.color = Color("#9a84a0")
	_mound_visual.polygon = PackedVector2Array([
		Vector2(-18.0, 22.0), Vector2(-10.0, 4.0), Vector2(10.0, 4.0), Vector2(18.0, 22.0),
	])
	_mound_visual.global_position = pos
	container.add_child(_mound_visual)


func _emerge_from_dig() -> void:
	global_position = _dig_target_pos
	_restore_from_underground()
	ai_state = State.ACTIVE
	_state_frames = roundi(0.18 * Engine.physics_ticks_per_second)
	# Unparryable upward shovel burst, 4 tiles tall (64 px)
	_activate_box(Vector2(36.0, 64.0), Vector2(0.0, -10.0), false)
	CameraRig.shake_current(get_tree(), 3.0, 0.12)


func _restore_from_underground() -> void:
	visual.visible = true
	hurtbox.set_deferred(&"monitorable", true)
	if _mound_visual != null and is_instance_valid(_mound_visual):
		_mound_visual.queue_free()
		_mound_visual = null


func _start_open_the_graves() -> void:
	if _did_open_graves:
		return
	_restore_from_underground()
	attack_hitbox.deactivate()
	_refresh_contact_hitbox()
	current_attack = &"open_the_graves"
	ai_state = State.OPEN_GRAVES
	_state_frames = roundi(1.0 * Engine.physics_ticks_per_second)
	show_telegraph(false, true, Vector2(0.0, 8.0))


func _execute_open_the_graves() -> void:
	_did_open_graves = true
	_pending_open_graves = false
	show_telegraph(true, false)
	heavy_rain_active = true
	_rain_accum = 0.0
	_puddle_cooldown = 1.5
	_wave_cooldown = 10.0
	var rain_zone: RainZone = _find_rain_zone()
	if rain_zone != null:
		rain_zone.drain_rate = 4.0
	_spawn_grave_gutterlings()
	CameraRig.shake_current(get_tree(), 4.0, 0.25)
	_enter_idle(18)


func _find_rain_zone() -> RainZone:
	var room: Room = get_parent() as Room
	if room == null:
		return null
	for child: Node in room.get_children():
		if child is RainZone:
			return child as RainZone
	return null


func _spawn_grave_gutterlings() -> void:
	var container: Node = get_parent()
	if container == null or _gutterling_data == null:
		return
	var room: Room = container as Room
	var offsets: Array[float] = [-140.0, 0.0, 140.0]
	var alive: int = 0
	for s: Node in _summons:
		if is_instance_valid(s) and s is Gutterling:
			alive += 1
	for off: float in offsets:
		if alive >= 3:
			break
		var g: Gutterling = Gutterling.new()
		g.data = _gutterling_data
		var gx: float = global_position.x + off
		if room != null:
			gx = clampf(gx, room.bounds.position.x + 36.0, room.bounds.end.x - 36.0)
		g.position = container.to_local(Vector2(gx, global_position.y + 8.0))
		container.add_child(g)
		_summons.append(g)
		alive += 1


func _step_p3_hazards(delta: float) -> void:
	for idx: int in range(_puddles.size() - 1, -1, -1):
		var pud: Hitbox = _puddles[idx]
		if not is_instance_valid(pud):
			_puddles.remove_at(idx)
			continue
		var ttl: float = float(pud.get_meta("ttl", 0.0)) - delta
		if ttl <= 0.0:
			_puddles.remove_at(idx)
			pud.queue_free()
		else:
			pud.set_meta("ttl", ttl)

	var p: Player = _find_player()
	var rain_zone: RainZone = _find_rain_zone()
	if rain_zone != null:
		rain_zone.drain_rate = 4.0
	elif p != null and not _is_player_sheltered(p):
		_rain_accum += 4.0 * delta # Fallback if tested without RainZone (06 §5.2)
		if _rain_accum >= 1.0:
			var whole: int = int(_rain_accum)
			_rain_accum -= float(whole)
			GameState.lose_flame(whole)
	else:
		_rain_accum = 0.0

	_puddle_cooldown -= delta
	if _puddle_cooldown <= 0.0:
		_puddle_cooldown = 3.2
		_spawn_gloam_puddle()

	_wave_cooldown -= delta
	if _wave_cooldown <= 0.0:
		_wave_cooldown = 10.0
		_spawn_grave_gutterlings()


func _is_player_sheltered(p: Player) -> bool:
	var room: Room = get_parent() as Room
	var top_y: float = room.to_global(room.bounds.position).y if room != null else p.global_position.y - 160.0
	return RainZone.is_point_sheltered(get_world_2d(), p.global_position, top_y)


func _spawn_gloam_puddle() -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var puddle: Hitbox = Hitbox.new()
	puddle.owner_entity = self
	puddle.collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
	puddle.collision_mask = CombatLayers.LAYER_PLAYER_HURTBOX
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(44.0, 10.0)
	shape_node.shape = rect
	puddle.add_child(shape_node)
	var poly: Polygon2D = Polygon2D.new()
	poly.color = Color("#9a84a0", 0.78)
	poly.polygon = PackedVector2Array([
		Vector2(-22.0, -5.0), Vector2(22.0, -5.0), Vector2(22.0, 5.0), Vector2(-22.0, 5.0),
	])
	puddle.add_child(poly)
	puddle.position = container.to_local(global_position + Vector2(0.0, data.body_size.y * 0.5 - 3.0))
	puddle.set_meta("ttl", 2.0)
	container.add_child(puddle)
	puddle.activate(DamageInfo.create(1, self, Vector2.UP, 0.0, DamageInfo.Kind.HAZARD, false))
	_puddles.append(puddle)


func _on_died() -> void:
	heavy_rain_active = false
	var rain_zone: RainZone = _find_rain_zone()
	if rain_zone != null:
		rain_zone.drain_rate = rain_zone.base_drain_rate # heavy rain ends with the boss
	_restore_from_underground()
	_clear_summons()
	super._on_died()


func _clear_summons() -> void:
	if _mound_visual != null and is_instance_valid(_mound_visual):
		_mound_visual.queue_free()
		_mound_visual = null
	for pud: Hitbox in _puddles:
		if is_instance_valid(pud):
			pud.queue_free()
	_puddles.clear()
	for s: Node in _summons:
		if is_instance_valid(s):
			s.queue_free()
	_summons.clear()
