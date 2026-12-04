class_name FxTuning
extends Resource
## Cosmetic VFX numbers (dash wind, slash smear, impacts). Source of truth at runtime:
## data/tuning/fx_tuning.tres. Distances are world px (640x360 logical space, rendered at 1920x1080 - D-071),
## times are physics frames (60/s).

const PATH: String = "res://data/tuning/fx_tuning.tres"

static var _cached: FxTuning = null

# --- Dash wind (Flicker) ---
## Wind ribbons trailing behind Taper during a dash.
@export var dash_ribbon_count: int = 6
@export var dash_ribbon_life_min: int = 9
@export var dash_ribbon_life_max: int = 17
@export var dash_ribbon_width_min: float = 1.4
@export var dash_ribbon_width_max: float = 3.4
## Vertical spread of the ribbons around the body centre.
@export var dash_ribbon_spread_y: float = 13.0
@export var dash_ribbon_wobble: float = 3.2
## Air-displacement arcs ("((") pushed out behind Taper when the dash starts.
@export var dash_start_arcs: int = 3
@export var dash_start_arc_radius: float = 13.0
## Wind motes (short streaks) emitted every frame while dashing.
@export var dash_motes_per_frame: int = 2
## Dust kicked up when the dash starts on the floor.
@export var dash_dust_count: int = 9

# --- Landing / wall slide / Remelt (11 §8) ---
## Landing dust: base count, +1 per `land_dust_per_frames` of airtime (capped), none below `land_min_air_frames`.
@export var land_dust_count: int = 5
@export var land_dust_per_frames: int = 8
@export var land_dust_max: int = 14
@export var land_min_air_frames: int = 7
@export var wall_dust_interval_frames: int = 5
@export var remelt_mote_interval_frames: int = 5

# --- Slash (Pricket) ---
## Total angle swept by the crescent, degrees.
@export var slash_span_deg: float = 130.0
## Short-axis scale of the smear (1 = circle); keeps it inside the hitbox's thin side.
@export var slash_squash: float = 0.55
## Frames the head takes to sweep from start to end.
@export var slash_sweep_frames: int = 4
## Frames to fade after the sweep ends.
@export var slash_fade_frames: int = 8
@export var slash_thickness: float = 15.0
## Parallel lagging arcs inside the main crescent.
@export var slash_afterimages: int = 2
## Embers shed from the blade tip per frame while sweeping.
@export var slash_embers_per_frame: int = 3

# --- Impacts ---
@export var hit_flash_frames: int = 8
@export var hit_ring_radius: float = 24.0
@export var hit_ray_count: int = 8
@export var hit_spark_count: int = 12
## Gloam smoke bleeding out of a struck enemy.
@export var hit_smoke_count: int = 5

# --- Enemy death: melts into wax + Gloam smoke (11 §8) ---
@export var death_wax_count: int = 14
@export var death_smoke_count: int = 9
@export var death_puddle_frames: int = 50
## Puddle half-width as a fraction of the enemy's body width.
@export var death_puddle_width_ratio: float = 0.85
@export var parry_ring_radius: float = 40.0
@export var parry_ray_count: int = 14
@export var parry_spark_count: int = 22
## Stone sparks when a swing is blocked by a shield.
@export var clang_spark_count: int = 9

# --- Candle flame on Taper's wick (HD art, D-071) ---
## Flame height / half-width above the wick tip, world px.
@export var candle_flame_height: float = 9.0
@export var candle_flame_width: float = 2.6
## Max sideways lean of the tip (world px) at full run speed; the flame trails against the motion.
@export var candle_flame_lean: float = 3.5
## Relative height flicker (0.1 = +-10%).
@export var candle_flame_flicker: float = 0.12
## Soft warm halo radius, world px.
@export var candle_flame_glow_radius: float = 9.0
## Expressive channels (11 §8): size follows Flame (0 -> min_scale, full -> max_scale), flares on a perfect parry,
## trembles when Taper is hit.
@export var candle_flame_min_scale: float = 0.65
@export var candle_flame_max_scale: float = 1.3
@export var candle_flame_burst_scale: float = 1.9
@export var candle_flame_burst_time: float = 0.4
@export var candle_flame_tremble_amount: float = 1.8
@export var candle_flame_tremble_time: float = 0.35


static func load_default() -> FxTuning:
	if _cached == null:
		_cached = load(PATH) as FxTuning
		if _cached == null:
			_cached = FxTuning.new()
	return _cached
