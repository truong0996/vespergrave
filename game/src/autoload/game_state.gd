extends Node
## Run state: flags, inventory, abilities, Wax, Flame, Obol, Spells, Remnant, Respawn (08 §3.5).

signal abilities_changed

## Progression numbers (Flame cap, Wax, Inch) from data/tuning/progression_tuning.tres.
var progression: ProgressionTuning = load(ProgressionTuning.PATH) as ProgressionTuning

## Ability ids, see `Ability`. Granted by pickups, `--grant=...` and the F4 debug key.
var abilities: PackedStringArray = PackedStringArray()
## Unlocked spells (`spell_id -> level`). Unlocked via pickups (e.g. Ember Shot in r1_11).
var spells: Dictionary = {}

var wax_max: int = 5
var wax: int = 5
var flame: int = 0
var flame_cap: int = 99 # set from `progression` in reset_new_game()/refresh_flame_cap()
## Soul gauge (D-096): filled by hits on enemies, spent whole to heal Wax. Max from CombatTuning.soul_max.
var soul: int = 0
var thread_count: int = 0
var wax_shards: int = 0
var pricket_level: int = 0
var inches: int = 3
var sigils_owned: PackedStringArray = PackedStringArray()
var sigils_equipped: PackedStringArray = PackedStringArray()
var obol: int = 0
var remnant: Dictionary = {} ## {} or {room_id, x, y, obol}
var respawn: Dictionary = {} ## {} or {room_id, altar_id}
var flags: Dictionary = {} ## persist_id -> Variant
var session_kills: Dictionary = {} ## persist_id -> true (normal enemies, cleared at Altar)
var map_data: Dictionary = {"regions_owned": [], "rooms_visited": [], "pins": []}
var play_time_sec: float = 0.0
var deaths: int = 0
var active_slot: int = 1
var screenshake_enabled: bool = true
var track_play_time: bool = false


func _ready() -> void:
	wax_max = progression.start_wax_max
	wax = wax_max
	inches = progression.start_inches
	flame_cap = progression.base_flame_cap
	if SettingsConfig.is_test_run():
		SettingsConfig.capture_defaults() ## tests start from project defaults, not a saved config
		SettingsConfig.apply_runtime()
	else:
		SettingsConfig.load_and_apply()
	if OS.is_debug_build() and not DebugTools.grant.is_empty():
		apply_grant_arg(DebugTools.grant)


## `--wax=N` / `--flame=N` / `--soul=N` (08 §7): start with a given Wax / Flame / Soul, for UI screenshots and tests.
## Called by Main after the room has started (room setup resets the combat state).
func apply_debug_start_args() -> void:
	if not OS.is_debug_build():
		return
	var wax_arg: int = CmdlineArgs.get_int(DebugTools.args, "wax", -1)
	if wax_arg >= 0:
		set_wax(wax_arg)
	var flame_arg: int = CmdlineArgs.get_int(DebugTools.args, "flame", -1)
	if flame_arg >= 0:
		set_flame(flame_arg)
	var soul_arg: int = CmdlineArgs.get_int(DebugTools.args, "soul", -1)
	if soul_arg >= 0:
		set_soul(soul_arg)


func _process(delta: float) -> void:
	if track_play_time and not get_tree().paused:
		play_time_sec += delta


func has_ability(id: String) -> bool:
	return abilities.has(id)


func grant_ability(id: String) -> void:
	if abilities.has(id):
		return
	abilities.append(id)
	abilities_changed.emit()


func revoke_ability(id: String) -> void:
	var index: int = abilities.find(id)
	if index < 0:
		return
	abilities.remove_at(index)
	abilities_changed.emit()


func grant_all_abilities() -> void:
	for id: String in Ability.ALL:
		grant_ability(id)


func clear_abilities() -> void:
	if abilities.is_empty():
		return
	abilities.clear()
	abilities_changed.emit()


func has_all_abilities() -> bool:
	for id: String in Ability.ALL:
		if not abilities.has(id):
			return false
	return true


func apply_grant_arg(arg: String) -> void:
	if arg == "all":
		grant_all_abilities()
		grant_spell("spell_shot", 1)
		return
	for raw: String in arg.split(",", false):
		var id: String = raw.strip_edges()
		if not Ability.ALL.has(id):
			push_warning("GameState: --grant id '%s' is not a known ability" % id)
		grant_ability(id)


func has_spell(id: String) -> bool:
	return get_spell_level(id) > 0


func get_spell_level(id: String) -> int:
	return int(spells.get(id, 0))


func grant_spell(id: String, level: int = 1) -> void:
	spells[id] = maxi(get_spell_level(id), level)


func has_sigil(id: String) -> bool:
	return sigils_equipped.has(id)


func get_sigil_data(id: String) -> SigilData:
	var path: String = "res://data/sigils/%s.tres" % id
	if ResourceLoader.exists(path):
		return load(path) as SigilData
	return null


func sigil_inch_cost(id: String) -> int:
	var sd: SigilData = get_sigil_data(id)
	return sd.inch_cost if sd != null else 1


func used_inches() -> int:
	var total: int = 0
	for id: String in sigils_equipped:
		total += sigil_inch_cost(id)
	return total


func can_equip_sigil(id: String) -> bool:
	if not sigils_owned.has(id) or sigils_equipped.has(id):
		return false
	return used_inches() + sigil_inch_cost(id) <= inches # No overcharm (04 §3)


func equip_sigil(id: String) -> bool:
	if not can_equip_sigil(id):
		return false
	sigils_equipped.append(id)
	return true


func unequip_sigil(id: String) -> bool:
	var idx: int = sigils_equipped.find(id)
	if idx < 0:
		return false
	sigils_equipped.remove_at(idx)
	return true


func toggle_sigil(id: String) -> bool:
	if sigils_equipped.has(id):
		return unequip_sigil(id)
	return equip_sigil(id)


func effective_flame_cap() -> int:
	if not remnant.is_empty():
		return progression.remnant_flame_cap
	return progression.flame_cap_for(thread_count)


func refresh_flame_cap() -> void:
	var new_cap: int = effective_flame_cap()
	var changed: bool = (new_cap != flame_cap)
	flame_cap = new_cap
	if flame > flame_cap:
		flame = flame_cap
		changed = true
	if changed:
		EventBus.flame_changed.emit(flame, flame_cap)


func set_wax(value: int) -> void:
	var clamped: int = clampi(value, 0, wax_max)
	if clamped == wax:
		return
	wax = clamped
	EventBus.wax_changed.emit(wax, wax_max)


func damage_wax(amount: int) -> int:
	if amount <= 0 or wax <= 0:
		return 0
	var lost: int = mini(amount, wax)
	wax -= lost
	EventBus.wax_changed.emit(wax, wax_max)
	return lost


func heal_wax(amount: int) -> int:
	if amount <= 0 or wax >= wax_max:
		return 0
	var gained: int = mini(amount, wax_max - wax)
	wax += gained
	EventBus.wax_changed.emit(wax, wax_max)
	return gained


func set_flame(value: int) -> void:
	var clamped: int = clampi(value, 0, flame_cap)
	if clamped == flame:
		return
	flame = clamped
	EventBus.flame_changed.emit(flame, flame_cap)


func add_flame(amount: int) -> int:
	if amount <= 0 or flame >= flame_cap:
		return 0
	var gained: int = mini(amount, flame_cap - flame)
	flame += gained
	EventBus.flame_changed.emit(flame, flame_cap)
	return gained


func soul_max() -> int:
	return (load(CombatTuning.PATH) as CombatTuning).soul_max


func set_soul(value: int) -> void:
	var clamped: int = clampi(value, 0, soul_max())
	if clamped == soul:
		return
	soul = clamped
	EventBus.soul_changed.emit(soul, soul_max())


func add_soul(amount: int) -> int:
	if amount <= 0 or soul >= soul_max():
		return 0
	var gained: int = mini(amount, soul_max() - soul)
	set_soul(soul + gained)
	return gained


func lose_soul(amount: int) -> int:
	if amount <= 0 or soul <= 0:
		return 0
	var lost: int = mini(amount, soul)
	set_soul(soul - lost)
	return lost


func is_soul_full() -> bool:
	return soul >= soul_max()


## True when at least one heal's worth of Soul is stored.
func can_afford_heal() -> bool:
	return soul >= (load(CombatTuning.PATH) as CombatTuning).soul_heal_cost


func spend_flame(amount: int) -> bool:
	if amount <= 0:
		return true
	if flame < amount:
		return false
	flame -= amount
	EventBus.flame_changed.emit(flame, flame_cap)
	return true


func lose_flame(amount: int) -> int:
	if amount <= 0 or flame <= 0:
		return 0
	var lost: int = mini(amount, flame)
	flame -= lost
	EventBus.flame_changed.emit(flame, flame_cap)
	return lost


func set_obol(value: int) -> void:
	var next: int = maxi(value, 0)
	if next == obol:
		return
	obol = next
	EventBus.obol_changed.emit(obol)


func add_obol(amount: int) -> void:
	if amount == 0:
		return
	obol = maxi(obol + amount, 0)
	EventBus.obol_changed.emit(obol)


func spend_obol(amount: int) -> bool:
	if amount <= 0:
		return true
	if obol < amount:
		return false
	obol -= amount
	EventBus.obol_changed.emit(obol)
	return true


## Adds 1 Wax Shard and upgrades `wax_max` (+1, up to the limit) every `shards_per_wax` shards (04 §4).
func grant_wax_shard() -> bool:
	wax_shards += 1
	if wax_shards % maxi(progression.shards_per_wax, 1) == 0:
		wax_max = mini(wax_max + 1, progression.wax_max_limit)
		heal_wax(1)
		EventBus.wax_changed.emit(wax, wax_max)
		return true
	return false


func has_region_map(region_id: String) -> bool:
	var owned: Array = map_data.get("regions_owned", [])
	return owned.has(region_id)


func grant_region_map(region_id: String) -> void:
	var owned: Array = map_data.get("regions_owned", [])
	if not owned.has(region_id):
		owned.append(region_id)
		map_data["regions_owned"] = owned


func has_room_visited(room_id: String) -> bool:
	var visited: Array = map_data.get("rooms_visited", [])
	return visited.has(room_id)


func has_pin(room_id: String) -> bool:
	var pins: Array = map_data.get("pins", [])
	for entry: Variant in pins:
		if str(entry) == room_id:
			return true
	return false


func toggle_pin(room_id: String) -> bool:
	if room_id == "" or not has_flag("pins_owned"):
		return false
	var pins: Array = map_data.get("pins", [])
	var idx: int = pins.find(room_id)
	if idx >= 0:
		pins.remove_at(idx)
		map_data["pins"] = pins
		return false
	pins.append(room_id)
	map_data["pins"] = pins
	return true


func set_flag(persist_id: String, value: Variant = true) -> void:
	if persist_id == "":
		return
	flags[persist_id] = value
	EventBus.persist_flag_changed.emit(persist_id, value)


func has_flag(persist_id: String) -> bool:
	return bool(flags.get(persist_id, false))


func set_remnant(data: Dictionary) -> void:
	remnant = data.duplicate(true)
	refresh_flame_cap()
	EventBus.remnant_changed.emit(remnant)


func clear_remnant() -> void:
	if remnant.is_empty():
		return
	remnant = {}
	refresh_flame_cap()
	EventBus.remnant_changed.emit(remnant)


func recover_remnant() -> int:
	if remnant.is_empty():
		return 0
	var amount: int = int(remnant.get("obol", 0))
	clear_remnant()
	if amount > 0:
		add_obol(amount)
	return amount


func mark_room_visited(room_id: String) -> void:
	if room_id == "":
		return
	var visited: Array = map_data.get("rooms_visited", [])
	if not visited.has(room_id):
		visited.append(room_id)
		map_data["rooms_visited"] = visited


func reset_combat_state() -> void:
	wax = wax_max
	flame = 0
	soul = 0
	refresh_flame_cap()
	EventBus.wax_changed.emit(wax, wax_max)
	EventBus.flame_changed.emit(flame, flame_cap)
	EventBus.soul_changed.emit(soul, soul_max())
	EventBus.obol_changed.emit(obol)


func reset_new_game(slot: int = 1) -> void:
	active_slot = slot
	abilities = PackedStringArray()
	abilities_changed.emit()
	spells = {}
	wax_max = progression.start_wax_max
	wax = wax_max
	flame = 0
	thread_count = 0
	wax_shards = 0
	pricket_level = 0
	inches = progression.start_inches
	sigils_owned = PackedStringArray()
	sigils_equipped = PackedStringArray()
	obol = 0
	remnant = {}
	respawn = {}
	flags = {}
	session_kills = {}
	map_data = {"regions_owned": [], "rooms_visited": [], "pins": []}
	play_time_sec = 0.0
	deaths = 0
	flame_cap = progression.base_flame_cap
	EventBus.wax_changed.emit(wax, wax_max)
	EventBus.flame_changed.emit(flame, flame_cap)
	EventBus.obol_changed.emit(obol)
	EventBus.remnant_changed.emit(remnant)


## +1 Inch from a Beeswax Ring, capped at `max_inches` (04 §3).
func grant_inch() -> void:
	inches = mini(inches + 1, progression.max_inches)
