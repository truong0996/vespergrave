extends Node
## Music player (M6-5, 07 §5.1, D-079). Tracks are procedural loops from `tools/audio/synth_music.py`
## (manifest = `assets/audio/music/music_manifest.json`). Two players crossfade on the Music bus.
## Chooses the track from the room's region; a living boss in the room switches to the boss theme and
## the region theme returns when it is defeated. Never holds gameplay logic.

const DIR: String = "res://assets/audio/music/"
const MANIFEST_PATH: String = DIR + "music_manifest.json"
const DEFAULT_FADE: float = 2.0
const BOSS_FADE: float = 0.8
const SILENT_DB: float = -60.0
## Ducking (07 §5.3): telegraph / parry cues sit above the music. Dip, hold, then recover.
const DUCK_DB: float = -5.0
const DUCK_HOLD: float = 0.35
const DUCK_RECOVER_DB_PER_SEC: float = 14.0
## Region id (Room.region_id) -> track id. Unlisted regions (test rooms) stay silent.
const REGION_TRACKS: Dictionary = {"r0": &"hub", "r1": &"r1"}

var enabled: bool = true
var current: StringName = &"" ## Track the director wants playing right now (even while `enabled` is false)

var _info: Dictionary = {} ## StringName -> {file, volume_db}
var _streams: Dictionary = {} ## StringName -> AudioStream
var _players: Array[AudioStreamPlayer] = []
var _levels: Array[float] = [0.0, 0.0] ## per-player fade level 0..1 (linear)
var _targets: Array[float] = [0.0, 0.0]
var _fade_times: Array[float] = [DEFAULT_FADE, DEFAULT_FADE]
var _active: int = 0 ## index of the player carrying `current`
var _region_track: StringName = &""
var _duck_db: float = 0.0 ## current extra attenuation (<= 0)
var _duck_hold: float = 0.0
var _bosses: Array[BossBase] = [] ## living bosses of the current room


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = DisplayServer.get_name() != "headless" ## tests opt in explicitly
	_load_manifest()
	for i: int in 2:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"Music"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	RoomManager.room_entered.connect(_on_room_entered)
	get_tree().node_added.connect(_on_node_added)


func has_track(id: StringName) -> bool:
	return _info.has(id)


## Crossfades to `id` (no-op if already current). Empty id fades everything out.
func play(id: StringName, fade: float = DEFAULT_FADE) -> void:
	if id == current:
		return
	if id != &"" and not _info.has(id):
		push_warning("Music.play: unknown track '%s'" % id)
		return
	current = id
	var old: int = _active
	_active = 1 - _active
	_targets[old] = 0.0
	_fade_times[old] = maxf(fade, 0.01)
	if id == &"" or not enabled:
		_targets[_active] = 0.0
		return
	var p: AudioStreamPlayer = _players[_active]
	p.stream = _streams[id]
	_levels[_active] = 0.0
	_targets[_active] = 1.0
	_fade_times[_active] = maxf(fade, 0.01)
	p.volume_db = SILENT_DB
	p.play()


func stop(fade: float = DEFAULT_FADE) -> void:
	play(&"", fade)


## Briefly dips the music so a gameplay cue (telegraph, parry) reads clearly. Repeated calls extend the hold.
func duck(db: float = DUCK_DB, hold: float = DUCK_HOLD) -> void:
	_duck_db = minf(_duck_db, db)
	_duck_hold = maxf(_duck_hold, hold)


## Hard stop with no fade (teardown / tests).
func silence() -> void:
	current = &""
	_duck_db = 0.0
	_duck_hold = 0.0
	for i: int in 2:
		_levels[i] = 0.0
		_targets[i] = 0.0
		_players[i].stop()
		_players[i].volume_db = SILENT_DB


func _process(delta: float) -> void:
	if _duck_hold > 0.0:
		_duck_hold -= delta
	elif _duck_db < 0.0:
		_duck_db = minf(_duck_db + DUCK_RECOVER_DB_PER_SEC * delta, 0.0)
	for i: int in 2:
		var p: AudioStreamPlayer = _players[i]
		if not p.playing and _levels[i] <= 0.0:
			continue
		_levels[i] = move_toward(_levels[i], _targets[i], delta / _fade_times[i])
		if _levels[i] <= 0.0 and _targets[i] <= 0.0:
			p.stop()
			p.volume_db = SILENT_DB
			continue
		var track_db: float = 0.0
		if i == _active and current != &"":
			track_db = float(_info[current].get("volume_db", 0.0))
		elif p.stream != null:
			track_db = _track_db_for(p.stream)
		p.volume_db = linear_to_db(maxf(_levels[i], 0.0001)) + track_db + _duck_db


func _track_db_for(stream: AudioStream) -> float:
	for id: StringName in _streams.keys():
		if _streams[id] == stream:
			return float(_info[id].get("volume_db", 0.0))
	return 0.0


func _on_room_entered(room: Room, _door_id: String) -> void:
	_region_track = REGION_TRACKS.get(room.region_id, &"")
	_bosses.clear()
	# Bosses are instanced while the room loads, i.e. before this signal.
	for node: Node in room.find_children("*", "BossBase", true, false):
		var boss: BossBase = node as BossBase
		if not boss.health.is_dead():
			_bosses.append(boss)
	if not _bosses.is_empty():
		play(&"boss", BOSS_FADE)
	elif _region_track != &"":
		play(_region_track)
	else:
		stop()


func _on_node_added(node: Node) -> void:
	if not (node is BossBase):
		return
	var boss: BossBase = node as BossBase
	boss.boss_defeated.connect(_on_boss_done.bind(boss).unbind(1))
	boss.tree_exiting.connect(_on_boss_done.bind(boss, false))
	if not _bosses.has(boss):
		_bosses.append(boss)
		play(&"boss", BOSS_FADE)


## Boss died (`defeated`) or left the tree: when none is left, the region theme returns.
func _on_boss_done(boss: BossBase, defeated: bool = true) -> void:
	_bosses.erase(boss)
	if defeated and _bosses.is_empty():
		play(_region_track, DEFAULT_FADE)


func _load_manifest() -> void:
	var f: FileAccess = FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		push_warning("Music: manifest missing (%s)" % MANIFEST_PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return
	for key: Variant in (parsed as Dictionary).keys():
		var info: Dictionary = (parsed as Dictionary)[key]
		var id: StringName = StringName(str(key))
		var stream: AudioStream = load(DIR + str(info.get("file", ""))) as AudioStream
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_info[id] = info
		_streams[id] = stream
