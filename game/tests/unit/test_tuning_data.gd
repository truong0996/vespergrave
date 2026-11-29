extends GutTest
## Data-driven tuning checks (AGENTS.md §2: no gameplay literals in logic):
## - every `ai` key an enemy/boss script reads exists in its data/enemies/*.tres (and no stale keys),
## - every EnemyData .tres instantiates and runs AI without missing-key errors,
## - Sigil effects (Kindling, Quick Melt, Long Spike) are read from data/sigils/*.tres.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const ENEMY_DIR: String = "res://data/enemies"

## Script(s) whose `data.ai_*()` reads apply to each EnemyData .tres.
const SCRIPTS_BY_DATA: Dictionary = {
	"censer_bearer": ["res://src/enemies/censer_bearer.gd"],
	"coffin_crawler": ["res://src/enemies/coffin_crawler.gd"],
	"gloam_crow": ["res://src/enemies/gloam_crow.gd"],
	"gloam_crow_summon": ["res://src/enemies/gloam_crow.gd"],
	"gloam_rat": ["res://src/enemies/gloam_rat.gd"],
	"gutterling": ["res://src/enemies/gutterling.gd"],
	"lychgate_guard": ["res://src/enemies/lychgate_guard.gd"],
	"pilgrim": ["res://src/enemies/pilgrim.gd"],
	"weeping_statue": ["res://src/enemies/weeping_statue.gd"],
	"boss_lychgate_sentinel": ["res://src/bosses/boss_base.gd", "res://src/bosses/lychgate_sentinel.gd"],
	"boss_snuffer_1": ["res://src/bosses/boss_base.gd", "res://src/bosses/snuffer.gd"],
	"boss_gravewarden": ["res://src/bosses/boss_base.gd", "res://src/bosses/gravewarden.gd"],
}

## Keys read with a computed name (helpers like `_near_weight(dist, "combo")`) or outside the AI script.
const DYNAMIC_KEYS: Dictionary = {
	"gloam_rat": ["swarm_size", "swarm_spacing"], # EntityFactory swarm spawn
	"boss_snuffer_1": [
		"combo_near_range", "combo_weight_near", "combo_weight_far",
		"grab_near_range", "grab_weight_near", "grab_weight_far",
		"stance_near_range", "stance_weight_near", "stance_weight_far",
	],
	"boss_gravewarden": [
		"toss_far_range", "toss_weight_far", "toss_weight_near",
		"dig_far_range", "dig_weight_far", "dig_weight_near",
	],
}

var _world: Node2D
var _player: Player
var _sigil_backup: Dictionary = {}


func before_each() -> void:
	Hitstop.clear()
	GameState.clear_abilities()
	GameState.reset_combat_state()
	DebugTools.god_mode = true
	InputManager.stop_script()
	_world = Node2D.new()
	add_child_autofree(_world)
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = CombatLayers.LAYER_WORLD
	var floor_shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(800.0, 32.0)
	floor_shape.shape = rect
	floor_shape.position = Vector2(200.0, 216.0)
	floor_body.add_child(floor_shape)
	_world.add_child(floor_body)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(100.0, 187.0)
	_world.add_child(_player)


func after_each() -> void:
	for id: String in _sigil_backup.keys():
		var sd: SigilData = GameState.get_sigil_data(id)
		var saved: Dictionary = _sigil_backup[id]
		for prop: String in saved.keys():
			sd.set(prop, saved[prop])
	_sigil_backup.clear()
	GameState.sigils_equipped = PackedStringArray()
	Hitstop.clear()
	InputManager.stop_script()
	DebugTools.god_mode = false
	GameState.clear_abilities()
	GameState.reset_combat_state()


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().physics_frame


func _enemy_data_ids() -> Array[String]:
	var ids: Array[String] = []
	for f: String in DirAccess.get_files_at(ENEMY_DIR):
		if f.ends_with(".tres"):
			ids.append(f.get_basename())
	ids.sort()
	return ids


## Keys referenced as `data.ai_value(&"k")`, `data.ai_frames(&"k")`, `data.ai_vec(&"k")` (-> k_x, k_y)
## and `_facing_offset(&"k")` (-> k_x, k_y) in the given script sources.
func _keys_read_by(script_paths: Array) -> Dictionary:
	var keys: Dictionary = {}
	var re_scalar: RegEx = RegEx.create_from_string("data\\.ai_(?:value|frames)\\(&\"([a-z0-9_]+)\"")
	var re_vec: RegEx = RegEx.create_from_string("(?:data\\.ai_vec|_facing_offset)\\(&\"([a-z0-9_]+)\"")
	for path: String in script_paths:
		var src: String = FileAccess.get_file_as_string(path)
		assert_ne(src, "", "can read %s" % path)
		for m: RegExMatch in re_scalar.search_all(src):
			keys[m.get_string(1)] = path
		for m: RegExMatch in re_vec.search_all(src):
			keys[m.get_string(1) + "_x"] = path
			keys[m.get_string(1) + "_y"] = path
	return keys


func test_every_enemy_data_file_is_mapped_to_its_scripts() -> void:
	for id: String in _enemy_data_ids():
		assert_true(SCRIPTS_BY_DATA.has(id), "%s.tres has an entry in SCRIPTS_BY_DATA" % id)


func test_ai_keys_read_by_scripts_exist_in_tres_and_none_are_stale() -> void:
	for id: String in SCRIPTS_BY_DATA.keys():
		var data: EnemyData = load("%s/%s.tres" % [ENEMY_DIR, id]) as EnemyData
		assert_not_null(data, "%s.tres loads as EnemyData" % id)
		if data == null:
			continue
		assert_eq(data.enemy_id, id, "enemy_id matches file name")
		var read: Dictionary = _keys_read_by(SCRIPTS_BY_DATA[id])
		for k: String in DYNAMIC_KEYS.get(id, []):
			read[k] = "dynamic"
		for k: String in read.keys():
			assert_true(data.ai.has(StringName(k)), "%s.tres ai has '%s' (read by %s)" % [id, k, read[k]])
		for k: StringName in data.ai.keys():
			assert_true(read.has(String(k)), "%s.tres ai key '%s' is read by code" % [id, k])


func test_every_enemy_instantiates_and_runs_ai_with_its_data() -> void:
	for id: String in _enemy_data_ids():
		var enemy: EnemyBase = EnemyFactory.create(id)
		if enemy == null: # summon-only data (e.g. gloam_crow_summon) has no factory id
			enemy = GloamCrow.new()
			enemy.data = load("%s/%s.tres" % [ENEMY_DIR, id]) as EnemyData
		assert_not_null(enemy.data, "%s has data" % id)
		enemy.position = Vector2(160.0, 187.0)
		_world.add_child(enemy)
		await _frames(20)
		if is_instance_valid(enemy):
			assert_eq(enemy.data.enemy_id, id)
			enemy.queue_free()
		await _frames(1)


func test_boss_stagger_and_intro_numbers_come_from_data() -> void:
	var boss: BossBase = EnemyFactory.create("boss_gravewarden") as BossBase
	_world.add_child(boss)
	await _frames(1)
	assert_eq(boss.stagger_threshold, roundi(boss.data.ai[&"stagger_threshold"]))
	assert_eq(boss.stagger_threshold, 35, "Gravewarden staggers every 35 dmg (06 §5.2)")
	assert_almost_eq(boss.stagger_duration, boss.data.ai[&"stagger_duration"], 0.0001)
	assert_eq(boss.desired_phase_for_ratio(0.6), 2)
	assert_eq(boss.desired_phase_for_ratio(0.24), 3)


func test_kindling_flame_bonus_is_read_from_sigil_data() -> void:
	var kindling: SigilData = GameState.get_sigil_data("sigil_kindling")
	assert_eq(kindling.flame_per_hit_bonus, 4, "Kindling .tres = +4 Flame/hit (04 §3)")
	_sigil_backup["sigil_kindling"] = {"flame_per_hit_bonus": kindling.flame_per_hit_bonus}
	kindling.flame_per_hit_bonus = 6 # prove the value is data-driven, not a code literal
	GameState.sigils_equipped = PackedStringArray(["sigil_kindling"])
	DebugTools.god_mode = false
	await _frames(4)
	var hurt: Hurtbox = Hurtbox.new()
	hurt.collision_layer = CombatLayers.LAYER_ENEMY_HURTBOX
	hurt.collision_mask = CombatLayers.LAYER_PLAYER_HITBOX
	hurt.position = Vector2(124.0, 187.0)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16.0, 20.0)
	shape.shape = rect
	hurt.add_child(shape)
	_world.add_child(hurt)
	var s: InputScript = InputScript.new()
	assert_eq(s.load_from_text('[{"frames": 2, "input": {"attack": true}}]'), OK, s.error_message)
	InputManager.start_script(s)
	await _frames(3)
	var base_gain: int = _player.combat_tuning.flame_hit_gain
	assert_eq(GameState.flame, base_gain + 6, "hit Flame = flame_hit_gain + Kindling flame_per_hit_bonus")


func test_quick_melt_and_long_spike_multipliers_are_read_from_sigil_data() -> void:
	assert_almost_eq(SigilData.combined_mult(&"remelt_time_mult"), 1.0, 0.0001, "no Sigils = no scaling")
	GameState.sigils_equipped = PackedStringArray(["sigil_quick_melt", "sigil_long_spike"])
	assert_almost_eq(SigilData.combined_mult(&"remelt_time_mult"), 0.65, 0.0001, "Quick Melt 35% faster")
	assert_almost_eq(SigilData.combined_mult(&"slash_reach_mult"), 1.25, 0.0001, "Long Spike +25% reach")
	assert_almost_eq(SigilData.combined_mult(&"slash_offset_mult"), 1.125, 0.0001)
	assert_eq(SigilData.total_flame_per_hit_bonus(), 0, "Kindling not equipped")
	var grave_seer: SigilData = GameState.get_sigil_data("sigil_grave_seer")
	assert_eq(grave_seer.flame_per_hit_bonus, 0)
	assert_almost_eq(grave_seer.remelt_time_mult, 1.0, 0.0001)
