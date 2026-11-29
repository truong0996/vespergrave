class_name ProgressionTuning
extends Resource
## Run-progression numbers (03 §5–§6, 04 §3–§4). Stored in data/tuning/progression_tuning.tres.

const PATH: String = "res://data/tuning/progression_tuning.tres"

@export_group("Flame (03 §5)")
@export var base_flame_cap: int = 99
## Max Flame while a Guttered Remnant exists (03 §6).
@export var remnant_flame_cap: int = 66
## Wick Threads per +flame_per_thread_set reserve.
@export var threads_per_set: int = 3
@export var flame_per_thread_set: int = 33
@export var max_thread_bonus: int = 99

@export_group("Wax (04 §4)")
@export var start_wax_max: int = 5
@export var wax_max_limit: int = 9
@export var shards_per_wax: int = 4

@export_group("Inch (04 §3)")
@export var start_inches: int = 3
@export var max_inches: int = 10


func flame_cap_for(thread_count: int) -> int:
	var bonus: int = (thread_count / maxi(threads_per_set, 1)) * flame_per_thread_set
	return base_flame_cap + mini(bonus, max_thread_bonus)
