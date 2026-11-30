class_name FxSparks
extends Node2D
## Small particle system drawn by hand: velocity-aligned streaks (sparks, wind motes) or soft dots (smoke, dust).
## World space (top_level at the origin). Frees itself when empty unless `persistent`.

enum Kind { STREAK, DOT }


## How one batch of particles looks and moves. Speeds are px/s, `gravity` px/s^2 (negative = rises), `drag` per frame.
class Spec extends RefCounted:
	var kind: Kind = Kind.STREAK
	var spread: float = 0.6 ## half-angle around the emit direction, radians
	var speed_min: float = 60.0
	var speed_max: float = 160.0
	var life_min: int = 10
	var life_max: int = 20
	var color_a: Color = FxColors.F4
	var color_b: Color = FxColors.F2
	var length: float = 1.0 ## streak length multiplier (1.0 ~ speed * 0.03 px)
	var size: float = 1.4 ## streak width / dot radius
	var gravity: float = 0.0
	var drag: float = 0.04
	var grow: float = 0.0 ## dot radius growth over its life (multiplier)


class Particle extends RefCounted:
	var pos: Vector2
	var vel: Vector2
	var age: int = 0
	var life: int = 1
	var spec: Spec


var persistent: bool = false

var _particles: Array[Particle] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	top_level = true
	z_index = 41
	_rng.randomize()


func _ready() -> void:
	global_position = Vector2.ZERO


## Emits `count` particles from `pos`, fanned around `angle` (radians).
func emit(spec: Spec, pos: Vector2, angle: float, count: int) -> void:
	for _i: int in count:
		var p: Particle = Particle.new()
		var a: float = angle + _rng.randf_range(-spec.spread, spec.spread)
		p.pos = pos
		p.vel = Vector2.from_angle(a) * _rng.randf_range(spec.speed_min, spec.speed_max)
		p.life = _rng.randi_range(spec.life_min, maxi(spec.life_min, spec.life_max))
		p.spec = spec
		_particles.append(p)


func count() -> int:
	return _particles.size()


func _physics_process(_delta: float) -> void:
	step()


## One physics frame (tests call it directly).
func step() -> void:
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Particle = _particles[i]
		p.age += 1
		if p.age >= p.life:
			_particles.remove_at(i)
		else:
			p.vel *= 1.0 - p.spec.drag
			p.vel.y += p.spec.gravity * dt
			p.pos += p.vel * dt
		i -= 1
	if _particles.is_empty() and not persistent:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for p: Particle in _particles:
		var u: float = float(p.age) / float(maxi(p.life, 1))
		var col: Color = p.spec.color_a.lerp(p.spec.color_b, u)
		col.a *= 1.0 - u * u
		if p.spec.kind == Kind.DOT:
			draw_circle(p.pos, p.spec.size * (1.0 + p.spec.grow * u), FxColors.with_alpha(col, col.a * 0.7))
			continue
		var speed: float = p.vel.length()
		if speed < 0.01:
			continue
		var tail: Vector2 = p.pos - p.vel * (0.03 * p.spec.length)
		draw_line(tail, p.pos, col, p.spec.size * (1.0 - u * 0.5), true)
		var head: Color = col.lerp(Color.WHITE, 0.45) # hot head of the streak
		head.a = col.a
		draw_circle(p.pos, p.spec.size * 0.55 * (1.0 - u), head)
