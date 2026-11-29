class_name Room
extends Node2D
## Root of a room scene (08 §3.4). Header data comes from the ASCII source via the importer;
## everything the importer generates lives under the `Generated` child, hand-made content goes beside it.

@export var room_id: String = ""
@export var region_id: String = ""
@export var room_name: String = ""
@export var tags: PackedStringArray = PackedStringArray()
## Room rectangle in room-local px (origin = top-left of the ASCII grid, 16 px per tile).
@export var bounds: Rect2 = Rect2()


func _ready() -> void:
	_spawn_entities()


func _spawn_entities() -> void:
	var holder: Node = get_node_or_null("Generated/Entities")
	if get_node_or_null("/root/GameState") == null:
		return
	var factory: GDScript = load("res://src/world/entity_factory.gd") as GDScript
	if holder != null:
		for child: Node in holder.get_children():
			var marker: Marker2D = child as Marker2D
			if marker != null and marker.has_meta(&"entity_type"):
				factory.call("spawn_into_room", self, marker)
	factory.call("setup_room_mechanics", self)
	factory.call("spawn_remnant_if_needed", self)


func has_tag(tag: String) -> bool:
	return tags.has(tag)


func get_door(door_id: String) -> Door:
	return get_node_or_null("Generated/Doors/Door_%s" % door_id) as Door


func get_doors() -> Array[Door]:
	var out: Array[Door] = []
	var holder: Node = get_node_or_null("Generated/Doors")
	if holder != null:
		for child: Node in holder.get_children():
			if child is Door:
				out.append(child as Door)
	return out


func get_hazards() -> Array[Hazard]:
	var out: Array[Hazard] = []
	var holder: Node = get_node_or_null("Generated/Hazards")
	if holder != null:
		for child: Node in holder.get_children():
			if child is Hazard:
				out.append(child as Hazard)
	return out


## Where the player starts in a test room (`P` in the ASCII), or Vector2.INF when the room has none.
func get_player_spawn() -> Vector2:
	var marker: Marker2D = get_node_or_null("Generated/Markers/PlayerSpawn") as Marker2D
	return marker.position if marker != null else Vector2.INF
