class_name DebugOverlay
extends CanvasLayer
## F1 (08 §7): player state / position / velocity text plus outlines of the player body, hazards and doors.
## Debug builds only (created by DebugTools). Does not touch gameplay state.

const COLOR_PLAYER: Color = Color(0.3, 1.0, 1.0)
const COLOR_HAZARD: Color = Color(1.0, 0.25, 0.25)
const COLOR_DOOR: Color = Color(0.3, 1.0, 0.4)

var _label: Label
var _drawer: ShapeDrawer


func _init() -> void:
	layer = 99
	_label = Label.new()
	_label.position = Vector2(4.0, 2.0)
	_label.add_theme_font_size_override(&"font_size", 8)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 3)
	add_child(_label)


func _process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	_label.text = describe(player)
	if player == null:
		return
	if _drawer == null or not is_instance_valid(_drawer) or _drawer.get_parent() != player:
		if _drawer != null and is_instance_valid(_drawer):
			_drawer.queue_free()
		_drawer = ShapeDrawer.new()
		player.add_child(_drawer)
	_drawer.queue_redraw()


func _exit_tree() -> void:
	if _drawer != null and is_instance_valid(_drawer):
		_drawer.queue_free()


## The text shown at the top-left (also used by tests).
static func describe(player: Player) -> String:
	if player == null:
		return "no player"
	var room_id: String = RoomManager.current_room.room_id if RoomManager.current_room != null else "-"
	var abilities: String = ",".join(GameState.abilities) if not GameState.abilities.is_empty() else "-"
	return "state %s  facing %d  floor %s\npos %.1f, %.1f  vel %.1f, %.1f\nwax %d/%d  flame %d/%d  obol %d%s\nroom %s  abilities %s\nfps %d" % [
		player.state_name, player.facing, str(player.is_on_floor()),
		player.global_position.x, player.global_position.y, player.velocity.x, player.velocity.y,
		GameState.wax, GameState.wax_max, GameState.flame, GameState.flame_cap, GameState.obol,
		" [GOD]" if DebugTools.god_mode else "",
		room_id, abilities, Engine.get_frames_per_second()]


## Draws rectangle outlines in world space (top_level, so its transform is the world's).
class ShapeDrawer:
	extends Node2D

	func _init() -> void:
		top_level = true
		z_index = 4000
		z_as_relative = false

	func _draw() -> void:
		var player: Node = get_parent()
		_outline(player.get_node_or_null("CollisionShape2D") as CollisionShape2D, DebugOverlay.COLOR_PLAYER)
		var hurt: Hurtbox = player.get_node_or_null("PlayerHurtbox") as Hurtbox
		if hurt != null:
			_outline(hurt.get_node_or_null("CollisionShape2D") as CollisionShape2D, Color(1.0, 0.9, 0.25))
		var slash: Hitbox = player.get_node_or_null("SlashHitbox") as Hitbox
		if slash != null and slash.active:
			_outline(slash.get_node_or_null("CollisionShape2D") as CollisionShape2D, Color(1.0, 0.65, 0.15))
		var room: Room = RoomManager.current_room
		if room == null:
			return
		for hazard: Hazard in room.get_hazards():
			_outline(hazard.get_node_or_null("CollisionShape2D") as CollisionShape2D, DebugOverlay.COLOR_HAZARD)
		for door: Door in room.get_doors():
			_outline(door.get_node_or_null("CollisionShape2D") as CollisionShape2D, DebugOverlay.COLOR_DOOR)
		for hb: Node in get_tree().get_nodes_in_group(&"debug_enemy_hitbox"):
			if hb is Hitbox and (hb as Hitbox).active:
				_outline(hb.get_node_or_null("CollisionShape2D") as CollisionShape2D, Color(1.0, 0.2, 0.8))

	func _outline(shape_node: CollisionShape2D, color: Color) -> void:
		if shape_node == null:
			return
		var rect: RectangleShape2D = shape_node.shape as RectangleShape2D
		if rect != null:
			draw_rect(Rect2(shape_node.global_position - rect.size * 0.5, rect.size), color, false, 1.0)
