class_name Hazard
extends Area2D
## Damaging / respawn-triggering region (spikes, deep water). Behaviour is added with the hazard-respawn task;
## `kind` tells which one. Spikes are also pogo surfaces (collision layer 10).

const KIND_SPIKE: StringName = &"spike"
const KIND_WATER_DEEP: StringName = &"water_deep"

@export var kind: StringName = KIND_SPIKE
