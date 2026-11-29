class_name Hurtbox
extends Area2D
## Damage receiver (08 §3.3). Deduplicates hits by `DamageInfo.attack_id`.

signal hit_received(info: DamageInfo, hitbox: Hitbox)

const MAX_REMEMBERED_IDS: int = 32

@export var invulnerable: bool = false
## False for destructible walls/levers so hitting world props does not farm Flame.
@export var grants_flame: bool = true
var owner_entity: Node = null

var _seen_ids: Array[int] = []


func _ready() -> void:
	if owner_entity == null:
		owner_entity = get_parent()


func receive_hit(hitbox: Hitbox, info: DamageInfo) -> bool:
	if invulnerable or info == null:
		return false
	if info.attack_id > 0 and _seen_ids.has(info.attack_id):
		return false
	if info.attack_id > 0:
		_seen_ids.append(info.attack_id)
		if _seen_ids.size() > MAX_REMEMBERED_IDS:
			_seen_ids.remove_at(0)
	hit_received.emit(info, hitbox)
	return true


func clear_seen_attacks() -> void:
	_seen_ids.clear()


func ignore_attack_id(attack_id: int) -> void:
	if attack_id <= 0 or _seen_ids.has(attack_id):
		return
	_seen_ids.append(attack_id)
	if _seen_ids.size() > MAX_REMEMBERED_IDS:
		_seen_ids.remove_at(0)
