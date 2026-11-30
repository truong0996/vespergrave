class_name WeepingStatue
extends EnemyBase
## Weeping Statue / Tượng Khóc (`weeping_statue`, 06 §2):
## Ambusher (12 HP): stands inert like a gravestone; player < detect_range -> telegraph_time stone-crack
## telegraph -> arm swipe (parryable); afterwards stalks player slowly.
## ai keys (weeping_statue.tres): telegraph_facing_deadzone, stalk_facing_deadzone, swipe_trigger_range_x/_y,
## swipe_time, swipe_hitbox_size_x/_y, swipe_hitbox_offset_x/_y, swipe_cooldown,
## parried_swipe_cooldown, interrupted_swipe_cooldown.

enum State { DORMANT, TELEGRAPH, SWIPE, STALK }

var ai_state: State = State.DORMANT
var _state_frames: int = 0
var _swipe_cooldown: int = 0
var _gloam_flame: Node2D = null


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#8c96a3") # Stone statue grey
	_gloam_flame = visual.get_node_or_null("GloamFlame") as Node2D
	if _gloam_flame != null:
		_gloam_flame.visible = false # appears unlit/inert until awakened (11 §2)
	_attach_anim("weeping_statue") # the painted sprite carries its own (dormant -> lit) Gloam flame


func _desired_anim() -> StringName:
	match ai_state:
		State.DORMANT:
			return &"dormant"
		State.TELEGRAPH:
			return &"crack"
		State.SWIPE:
			return &"swipe"
	return &"stalk"


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	var ticks: int = Engine.physics_ticks_per_second
	_swipe_cooldown = maxi(_swipe_cooldown - 1, 0)
	var p: Player = _find_player()

	match ai_state:
		State.DORMANT:
			velocity.x = 0.0
			move_and_slide()
			if p != null and global_position.distance_to(p.global_position) <= data.detect_range:
				_begin_telegraph(p, ticks)
		State.TELEGRAPH:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if in_telegraph_flash(_state_frames):
				show_telegraph(true, true, Vector2(facing * 10.0, -4.0))
			if _state_frames <= 0:
				_begin_swipe(ticks)
		State.SWIPE:
			velocity.x = 0.0
			move_and_slide()
			_state_frames -= 1
			if _state_frames <= 0:
				attack_hitbox.deactivate()
				ai_state = State.STALK
				_swipe_cooldown = data.ai_frames(&"swipe_cooldown")
		State.STALK:
			if p != null:
				var dx: float = p.global_position.x - global_position.x
				face_toward_x(p.global_position.x, data.ai_value(&"stalk_facing_deadzone"))
				var trigger: Vector2 = data.ai_vec(&"swipe_trigger_range")
				if absf(dx) <= trigger.x and absf(p.global_position.y - global_position.y) <= trigger.y and _swipe_cooldown == 0:
					_begin_telegraph(p, ticks)
					move_and_slide()
					return
			if is_on_wall() or is_ledge_ahead_of_body():
				velocity.x = 0.0
			else:
				velocity.x = facing * data.move_speed
			move_and_slide()


func on_stunned() -> void:
	ai_state = State.STALK
	_swipe_cooldown = data.ai_frames(&"parried_swipe_cooldown")


func on_attack_interrupted() -> void:
	ai_state = State.STALK
	_swipe_cooldown = data.ai_frames(&"interrupted_swipe_cooldown")


func _begin_telegraph(p: Player, ticks: int) -> void:
	ai_state = State.TELEGRAPH
	if _gloam_flame != null and anim == null:
		_gloam_flame.visible = true
	body_poly.color = Color("#6d7889")
	face_toward_x(p.global_position.x, data.ai_value(&"telegraph_facing_deadzone"))
	_state_frames = maxi(roundi(data.telegraph_time * ticks), 1)


func _begin_swipe(ticks: int) -> void:
	show_telegraph(true, false)
	ai_state = State.SWIPE
	_state_frames = roundi(data.ai_value(&"swipe_time") * ticks)
	var ashape: CollisionShape2D = attack_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	(ashape.shape as RectangleShape2D).size = data.ai_vec(&"swipe_hitbox_size")
	var hit_off: Vector2 = data.ai_vec(&"swipe_hitbox_offset")
	attack_hitbox.position = Vector2(facing * hit_off.x, hit_off.y)
	var info: DamageInfo = DamageInfo.create(data.attack_damage, self, Vector2(float(facing), 0.0), 0.0, DamageInfo.Kind.SLASH, true)
	attack_hitbox.activate(info)
