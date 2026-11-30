class_name FxDashWind
extends Node2D
## Wind behind a dash (Flicker): several curling ribbons plus a stream of wind motes while the target stays in `dash_state`.
## Owns its ribbons / mote emitter; frees itself once the dash is over and everything has drained.

var target: Node2D = null
var direction: int = 1
var dash_state: StringName = &"flicker"
var tuning: FxTuning = null

var _ribbons: Array[FxRibbon] = []
var _motes: FxSparks = null
var _mote_spec: FxSparks.Spec = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _active: bool = true


func _init() -> void:
	top_level = true


func _ready() -> void:
	global_position = Vector2.ZERO
	_rng.randomize()
	if tuning == null:
		tuning = FxTuning.load_default()
	_motes = FxSparks.new()
	_motes.persistent = true
	add_child(_motes)
	_mote_spec = FxSparks.Spec.new()
	_mote_spec.spread = 0.18
	_mote_spec.speed_min = 40.0
	_mote_spec.speed_max = 120.0
	_mote_spec.life_min = 8
	_mote_spec.life_max = 16
	_mote_spec.color_a = FxColors.S6
	_mote_spec.color_b = FxColors.S4
	_mote_spec.length = 2.6
	_mote_spec.size = 1.1
	_mote_spec.drag = 0.05
	_spawn_ribbons()


func _spawn_ribbons() -> void:
	var n: int = maxi(tuning.dash_ribbon_count, 0)
	for i: int in n:
		var ribbon: FxRibbon = FxRibbon.new()
		var f: float = (float(i) + 0.5) / float(maxi(n, 1)) # 0..1 across the body
		ribbon.target = target
		# Spread over the body height; start slightly behind so ribbons peel off the cloak, not off the face.
		ribbon.offset = Vector2(-float(direction) * _rng.randf_range(2.0, 7.0), (f - 0.5) * 2.0 * tuning.dash_ribbon_spread_y)
		ribbon.life_frames = _rng.randi_range(tuning.dash_ribbon_life_min, maxi(tuning.dash_ribbon_life_min, tuning.dash_ribbon_life_max))
		ribbon.width = _rng.randf_range(tuning.dash_ribbon_width_min, tuning.dash_ribbon_width_max)
		ribbon.wobble_amp = tuning.dash_ribbon_wobble * _rng.randf_range(0.6, 1.2) * (1.0 if i % 2 == 0 else -1.0)
		ribbon.follow_state = dash_state
		# Brighter in the middle of the body, cooler at the edges; one wax-white streak for contrast.
		ribbon.head_color = FxColors.W3 if i == n / 2 else FxColors.S6
		ribbon.tail_color = FxColors.S4
		_ribbons.append(ribbon)
		add_child(ribbon)


func _physics_process(_delta: float) -> void:
	step()


## One physics frame (tests call it directly).
func step() -> void:
	if _active and (target == null or not is_instance_valid(target) or StringName(target.get("state_name")) != dash_state):
		_active = false
	if _active:
		var behind: float = PI if direction > 0 else 0.0
		for _i: int in tuning.dash_motes_per_frame:
			var at: Vector2 = target.global_position + Vector2(-float(direction) * 6.0, _rng.randf_range(-12.0, 10.0))
			_motes.emit(_mote_spec, at, behind, 1)
	# Done when the dash is over and nothing is left to draw.
	if not _active and _motes.count() == 0:
		var alive: bool = false
		for ribbon: FxRibbon in _ribbons:
			if is_instance_valid(ribbon) and not ribbon.is_queued_for_deletion():
				alive = true
				break
		if not alive:
			queue_free()
