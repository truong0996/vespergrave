class_name LychgateGuard
extends EnemyBase
## Lychgate Guard / Lính Cổng (`lychgate_guard`, 06 §2):
## Elite (32 HP): frontal shield blocks horizontal slashes (clash); halberd thrust
## (telegraph_time warm parryable telegraph -> swoop_speed lunge -> stuck stun_duration punish);
## turns after ai.back_turn_delay if hit from behind.
## ai keys (lychgate_guard.tres): back_turn_delay, parried_stuck_time, interrupted_thrust_cooldown,
## detect_vertical_range, thrust_time, thrust_hitbox_size_x/_y, thrust_hitbox_offset_x/_y, thrust_cooldown.

enum State { PATROL, TELEGRAPH, THRUST, STUCK }

var ai_state: State = State.PATROL
var _state_frames: int = 0
var _turn_delay_frames: int = 0
var _pending_turn_dir: int = 0
var _thrust_cooldown: int = 0
var _shield_poly: Polygon2D
var _anim_frames: int = 0


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#37344f")
	_shield_poly = Polygon2D.new()
	_shield_poly.color = Color("#8c96a3")
	var hx: float = data.body_size.x * 0.5
	var hy: float = data.body_size.y * 0.5
	_shield_poly.polygon = PackedVector2Array([
		Vector2(hx - 2.0, -hy * 0.8), Vector2(hx + 5.0, -hy * 0.8),
		Vector2(hx + 5.0, hy * 0.8), Vector2(hx - 2.0, hy * 0.8),
	])
	visual.add_child(_shield_poly)
	if ArtMode.hd():
		_attach_anim("lychgate_guard") # HD strips (D-071); falls back to the Golden Set sprite below
		if anim != null:
			_shield_poly.visible = false
	var tex: Texture2D = null if anim != null else GoldenTex.load_texture("res://assets/_golden/lychgate_guard.png")
	if tex != null:
		sprite_node = Sprite2D.new()
		sprite_node.name = "Sprite"
		sprite_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite_node.texture = tex
		sprite_node.hframes = 4
		sprite_node.position = Vector2(0.0, hy - 22.0)
		HitFlash.attach_material(sprite_node)
		visual.add_child(sprite_node)
		body_poly.visible = false
		_shield_poly.visible = false
		var gloam: CanvasItem = visual.get_node_or_null("GloamFlame") as CanvasItem
		if gloam != null:
			gloam.visible = false


func _desired_anim() -> StringName:
	match ai_state:
		State.TELEGRAPH:
			return &"telegraph"
		State.THRUST, State.STUCK:
			return &"thrust"
	return &"idle"


func is_attack_shielded(attack_dir: Vector2, attacker_pos: Vector2) -> bool:
	if ai_state == State.STUCK:
		return false # shield lowered while halberd is stuck (punish window)
	if attack_dir.y != 0.0:
		return false
	var rel_x: float = attacker_pos.x - global_position.x
	return rel_x != 0.0 and signf(rel_x) == float(facing)


func _on_hurtbox_hit(info: DamageInfo, hitbox: Hitbox) -> void:
	super._on_hurtbox_hit(info, hitbox)
	if not health.is_dead() and ai_state == State.PATROL:
		var rel_x: float = info.origin.x - global_position.x
		if rel_x != 0.0 and signf(rel_x) != float(facing) and _turn_delay_frames == 0:
			_pending_turn_dir = 1 if rel_x > 0.0 else -1
			_turn_delay_frames = data.ai_frames(&"back_turn_delay")


func on_stunned() -> void:
	ai_state = State.STUCK
	_state_frames = data.ai_frames(&"parried_stuck_time")


func on_attack_interrupted() -> void:
	ai_state = State.PATROL
	_thrust_cooldown = data.ai_frames(&"interrupted_thrust_cooldown")


func ai_step(delta: float) -> void:
	_anim_frames += 1
	if anim == null and sprite_node != null:
		match ai_state:
			State.PATROL:
				sprite_node.frame = (_anim_frames / 10) % 2
			State.TELEGRAPH:
				sprite_node.frame = 2
			State.THRUST, State.STUCK:
				sprite_node.frame = 3
	apply_gravity(delta)
	var ticks: int = Engine.physics_ticks_per_second
	_thrust_cooldown = maxi(_thrust_cooldown - 1, 0)
	if _turn_delay_frames > 0:
		_turn_delay_frames -= 1
		if _turn_delay_frames == 0 and _pending_turn_dir != 0:
			facing = _pending_turn_dir
			_pending_turn_dir = 0

	match ai_state:
		State.PATROL:
			var p: Player = _find_player()
			if p != null and _thrust_cooldown == 0:
				var dx: float = p.global_position.x - global_position.x
				if absf(dx) <= data.detect_range and absf(p.global_position.y - global_position.y) <= data.ai_value(&"detect_vertical_range") and signf(dx) == float(facing):
					ai_state = State.TELEGRAPH
					_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)
					move_and_slide()
					return
			if is_on_wall() or is_ledge_ahead_of_body():
				facing = -facing
			velocity.x = facing * data.move_speed
			move_and_slide()
		State.TELEGRAPH:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if in_telegraph_flash(_state_frames):
				show_telegraph(true, true, Vector2(facing * 14.0, -2.0))
			if _state_frames <= 0:
				show_telegraph(true, false)
				ai_state = State.THRUST
				_state_frames = data.ai_frames(&"thrust_time")
				var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
				(ashape.shape as RectangleShape2D).size = data.ai_vec(&"thrust_hitbox_size")
				var hit_off: Vector2 = data.ai_vec(&"thrust_hitbox_offset")
				attack_hitbox.position = Vector2(facing * hit_off.x, hit_off.y)
				var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, true)
				attack_hitbox.activate(info)
		State.THRUST:
			velocity.x = facing * data.swoop_speed
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0 or is_on_wall():
				attack_hitbox.deactivate()
				ai_state = State.STUCK
				_state_frames = maxi(roundi(data.stun_duration * ticks), 1)
		State.STUCK:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				ai_state = State.PATROL
				_thrust_cooldown = data.ai_frames(&"thrust_cooldown")
