class_name Hazard
extends Area2D
## Respawn-triggering region (spikes, deep water). Emits `player_touched`; RoomManager sends the player to the
## nearest safe point (03 §4). Damage arrives with the health system (M2). Spikes are also pogo surfaces (layer 10).
## Must not reference `Player` (the importer builds hazards headless).

signal player_touched(hazard: Hazard)

const KIND_SPIKE: StringName = &"spike"
const KIND_WATER_DEEP: StringName = &"water_deep"

@export var kind: StringName = KIND_SPIKE


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		player_touched.emit(self)
