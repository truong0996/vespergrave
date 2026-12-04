class_name EnemyBase
extends CharacterBody2D
## Base class for enemies (06 §2, 08 §2). Owns Health, Hurtbox, ContactHitbox, AttackHitbox,
## white hit-flash, knockback, Parry/Clash stun, and Obol drops on death.

const COMBAT_TUNING_PATH: String = CombatTuning.PATH

@export var data: EnemyData
@export var persist_id: String = ""
@export var is_unique: bool = false
## +1 facing right, -1 facing left.
@export var facing: int = -1

var combat_tuning: CombatTuning
var health: Health
var hurtbox: Hurtbox
var contact_hitbox: Hitbox
var attack_hitbox: Hitbox
var visual: Node2D
var body_poly: Polygon2D
var sprite_node: Sprite2D = null
var telegraph_node: Polygon2D
## Sprite-strip driver (M6-3); null for enemies still on the polygon/Golden placeholder.
var anim: EnemyAnim = null

var stun_frames: int = 0
var _flash_frames: int = 0
var _knockback_frames: int = 0
var _knockback_vel_x: float = 0.0


func _ready() -> void:
	combat_tuning = load(COMBAT_TUNING_PATH) as CombatTuning
	if data == null:
		data = EnemyData.new()
	add_to_group(&"enemies")
	collision_layer = CombatLayers.LAYER_ENEMY_BODY
	collision_mask = CombatLayers.LAYER_WORLD
	_setup_components()
	_build_visuals()
	_refresh_contact_hitbox()
	_update_anim() # show the first pose immediately (no texture-less first frame)


func _setup_components() -> void:
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col == null:
		col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		add_child(col)
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = data.body_size
	col.shape = rect

	health = Health.new()
	health.name = "Health"
	health.max_hp = data.max_hp
	add_child(health)
	health.reset(data.max_hp)
	health.died.connect(_on_died)

	hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.owner_entity = self
	hurtbox.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	hurtbox.collision_mask = CombatLayers.LAYER_PLAYER_HITBOX
	var hurt_shape: CollisionShape2D = CollisionShape2D.new()
	var hurt_rect: RectangleShape2D = RectangleShape2D.new()
	var pad: float = combat_tuning.enemy_hurtbox_padding
	hurt_rect.size = data.body_size + Vector2(pad, pad)
	hurt_shape.shape = hurt_rect
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hurtbox_hit)

	contact_hitbox = Hitbox.new()
	contact_hitbox.name = "ContactHitbox"
	contact_hitbox.is_contact_hitbox = true
	contact_hitbox.owner_entity = self
	contact_hitbox.collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
	contact_hitbox.collision_mask = CombatLayers.LAYER_PLAYER_HURTBOX
	contact_hitbox.add_to_group(&"debug_enemy_hitbox")
	var cshape: CollisionShape2D = CollisionShape2D.new()
	var crect: RectangleShape2D = RectangleShape2D.new()
	var inset: float = combat_tuning.enemy_contact_hitbox_inset
	var min_side: float = combat_tuning.enemy_contact_hitbox_min
	crect.size = Vector2(maxf(data.body_size.x - inset, min_side), maxf(data.body_size.y - inset, min_side))
	cshape.shape = crect
	contact_hitbox.add_child(cshape)
	add_child(contact_hitbox)

	attack_hitbox = Hitbox.new()
	attack_hitbox.name = "AttackHitbox"
	attack_hitbox.is_contact_hitbox = false
	attack_hitbox.owner_entity = self
	attack_hitbox.collision_layer = CombatLayers.LAYER_ENEMY_HITBOX
	attack_hitbox.collision_mask = CombatLayers.LAYER_PLAYER_HURTBOX
	attack_hitbox.add_to_group(&"debug_enemy_hitbox")
	var ashape: CollisionShape2D = CollisionShape2D.new()
	ashape.name = "CollisionShape2D"
	var arect: RectangleShape2D = RectangleShape2D.new()
	arect.size = data.body_size
	ashape.shape = arect
	attack_hitbox.add_child(ashape)
	add_child(attack_hitbox)


func _build_visuals() -> void:
	visual = Node2D.new()
	visual.name = "Visual"
	add_child(visual)

	body_poly = Polygon2D.new()
	body_poly.name = "Body"
	body_poly.color = Color("#4b3754") # Ramp G Gloam
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	body_poly.polygon = PackedVector2Array([
		Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy),
	])
	HitFlash.attach_material(body_poly)
	visual.add_child(body_poly)

	var gloam: Polygon2D = Polygon2D.new()
	gloam.name = "GloamFlame"
	gloam.color = Color("#9a84a0") # Ramp G bright
	gloam.position = Vector2(0.0, -hy - 3.0)
	gloam.polygon = PackedVector2Array([
		Vector2(0, -4), Vector2(2.5, 0), Vector2(0, 3), Vector2(-2.5, 0),
	])
	visual.add_child(gloam)

	telegraph_node = Polygon2D.new()
	telegraph_node.name = "Telegraph"
	telegraph_node.visible = false
	telegraph_node.polygon = PackedVector2Array([
		Vector2(0, -6), Vector2(2, -2), Vector2(6, 0), Vector2(2, 2),
		Vector2(0, 6), Vector2(-2, 2), Vector2(-6, 0), Vector2(-2, -2),
	])
	visual.add_child(telegraph_node)


## Replaces the placeholder polygons with the `<prefix>_*` strips of `assets/enemies/` (or `dir`).
func _attach_anim(prefix: String, dir: String = EnemyAnim.ENEMY_DIR) -> void:
	anim = EnemyAnim.attach(self, dir, prefix)


## Override: strip name (without the enemy prefix) for the current AI state; &"" keeps the current one.
func _desired_anim() -> StringName:
	return &""


## Override: true while `_desired_anim()` is a telegraph windup that should freeze on its first frame
## until the attack goes live (the next `play()` of the same strip resumes it).
func _anim_is_windup() -> bool:
	return false


func _update_anim() -> void:
	if anim == null:
		return
	var wanted: StringName = _desired_anim()
	if wanted == &"":
		return
	if _anim_is_windup():
		anim.hold(wanted)
	else:
		anim.play(wanted)


func _refresh_contact_hitbox() -> void:
	if data.contact_damage <= 0:
		contact_hitbox.deactivate()
		return
	var info: DamageInfo = DamageInfo.create(
		data.contact_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.CONTACT, false
	)
	info.attack_id = 0 # Hitbox generates a fresh attack_id per contact delivery
	contact_hitbox.activate(info)


func _physics_process(delta: float) -> void:
	_update_flash()
	_update_anim()
	if _knockback_frames > 0:
		_knockback_frames -= 1
		velocity.x = _knockback_vel_x
		if data.has_gravity:
			apply_gravity(delta)
		move_and_slide()
		return
	if stun_frames > 0:
		stun_frames -= 1
		velocity.x = 0.0
		if data.has_gravity:
			apply_gravity(delta)
		move_and_slide()
		return
	ai_step(delta)
	_sync_visual_facing()


## Override in subclasses.
func ai_step(delta: float) -> void:
	if data.has_gravity:
		apply_gravity(delta)
	move_and_slide()


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + data.gravity * delta, data.max_fall_speed)


func is_attack_shielded(_attack_dir: Vector2, _attacker_pos: Vector2) -> bool:
	return false


func on_parried(duration_sec: float, slash_dir: Vector2) -> void:
	attack_hitbox.deactivate()
	show_telegraph(true, false)
	var ticks: int = Engine.physics_ticks_per_second
	stun_frames = maxi(roundi(duration_sec * ticks), 1)
	_apply_knockback(slash_dir.x, combat_tuning.enemy_parry_knockback_speed, combat_tuning.enemy_parry_knockback_duration)
	on_stunned()


func on_clashed(slash_dir: Vector2, speed: float, duration: float) -> void:
	attack_hitbox.deactivate()
	show_telegraph(true, false)
	_apply_knockback(slash_dir.x, speed, duration)
	on_attack_interrupted()


func on_stunned() -> void:
	pass


func on_attack_interrupted() -> void:
	pass


## True during the last `enemy_telegraph_flash_frames` of a telegraph (03 §3.2 warm/purple flash).
func in_telegraph_flash(frames_left: int) -> bool:
	return frames_left <= combat_tuning.enemy_telegraph_flash_frames


## Probes for a ledge just past the body edge (`body_size.x / 2 + data.ledge_probe_margin`).
func is_ledge_ahead_of_body() -> bool:
	return is_ledge_ahead(data.body_size.x * 0.5 + data.ledge_probe_margin)


## Turns toward `target_x` unless it is within `deadzone` px (avoids jitter when overlapping).
func face_toward_x(target_x: float, deadzone: float) -> void:
	var dx: float = target_x - global_position.x
	if absf(dx) > deadzone:
		facing = 1 if dx > 0.0 else -1


func show_telegraph(parryable: bool, active: bool, offset: Vector2 = Vector2.ZERO) -> void:
	if telegraph_node == null:
		return
	if active and not telegraph_node.visible:
		Sfx.play_at(&"telegraph", global_position)
	telegraph_node.visible = active
	if not active:
		return
	telegraph_node.position = offset
	# 03 §3.2 & 11 §2: warm flash Ramp F (#ffc857) = parryable; purple smoke Ramp G (#9a84a0) = unparryable.
	telegraph_node.color = Color("#ffc857") if parryable else Color("#9a84a0")


func is_ledge_ahead(probe_dist: float = 10.0) -> bool:
	if not is_on_floor():
		return false
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space == null:
		return false
	var start: Vector2 = global_position + Vector2(facing * probe_dist, 0.0)
	var end: Vector2 = start + Vector2(0.0, data.body_size.y * 0.5 + 8.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start, end, CombatLayers.LAYER_WORLD)
	query.exclude = [get_rid()]
	return space.intersect_ray(query).is_empty()


func _find_player() -> Player:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(&"player") as Player


func _sync_visual_facing() -> void:
	if visual != null and facing != 0:
		visual.scale.x = float(facing)


func _on_hurtbox_hit(info: DamageInfo, _hitbox: Hitbox) -> void:
	if health.is_dead():
		return
	health.apply_damage(info)
	if health.is_dead():
		return
	_trigger_flash()
	if data.knockback_resist < 1.0:
		var push_x: float = signf(info.direction.x)
		if push_x == 0.0:
			push_x = signf(global_position.x - info.origin.x)
		var speed: float = data.light_knockback_speed * (1.0 - data.knockback_resist)
		_apply_knockback(push_x, speed, data.light_knockback_time)


func _trigger_flash() -> void:
	var ticks: int = Engine.physics_ticks_per_second
	_flash_frames = maxi(roundi(combat_tuning.hit_enemy_flash_time * ticks), 1)
	HitFlash.set_flash(body_poly, true)
	if sprite_node != null:
		HitFlash.set_flash(sprite_node, true)


func _update_flash() -> void:
	if _flash_frames <= 0:
		return
	_flash_frames -= 1
	if _flash_frames == 0:
		HitFlash.set_flash(body_poly, false)
		if sprite_node != null:
			HitFlash.set_flash(sprite_node, false)


func _apply_knockback(dir_x: float, speed: float, duration: float) -> void:
	if dir_x == 0.0 or speed <= 0.0:
		return
	var ticks: int = Engine.physics_ticks_per_second
	_knockback_vel_x = signf(dir_x) * speed
	_knockback_frames = maxi(roundi(duration * ticks), 1)


func _on_died() -> void:
	attack_hitbox.deactivate()
	contact_hitbox.deactivate()
	if persist_id != "":
		if is_unique:
			GameState.set_flag(persist_id, true)
		else:
			GameState.session_kills[persist_id] = true
	Hitstop.freeze_combat(combat_tuning.kill_enemy_hitstop, _find_player(), [self])
	CameraRig.shake_current(get_tree(), combat_tuning.kill_screenshake_intensity, combat_tuning.kill_screenshake_duration)
	_spawn_obols()
	Fx.enemy_death(get_tree(), global_position, data.body_size)
	EventBus.enemy_killed.emit(self, data.obol_reward)
	queue_free()


func _spawn_obols() -> void:
	var container: Node = get_parent()
	if container == null or data.obol_reward <= 0:
		return
	var ct: CombatTuning = combat_tuning
	var chunks: Array[int] = split_obol_reward(data.obol_reward, ct)
	for i: int in chunks.size():
		var coin: ObolDrop = ObolDrop.new()
		coin.value = chunks[i]
		coin.global_position = global_position + ct.obol_spawn_offset
		var spread: float = (float(i) - float(chunks.size() - 1) * 0.5) * ct.obol_spread_x
		coin.velocity = Vector2(spread, -ct.obol_pop_speed - float(i % 2) * ct.obol_pop_stagger)
		container.call_deferred(&"add_child", coin)


## Greedy split of an Obol reward into coin chunks using CombatTuning chunk values/thresholds.
static func split_obol_reward(reward: int, ct: CombatTuning) -> Array[int]:
	var chunks: Array[int] = []
	var remaining: int = reward
	while remaining > 0:
		var chunk: int = remaining # fallback if no threshold matches (misconfigured data)
		for j: int in mini(ct.obol_chunk_values.size(), ct.obol_chunk_thresholds.size()):
			if remaining >= ct.obol_chunk_thresholds[j]:
				chunk = ct.obol_chunk_values[j]
				break
		chunk = clampi(chunk, 1, remaining)
		chunks.append(chunk)
		remaining -= chunk
	return chunks
