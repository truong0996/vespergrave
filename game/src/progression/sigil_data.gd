class_name SigilData
extends Resource
## Data definition for an equippable Sigil charm (04 §3).

@export var sigil_id: String = ""
@export var title_key: String = ""
@export var desc_key: String = ""
@export var inch_cost: int = 1
@export var tint: Color = Color("#ffc857")

@export_group("Effects (04 §3)")
## Extra Flame gained per Pricket hit on a Flame-granting target (Kindling).
@export var flame_per_hit_bonus: int = 0
## Multiplier on Remelt channel time (Quick Melt < 1 = faster).
@export var remelt_time_mult: float = 1.0
## Multiplier on slash hitbox reach along the swing axis (Long Spike).
@export var slash_reach_mult: float = 1.0
## Multiplier on slash hitbox offset from Taper so the longer box stays in front (Long Spike).
@export var slash_offset_mult: float = 1.0


## Data of every currently equipped Sigil (skips ids without a .tres).
static func equipped() -> Array[SigilData]:
	var result: Array[SigilData] = []
	for id: String in GameState.sigils_equipped:
		var sd: SigilData = GameState.get_sigil_data(id)
		if sd != null:
			result.append(sd)
	return result


## Sum of `flame_per_hit_bonus` over equipped Sigils.
static func total_flame_per_hit_bonus() -> int:
	var total: int = 0
	for sd: SigilData in equipped():
		total += sd.flame_per_hit_bonus
	return total


## Product of the float effect `property` (e.g. &"remelt_time_mult") over equipped Sigils.
static func combined_mult(property: StringName) -> float:
	var mult: float = 1.0
	for sd: SigilData in equipped():
		mult *= float(sd.get(property))
	return mult
