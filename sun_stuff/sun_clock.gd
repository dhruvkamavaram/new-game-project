# sun_clock.gd
# Register as an Autoload named "SunClock":
#   Project > Project Settings > Globals > Autoload, path = this file, name = SunClock.
# Do NOT add a class_name to this file (it would clash with the autoload name).
#
# This one script owns EVERYTHING about the sun:
#   - the game clock
#   - the sun direction (clockwise: east -> south -> west -> north)
#   - which blockers currently cast a shadow (drawn by shadow_layer.gd, queried by gameplay)
extends Node

signal day_started
signal night_started

# ---------------- Time tuning ----------------
var day_length_seconds: float = 600.0    # real seconds for one full 24h game day
var time_scale: float = 1.0              # 0 = paused, 60 = fast-forward for testing
var hour: float = 8.0                    # current game time, 0..24 (save/load this)
var sunrise_hour: float = 6.0
var sunset_hour: float = 18.0
var sun_path_rotation_deg: float = 0.0   # rotates the whole sun path around the map

# ---------------- Shadow tuning ----------------
var min_sun_elevation: float = 0.05      # at or below this, the sun counts as "down"
var max_sun_altitude_deg: float = 65.0   # sun height at noon. Higher = shorter noon shadows
var max_shadow_factor: float = 4.0       # cap on shadow length / object height at dawn and dusk

# ---------------- Results (read by other scripts) ----------------
var sun_is_up: bool = false
var shadow_blockers: Array = []                   # SunBlockers currently casting a shadow
var shade_zones: Array[PackedVector2Array] = []   # world-space always-shaded polygons


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	var length: float = maxf(day_length_seconds, 1.0)
	hour = fposmod(hour + delta * time_scale * 24.0 / length, 24.0)
	_refresh()


# Debug only: press T to toggle 60x time.
func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_T:
		time_scale = 1.0 if time_scale > 1.0 else 60.0


# ---------------- Sun maths ----------------

func _day_span() -> float:
	return clampf(sunset_hour - sunrise_hour, 0.1, 23.9)


# Angle of the sun around the map, in radians.
# 0 = east (right), PI/2 = south (down), PI = west (left), 3*PI/2 = north (up).
# Godot's Y axis points down, so increasing angle = clockwise on screen.
func sun_angle() -> float:
	var span: float = _day_span()
	var h: float = fposmod(hour - sunrise_hour, 24.0)
	if h < span:
		return h / span * PI
	return PI + (h - span) / (24.0 - span) * PI


# Unit vector from the ground toward the sun.
func to_sun() -> Vector2:
	return Vector2.from_angle(sun_angle() + deg_to_rad(sun_path_rotation_deg))


# 0 before sunrise and after sunset, 1 at noon.
func elevation() -> float:
	var span: float = _day_span()
	var h: float = fposmod(hour - sunrise_hour, 24.0)
	if h >= span:
		return 0.0
	return sin(h / span * PI)


# Realistic shadow length as a multiple of object height: 1 / tan(sun altitude).
# Very long when the sun is low, short at noon, capped by max_shadow_factor.
func shadow_factor() -> float:
	var altitude: float = deg_to_rad(max_sun_altitude_deg) * elevation()
	if altitude <= 0.001:
		return max_shadow_factor
	return minf(1.0 / tan(altitude), max_shadow_factor)


# 0..1 opacity multiplier so shadows fade in at sunrise and out at sunset.
func shadow_strength() -> float:
	return smoothstep(min_sun_elevation, min_sun_elevation + 0.2, elevation())


# ---------------- Gameplay query ----------------

# True if this world position is in direct sunlight right now.
# Pass the asking object as `ignore` (e.g. the player passes `self`) so that its
# OWN shadow never counts as shade for itself.
func is_in_sun(world_pos: Vector2, ignore: Node = null) -> bool:
	if not sun_is_up:
		return false
	for entry in shadow_blockers:
		if not is_instance_valid(entry):
			continue
		var blocker: SunBlocker = entry as SunBlocker
		if not blocker.affects_gameplay:
			continue
		if ignore != null and (blocker == ignore or ignore.is_ancestor_of(blocker)):
			continue
		if Geometry2D.is_point_in_polygon(world_pos, blocker.shadow_polygon):
			return false
	for poly in shade_zones:
		if Geometry2D.is_point_in_polygon(world_pos, poly):
			return false
	return true


# ---------------- Internals ----------------

func _refresh() -> void:
	var was_up: bool = sun_is_up
	sun_is_up = elevation() > min_sun_elevation
	if sun_is_up != was_up:
		if sun_is_up:
			day_started.emit()
		else:
			night_started.emit()

	shadow_blockers.clear()
	shade_zones.clear()

	# Shadow vector for one pixel of object height: points away from the sun.
	var sweep: Vector2 = -to_sun() * shadow_factor()

	for node in get_tree().get_nodes_in_group(SunBlocker.GROUP):
		var blocker: SunBlocker = node as SunBlocker
		if blocker == null or not blocker.enabled:
			continue

		if blocker.kind == SunBlocker.Kind.ALWAYS_SHADE:
			shade_zones.append(blocker.get_footprint_global())
		elif sun_is_up:
			blocker.build_shadow(sweep)
			if blocker.shadow_polygon.size() >= 3:
				shadow_blockers.append(blocker)
