# sun_clock.gd
extends Node

signal hour_changed(hour: int)
signal day_started
signal night_started

const HOURS_PER_DAY := 24.0
const SUN_BLOCKER_MASK := 1 << 4      # physics layer 5
const MIN_ELEVATION := 0.05           # below this, "no sun"

# --- Tuning ---
var day_length_seconds := 60.0       # real seconds for a full 24h day
var sunrise := 6.0                    # game hours
var sunset := 18.0
var time_scale := 1.0                 # 0 = paused, 10 = debug fast-forward
var ray_length := 800.0               # must be >= light.max_distance, see pitfalls

var hour := 8.0                       # current time, 0..24
var _last_hour := -1
var _was_day := false


func _ready() -> void:
	_was_day = is_daytime()


func _process(delta: float) -> void:
	hour = fposmod(hour + delta * time_scale * HOURS_PER_DAY / day_length_seconds, HOURS_PER_DAY)

	var h := int(hour)
	if h != _last_hour:
		_last_hour = h
		hour_changed.emit(h)

	var day := is_daytime()
	if day != _was_day:
		_was_day = day
		(day_started if day else night_started).emit()


# Angle of the sun around the world, radians. 0 = east, PI/2 = south, PI = west.
func sun_angle() -> float:
	var day_len := sunset - sunrise
	var h := fposmod(hour - sunrise, HOURS_PER_DAY)
	if h <= day_len:
		return (h / day_len) * PI
	return PI + ((h - day_len) / (HOURS_PER_DAY - day_len)) * PI


# Unit vector from any world point TOWARD the sun.
func to_sun() -> Vector2:
	return Vector2.from_angle(sun_angle())


# 0 at horizon/night, 1 at noon. Drives light energy (and shadow length if you fake it).
func elevation() -> float:
	var day_len := sunset - sunrise
	var h := fposmod(hour - sunrise, HOURS_PER_DAY)
	if h > day_len:
		return 0.0
	return sin(h / day_len * PI)


func is_daytime() -> bool:
	return elevation() > MIN_ELEVATION


# Gameplay query. Call from _physics_process only.
func is_in_sun(world_pos: Vector2, space: PhysicsDirectSpaceState2D,
		exclude: Array[RID] = []) -> bool:
	if not is_daytime():
		return false
	var q := PhysicsRayQueryParameters2D.create(
			world_pos, world_pos + to_sun() * ray_length, SUN_BLOCKER_MASK)
	q.exclude = exclude
	q.collide_with_areas = false
	return space.intersect_ray(q).is_empty()
