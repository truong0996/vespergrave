class_name ParryTotem
extends EnemyBase
## Test-room combat dummy turret that fires slow parryable fireballs with a 0.10 s warm flash
## telegraph so players can test deflecting projectiles in M2 (03 §3.2).

const FIRE_INTERVAL_FRAMES: int = 135
const TELEGRAPH_FRAMES: int = 12
const SHOT_SPEED: float = 140.0

var _cooldown: int = 60


func _ready() -> void:
	if data == null or data.enemy_id == "":
		data = EnemyData.new()
		data.enemy_id = "parry_totem"
		data.max_hp = 12
		data.contact_damage = 0
		data.obol_reward = 2
		data.body_size = Vector2(14.0, 20.0)
		data.knockback_resist = 1.0
		data.has_gravity = true
	super._ready()


func _build_visuals() -> void:
	super._build_visuals()
	body_poly.color = Color("#6e5578")


func ai_step(delta: float) -> void:
	apply_gravity(delta)
	velocity.x = 0.0
	move_and_slide()
	var p: Player = _find_player()
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 4.0:
			facing = 1 if dx > 0.0 else -1
	_cooldown -= 1
	if _cooldown <= TELEGRAPH_FRAMES and _cooldown > 0:
		# Warm flash Ramp F ~0.10 s before firing (03 §3.2).
		show_telegraph(true, _cooldown <= 6, Vector2(facing * 10.0, -2.0))
	if _cooldown <= 0:
		show_telegraph(true, false)
		_cooldown = FIRE_INTERVAL_FRAMES
		_fire_shot()


func _fire_shot() -> void:
	var container: Node = get_parent()
	if container == null:
		return
	var proj: Projectile = Projectile.new()
	container.add_child(proj)
	proj.launch(
		global_position + Vector2(facing * 12.0, -2.0),
		Vector2(facing * SHOT_SPEED, 0.0),
		1,
		self,
		false,
		true, # parryable!
		0,
		2.2,
		Vector2(10.0, 10.0)
	)
