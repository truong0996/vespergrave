extends Node
## Run state: flags, inventory, abilities, Wax, Flame, Obol, Spells (08 §3.5).

signal abilities_changed

## Ability ids, see `Ability`. Granted by pickups, `--grant=...` and the F4 debug key.
var abilities: PackedStringArray = PackedStringArray()
## Unlocked spells (`spell_id -> level`). M2 prototype starts with Ember Shot (`spell_shot: 1`)
## until the R1 secret pickup gates it in M4.
var spells: Dictionary = {"spell_shot": 1}

var wax_max: int = 5
var wax: int = 5
var flame: int = 0
var flame_cap: int = 99
var thread_count: int = 0
var wax_shards: int = 0
var pricket_level: int = 0
var inches: int = 3
var obol: int = 0
var session_kills: Dictionary = {}
var screenshake_enabled: bool = true


func _ready() -> void:
	if OS.is_debug_build() and not DebugTools.grant.is_empty():
		apply_grant_arg(DebugTools.grant)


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


## `--grant=all` or a comma separated list (`--grant=dash,glide`). Unknown ids are still stored
## (later abilities are not in `Ability.ALL` yet) but reported.
func apply_grant_arg(arg: String) -> void:
	if arg == "all":
		grant_all_abilities()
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


func add_obol(amount: int) -> void:
	if amount == 0:
		return
	obol = maxi(obol + amount, 0)
	EventBus.obol_changed.emit(obol)


func reset_combat_state() -> void:
	wax = wax_max
	flame = 0
	EventBus.wax_changed.emit(wax, wax_max)
	EventBus.flame_changed.emit(flame, flame_cap)
	EventBus.obol_changed.emit(obol)
