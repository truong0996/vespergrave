class_name Fx
extends RefCounted
## Spawns combat / movement VFX into the active room (so they are freed on room change and freeze with hit-stop).
## All numbers come from FxTuning (data/tuning/fx_tuning.tres). Every call is a no-op when there is no room to draw in.

## Tests set this to capture spawned effects without a RoomManager room.
static var container_override: Node = null


static func container(tree: SceneTree) -> Node:
	if container_override != null and is_instance_valid(container_override):
		return container_override
	if is_instance_valid(RoomManager.current_room):
		return RoomManager.current_room
	if tree != null and tree.current_scene != null:
		return tree.current_scene
	return null


## Dash (Flicker): wind ribbons + motes behind Taper, air-displacement arcs, and dust when leaving the floor.
static func dash(player: Player, direction: int) -> void:
	var root: Node = container(player.get_tree())
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	var wind: FxDashWind = FxDashWind.new()
	wind.target = player
	wind.direction = direction
	wind.tuning = t
	root.add_child(wind)
	var centre: Vector2 = player.global_position + Vector2(0.0, -2.0)
	var behind: float = PI if direction > 0 else 0.0
	for i: int in t.dash_start_arcs:
		# "((" shells pushed backwards: each one a little further out and later.
		var arc: FxSlashArc = FxSlashArc.new()
		var spread: float = 0.75 - 0.12 * float(i)
		arc.center = centre - Vector2(float(direction) * (4.0 + 7.0 * float(i)), 0.0)
		arc.a_start = behind - spread
		arc.a_end = behind + spread
		arc.radius = t.dash_start_arc_radius + 4.0 * float(i)
		arc.radius_growth = 0.9
		arc.thickness = 6.0 - float(i)
		arc.sweep_frames = 3
		arc.fade_frames = 7 + i * 2
		arc.afterimages = 0
		arc.embers_per_frame = 0
		arc.glow_color = FxColors.S4
		arc.body_color = FxColors.S6
		arc.core_color = FxColors.W3
		root.add_child(arc)
	if player.is_on_floor() and t.dash_dust_count > 0:
		var dust: FxSparks = FxSparks.new()
		var spec: FxSparks.Spec = FxSparks.Spec.new()
		spec.kind = FxSparks.Kind.DOT
		spec.spread = 0.5
		spec.speed_min = 30.0
		spec.speed_max = 90.0
		spec.life_min = 12
		spec.life_max = 22
		spec.color_a = FxColors.S5
		spec.color_b = FxColors.S3
		spec.size = 1.8
		spec.grow = 1.2
		spec.gravity = -20.0
		spec.drag = 0.07
		root.add_child(dust)
		dust.emit(spec, player.global_position + Vector2(-float(direction) * 4.0, 12.0), behind - float(direction) * 0.4, t.dash_dust_count)


## Dust count for a landing after `air_frames` in the air (0 = no puff for tiny hops). Pure, for tests.
static func land_dust_amount(t: FxTuning, air_frames: int) -> int:
	if air_frames < t.land_min_air_frames:
		return 0
	return mini(t.land_dust_count + air_frames / maxi(t.land_dust_per_frames, 1), t.land_dust_max)


## Taper lands: a low puff of stone dust sliding out to both sides along the floor.
static func land(tree: SceneTree, foot: Vector2, air_frames: int) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	var count: int = land_dust_amount(t, air_frames)
	if count <= 0:
		return
	for side: int in [-1, 1]:
		var dust: FxSparks = FxSparks.new()
		var spec: FxSparks.Spec = FxSparks.Spec.new()
		spec.kind = FxSparks.Kind.DOT
		spec.spread = 0.25
		spec.speed_min = 25.0
		spec.speed_max = 80.0
		spec.life_min = 12
		spec.life_max = 24
		spec.color_a = FxColors.S5
		spec.color_b = FxColors.S3
		spec.size = 1.7
		spec.grow = 1.3
		spec.gravity = -16.0
		spec.drag = 0.08
		root.add_child(dust)
		dust.emit(spec, foot + Vector2(float(side) * 3.0, -1.0), 0.0 if side > 0 else PI, int(ceil(float(count) * 0.5)))


## Sliding down a wall: a few grains of dust shaken loose from the wall, drifting down and away from it.
static func wall_dust(tree: SceneTree, at: Vector2, wall_side: int) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var dust: FxSparks = FxSparks.new()
	var spec: FxSparks.Spec = FxSparks.Spec.new()
	spec.kind = FxSparks.Kind.DOT
	spec.spread = 0.6
	spec.speed_min = 8.0
	spec.speed_max = 30.0
	spec.life_min = 10
	spec.life_max = 20
	spec.color_a = FxColors.S5
	spec.color_b = FxColors.S3
	spec.size = 1.3
	spec.grow = 1.0
	spec.gravity = 60.0
	spec.drag = 0.06
	root.add_child(dust)
	dust.emit(spec, at, PI if wall_side > 0 else 0.0, 2)


## Remelt channelling (`strong` = the heal lands): warm motes of melted wax drifting up around Taper.
static func remelt_motes(tree: SceneTree, at: Vector2, strong: bool) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var motes: FxSparks = FxSparks.new()
	var spec: FxSparks.Spec = FxSparks.Spec.new()
	spec.kind = FxSparks.Kind.DOT
	spec.spread = 1.2
	spec.speed_min = 10.0
	spec.speed_max = 40.0 if not strong else 90.0
	spec.life_min = 16
	spec.life_max = 30
	spec.color_a = FxColors.F4
	spec.color_b = FxColors.F3
	spec.size = 1.2 if not strong else 1.8
	spec.gravity = -45.0
	spec.drag = 0.05
	root.add_child(motes)
	motes.emit(spec, at, -PI * 0.5, 2 if not strong else 12)


## Pricket swing: crescent smear around Taper. `reach` = distance from the body centre to the far edge of the hitbox.
static func slash(player: Player, dir: Vector2, variant: int, reach: float) -> void:
	var root: Node = container(player.get_tree())
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	var arc: FxSlashArc = FxSlashArc.new()
	var span: float = deg_to_rad(t.slash_span_deg)
	var sweep: float = 1.0 if variant == 0 else -1.0 # A sweeps top -> bottom, B bottom -> top
	var local_start: float = -span * 0.5 * sweep
	var local_end: float = span * 0.5 * sweep
	if dir.y == 0.0:
		if dir.x >= 0.0:
			arc.a_start = local_start
			arc.a_end = local_end
		else:
			arc.a_start = PI - local_start # mirror so the same variant reads the same way facing left
			arc.a_end = PI - local_end
	elif dir.y < 0.0:
		arc.a_start = -PI * 0.5 + local_start
		arc.a_end = -PI * 0.5 + local_end
	else:
		arc.a_start = PI * 0.5 - local_start
		arc.a_end = PI * 0.5 - local_end
	# Pivot a little behind the body so the crescent's outer edge lands on the hitbox's far edge.
	arc.center = player.global_position + Vector2(0.0, -2.0) - dir * 3.0
	arc.radius = maxf(reach - 2.0, 18.0)
	arc.thickness = t.slash_thickness
	# Hitboxes are flat (40x26 sideways, 28x40 up/down): flatten the smear along the short axis.
	arc.squash = Vector2(1.0, t.slash_squash) if dir.y == 0.0 else Vector2(t.slash_squash, 1.0)
	arc.sweep_frames = t.slash_sweep_frames
	arc.fade_frames = t.slash_fade_frames
	arc.afterimages = t.slash_afterimages
	arc.embers_per_frame = t.slash_embers_per_frame
	root.add_child(arc)


## A swing connected with an enemy: warm impact + Gloam smoke bleeding out of it.
static func hit(tree: SceneTree, at: Vector2, dir: Vector2) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	_impact(root, at, dir, t.hit_flash_frames, t.hit_ring_radius, t.hit_ray_count, FxColors.F4, 34.0)
	var heading: float = dir.angle()
	_sparks(root, at, heading, t.hit_spark_count, FxColors.F4, FxColors.F2, 90.0, 240.0, 0.8, 1.5)
	if t.hit_smoke_count > 0:
		var smoke: FxSparks = FxSparks.new()
		var spec: FxSparks.Spec = FxSparks.Spec.new()
		spec.kind = FxSparks.Kind.DOT
		spec.spread = 0.9
		spec.speed_min = 20.0
		spec.speed_max = 70.0
		spec.life_min = 16
		spec.life_max = 30
		spec.color_a = FxColors.G4
		spec.color_b = FxColors.G1
		spec.size = 2.4
		spec.grow = 1.6
		spec.gravity = -50.0 # Gloam smoke climbs (11 §3: flows upwards)
		spec.drag = 0.05
		root.add_child(smoke)
		smoke.emit(spec, at, heading, t.hit_smoke_count)


## An enemy dies: its body melts into a wax puddle on the floor, wax drips fall, Gloam smoke climbs (11 §8).
## `at` = body centre, `body_size` = collision body, so the puddle sits on the floor under it.
static func enemy_death(tree: SceneTree, at: Vector2, body_size: Vector2) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	var foot: Vector2 = at + Vector2(0.0, body_size.y * 0.5)
	var puddle: FxWaxPuddle = FxWaxPuddle.new()
	puddle.pos = foot
	puddle.half_width = maxf(body_size.x * t.death_puddle_width_ratio, 6.0)
	puddle.frames = t.death_puddle_frames
	root.add_child(puddle)
	if t.death_wax_count > 0:
		var drips: FxSparks = FxSparks.new()
		var spec: FxSparks.Spec = FxSparks.Spec.new()
		spec.kind = FxSparks.Kind.DOT
		spec.spread = 1.3
		spec.speed_min = 15.0
		spec.speed_max = 80.0
		spec.life_min = 14
		spec.life_max = 28
		spec.color_a = FxColors.W3
		spec.color_b = FxColors.W2
		spec.size = 1.9
		spec.gravity = 320.0 # wax drips fall
		spec.drag = 0.04
		root.add_child(drips)
		drips.emit(spec, at, -PI * 0.5, t.death_wax_count) # burst upward then rain down
	if t.death_smoke_count > 0:
		var smoke: FxSparks = FxSparks.new()
		var sspec: FxSparks.Spec = FxSparks.Spec.new()
		sspec.kind = FxSparks.Kind.DOT
		sspec.spread = 0.8
		sspec.speed_min = 12.0
		sspec.speed_max = 45.0
		sspec.life_min = 28
		sspec.life_max = 48
		sspec.color_a = FxColors.G4
		sspec.color_b = FxColors.G1
		sspec.size = 3.0
		sspec.grow = 1.8
		sspec.gravity = -42.0 # Gloam smoke climbs (11 §3)
		sspec.drag = 0.05
		root.add_child(smoke)
		smoke.emit(sspec, at, -PI * 0.5, t.death_smoke_count)


## Perfect parry: a bigger, brighter burst (warm = parry-able, 11 §2).
static func parry(tree: SceneTree, at: Vector2, dir: Vector2) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	_impact(root, at, dir, t.hit_flash_frames + 4, t.parry_ring_radius, t.parry_ray_count, FxColors.F4, 52.0)
	_sparks(root, at, dir.angle(), t.parry_spark_count, FxColors.F4, FxColors.F3, 110.0, 300.0, 3.2, 1.7)


## Swing blocked by a shield: cold stone sparks, no warm flash.
static func clang(tree: SceneTree, at: Vector2, dir: Vector2) -> void:
	var root: Node = container(tree)
	if root == null:
		return
	var t: FxTuning = FxTuning.load_default()
	_sparks(root, at, (-dir).angle(), t.clang_spark_count, FxColors.S6, FxColors.S4, 70.0, 200.0, 1.0, 1.3)
	_impact(root, at, -dir, 5, 14.0, 5, FxColors.S6, 0.0, FxColors.S5, FxColors.S6)


## Ember Shot hit: the HD burst sprite pops and fades (D-092). No-op without HD art.
static func ember_impact(tree: SceneTree, at: Vector2) -> void:
	var root: Node = container(tree)
	var holder: Node2D = PropArt.make_holder("ember_impact")
	if root == null or holder == null:
		if holder != null:
			holder.free()
		return
	holder.z_index = 30
	holder.scale = Vector2(0.35, 0.35)
	root.add_child(holder)
	holder.global_position = at
	var tw: Tween = holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector2(0.9, 0.9), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 0.0, 0.2).set_delay(0.06)
	tw.chain().tween_callback(holder.queue_free)


static func _impact(root: Node, at: Vector2, dir: Vector2, frames: int, ring: float, rays: int, core: Color,
		mark: float, ring_col: Color = FxColors.F3, ray_col: Color = FxColors.W3) -> void:
	var fx: FxImpact = FxImpact.new()
	fx.pos = at
	fx.dir = dir if dir != Vector2.ZERO else Vector2.RIGHT
	fx.frames = frames
	fx.ring_radius = ring
	fx.ray_count = rays
	fx.core_color = core
	fx.ring_color = ring_col
	fx.ray_color = ray_col
	fx.mark_length = mark
	root.add_child(fx)


static func _sparks(root: Node, at: Vector2, angle: float, count: int, a: Color, b: Color,
		speed_min: float, speed_max: float, spread: float, size: float) -> void:
	if count <= 0:
		return
	var sparks: FxSparks = FxSparks.new()
	var spec: FxSparks.Spec = FxSparks.Spec.new()
	spec.spread = spread
	spec.speed_min = speed_min
	spec.speed_max = speed_max
	spec.life_min = 10
	spec.life_max = 24
	spec.color_a = a
	spec.color_b = b
	spec.size = size
	spec.length = 1.4
	spec.gravity = 220.0
	spec.drag = 0.05
	root.add_child(sparks)
	sparks.emit(spec, at, angle, count)
