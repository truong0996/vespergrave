class_name Hitbox
extends Area2D
## Active damage region (08 §3.3). Can deliver hits to Hurtboxes and participate in weapon parry/clash.

signal hit_delivered(hurtbox: Hurtbox, info: DamageInfo)

var active: bool = false
var damage_info: DamageInfo = null
var parryable: bool = false
var can_clash: bool = false
var activated_frame: int = -1
## When true, this hitbox represents an enemy contact body rather than an active weapon swing.
@export var is_contact_hitbox: bool = false
## When false, overlaps are polled by the owner (e.g. PlayerCombat handles parry/shield/pogo priority).
@export var auto_deliver: bool = true
var owner_entity: Node = null


func _ready() -> void:
	if owner_entity == null:
		owner_entity = get_parent()
	monitoring = active
	monitorable = active


func activate(info: DamageInfo) -> void:
	damage_info = info
	parryable = info.parryable
	can_clash = info.can_clash
	active = true
	activated_frame = Engine.get_physics_frames()
	monitoring = true
	monitorable = true


func deactivate() -> void:
	active = false
	damage_info = null
	parryable = false
	can_clash = false
	set_deferred(&"monitoring", false)
	set_deferred(&"monitorable", false)


func frames_since_activation() -> int:
	if not active or activated_frame < 0:
		return 0
	return maxi(Engine.get_physics_frames() - activated_frame, 0)


## True while `parryable` and within the first `window_frames` physics frames of activation (03 §3.2).
func is_in_parry_window(window_frames: int) -> bool:
	return active and parryable and frames_since_activation() < window_frames


func _physics_process(_delta: float) -> void:
	if active and auto_deliver:
		scan_overlaps()


func scan_overlaps() -> void:
	if not active or not monitoring or damage_info == null:
		return
	for area: Area2D in current_overlaps():
		_try_hit(area)


## Overlapping areas as of *this* physics frame. `get_overlapping_areas()` only reports areas one
## physics step after `monitoring` turns on, which would shave a frame off every active/parry window
## (03 §3.1–§3.2), so the first frames after activation use a direct shape query instead.
func current_overlaps() -> Array[Area2D]:
	if frames_since_activation() > 1 or not is_inside_tree():
		return get_overlapping_areas()
	var result: Array[Area2D] = []
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for child: Node in get_children():
		var col: CollisionShape2D = child as CollisionShape2D
		if col == null or col.disabled or col.shape == null:
			continue
		var params: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		params.shape = col.shape
		params.transform = col.global_transform
		params.collision_mask = collision_mask
		params.collide_with_areas = true
		params.collide_with_bodies = false
		params.exclude = [get_rid()]
		for hit: Dictionary in space.intersect_shape(params, 32):
			var area: Area2D = hit.get("collider") as Area2D
			if area != null and area.monitorable and not result.has(area):
				result.append(area)
	return result


func _try_hit(area: Area2D) -> void:
	if not active or damage_info == null:
		return
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox == null:
		return
	var info: DamageInfo = damage_info
	if is_contact_hitbox and info.attack_id == 0:
		info = DamageInfo.create(info.amount, info.source, info.direction, info.knockback, info.kind, info.parryable)
	if hurtbox.receive_hit(self, info):
		hit_delivered.emit(hurtbox, info)
