extends Node
## Run state: flags, inventory, abilities, Obol, Remnant (08 §3.5).
## So far only `abilities` is implemented; the rest arrives with M3.

signal abilities_changed

## Ability ids, see `Ability`. Granted by pickups, `--grant=...` and the F4 debug key.
var abilities: PackedStringArray = PackedStringArray()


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
