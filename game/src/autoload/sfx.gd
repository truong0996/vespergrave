extends Node
## SFX player (M6-5, 07 §5.2/§5.3). Sounds are procedural WAVs from `tools/audio/synth_sfx.py`
## (manifest = `assets/audio/sfx/sfx_manifest.json`). Fire-and-forget: `Sfx.play(&"parry")`.
## Never holds gameplay logic; hooks listen to EventBus / Player signals.

const DIR: String = "res://assets/audio/sfx/"
const MANIFEST_PATH: String = DIR + "sfx_manifest.json"
const POOL_SIZE: int = 16
const MIN_RETRIGGER_MS: int = 35
const FULL_VOLUME_DIST: float = 160.0
const SILENT_DIST: float = 520.0
const UI_FOCUS_GRACE_MS: int = 150
const STEP_INTERVAL: float = 0.28
const AMBIENT_FADE_DB_PER_SEC: float = 40.0
const SILENT_DB: float = -60.0
## Cues that must read over the music (07 §5.3): they duck the Music bus a little (`Music.duck`).
const DUCKING_IDS: Array[StringName] = [&"telegraph", &"parry", &"clash"]

var enabled: bool = true
var play_count: int = 0
var last_played: StringName = &""

var _streams: Dictionary = {} ## StringName -> AudioStream
var _info: Dictionary = {} ## StringName -> {volume_db, pitch_jitter, bus}
var _pool: Array[AudioStreamPlayer] = []
var _last_ms: Dictionary = {} ## StringName -> msec of last play
var _rng: RandomNumberGenerator = RandomNumberGenerator.new() ## own RNG: never perturbs gameplay randomness
var _listener: Node2D = null
var _last_obol: int = -1
var _step_timer: float = 0.0
var _ambients: Dictionary = {} ## StringName -> {player: AudioStreamPlayer, target: float 0..1}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_load_manifest()
	for i: int in POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.player_died.connect(func() -> void: play(&"death"))
	EventBus.parry_triggered.connect(_on_parry)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.obol_changed.connect(_on_obol_changed)
	EventBus.item_picked_up.connect(func(_id: String, _t: String, _s: String) -> void: play(&"pickup"))
	EventBus.altar_rested.connect(func(_room: String, _altar: String) -> void: play(&"altar"))
	get_tree().node_added.connect(_on_node_added)


## Looping ambience (07 §5.2/§5.3): `level` 0 fades it out, 1 = manifest volume. Fades smoothly.
func set_ambient(id: StringName, level: float) -> void:
	if not _streams.has(id):
		return
	level = clampf(level, 0.0, 1.0)
	if not _ambients.has(id):
		if level <= 0.0:
			return
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.stream = _streams[id]
		p.bus = StringName(str(_info[id].get("bus", "Ambient")))
		p.volume_db = SILENT_DB
		add_child(p)
		p.play()
		_ambients[id] = {"player": p, "target": level}
	else:
		(_ambients[id] as Dictionary)["target"] = level


func ambient_level(id: StringName) -> float:
	return float((_ambients.get(id, {}) as Dictionary).get("target", 0.0))


func _process(delta: float) -> void:
	for id: StringName in _ambients.keys():
		var entry: Dictionary = _ambients[id]
		var p: AudioStreamPlayer = entry["player"]
		var target_db: float = SILENT_DB if float(entry["target"]) <= 0.0 else float(_info[id].get("volume_db", 0.0)) + linear_to_db(float(entry["target"]))
		p.volume_db = move_toward(p.volume_db, target_db, AMBIENT_FADE_DB_PER_SEC * delta)
		if float(entry["target"]) <= 0.0 and p.volume_db <= SILENT_DB:
			p.queue_free()
			_ambients.erase(id)


func _physics_process(delta: float) -> void:
	# Footsteps: a step every STEP_INTERVAL s while Taper runs on the ground (07 §5.2).
	if _listener == null or not is_instance_valid(_listener): # check BEFORE casting: a freed node errors on `as`
		_listener = null
		_step_timer = 0.0
		return
	var player: Player = _listener as Player
	if player == null or player.state_name != &"run" or not player.is_on_floor():
		_step_timer = 0.0
		return
	_step_timer += delta
	if _step_timer >= STEP_INTERVAL:
		_step_timer = 0.0
		play(&"footstep")


func has_sound(id: StringName) -> bool:
	return _streams.has(id)


## Plays `id` (see the manifest). `volume_db` is added to the manifest level. Returns false if skipped.
func play(id: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> bool:
	if not enabled or not _streams.has(id):
		return false
	var now: int = Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -MIN_RETRIGGER_MS)) < MIN_RETRIGGER_MS:
		return false
	var player: AudioStreamPlayer = _free_player()
	if player == null:
		return false
	var info: Dictionary = _info[id]
	var jitter: float = float(info.get("pitch_jitter", 0.0))
	player.stream = _streams[id]
	player.bus = StringName(str(info.get("bus", "SFX")))
	player.volume_db = float(info.get("volume_db", 0.0)) + volume_db
	player.pitch_scale = maxf(pitch * (1.0 + _rng.randf_range(-jitter, jitter)), 0.1)
	player.play()
	_last_ms[id] = now
	play_count += 1
	last_played = id
	if DUCKING_IDS.has(id):
		Music.duck()
	return true


## Like `play` but quieter with distance from the listener (the attached Player). Silent beyond SILENT_DIST.
func play_at(id: StringName, world_pos: Vector2, volume_db: float = 0.0, pitch: float = 1.0) -> bool:
	return play(id, volume_db + distance_db(world_pos), pitch) if distance_db(world_pos) > -60.0 else false


func distance_db(world_pos: Vector2) -> float:
	if _listener == null or not is_instance_valid(_listener):
		return 0.0
	var d: float = _listener.global_position.distance_to(world_pos)
	if d <= FULL_VOLUME_DIST:
		return 0.0
	if d >= SILENT_DIST:
		return -80.0
	var t: float = (d - FULL_VOLUME_DIST) / (SILENT_DIST - FULL_VOLUME_DIST)
	return linear_to_db(1.0 - t)


## Called by Player once its combat + state machine exist.
func attach_player(player: Player) -> void:
	_listener = player
	player.state_changed.connect(_on_player_state_changed)
	player.combat.slash_started.connect(func(_dir: Vector2, variant: int) -> void:
		play(&"slash_b" if variant == 1 else &"slash_a"))
	player.combat.pogo_triggered.connect(func() -> void: play(&"pogo"))
	player.combat.spell_cast.connect(func(_spell: String) -> void: play(&"cast_release"))


func _load_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("Sfx: manifest missing (%s)" % MANIFEST_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not parsed is Dictionary:
		push_error("Sfx: bad manifest")
		return
	for key: String in (parsed as Dictionary):
		var info: Dictionary = (parsed as Dictionary)[key]
		var stream: AudioStream = load(DIR + str(info.get("file", ""))) as AudioStream
		if stream == null:
			push_error("Sfx: cannot load %s" % info.get("file", key))
			continue
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		if wav != null and bool(info.get("loop", false)):
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / 2 # 16-bit mono
		_streams[StringName(key)] = stream
		_info[StringName(key)] = info


func _free_player() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _pool:
		if not p.playing:
			return p
	return null


func _on_player_state_changed(previous: StringName, current: StringName) -> void:
	match current:
		&"jump":
			play(&"jump")
		&"flicker":
			play(&"dash")
		&"remelt":
			play(&"remelt")
		&"idle", &"run":
			if previous == &"fall" or previous == &"glide" or previous == &"jump":
				play(&"land")


func _on_player_damaged(_amount: int, _info_arg: DamageInfo) -> void:
	play(&"hurt")


func _on_parry(is_perfect: bool, world_pos: Vector2) -> void:
	play_at(&"parry" if is_perfect else &"clash", world_pos)


func _on_enemy_killed(enemy: Node, _obol_reward: int) -> void:
	var node: Node2D = enemy as Node2D
	if node != null:
		play_at(&"enemy_death", node.global_position)
	else:
		play(&"enemy_death")


func _on_obol_changed(amount: int) -> void:
	if _last_obol >= 0 and amount > _last_obol:
		play(&"obol")
	_last_obol = amount


func _on_node_added(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button == null:
		return
	var added_ms: int = Time.get_ticks_msec()
	button.pressed.connect(func() -> void: play(&"ui_select"))
	button.focus_entered.connect(func() -> void:
		if Time.get_ticks_msec() - added_ms > UI_FOCUS_GRACE_MS:
			play(&"ui_move"))
