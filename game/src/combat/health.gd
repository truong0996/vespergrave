class_name Health
extends Node
## Reusable HP component for enemies and player-side entities (08 §2).

signal changed(current: int, max_value: int)
signal damaged(amount: int, info: DamageInfo)
signal healed(amount: int)
signal died

@export var max_hp: int = 1
var current_hp: int = 1


func _ready() -> void:
	current_hp = maxi(current_hp, 0)
	if current_hp > max_hp:
		current_hp = max_hp


func reset(new_max: int = -1) -> void:
	if new_max > 0:
		max_hp = new_max
	current_hp = max_hp
	changed.emit(current_hp, max_hp)


func is_dead() -> bool:
	return current_hp <= 0


func apply_damage(info: DamageInfo) -> int:
	if is_dead() or info == null or info.amount <= 0:
		return 0
	var dealt: int = mini(info.amount, current_hp)
	current_hp -= dealt
	changed.emit(current_hp, max_hp)
	damaged.emit(dealt, info)
	if current_hp <= 0:
		died.emit()
	return dealt


func heal(amount: int) -> int:
	if is_dead() or amount <= 0 or current_hp >= max_hp:
		return 0
	var gained: int = mini(amount, max_hp - current_hp)
	current_hp += gained
	changed.emit(current_hp, max_hp)
	healed.emit(gained)
	return gained
