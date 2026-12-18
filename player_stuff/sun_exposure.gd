# sun_exposure.gd  (child of the Player/NPC, positioned at the feet)
class_name SunExposure
extends Node2D

signal entered_sun
signal entered_shadow

@export var check_interval := 0.1     # 10 Hz is plenty
@export var body_to_exclude: CollisionObject2D

var in_sun := false
var indoors := 0                      # increment/decrement from Area2D signals
var _timer := 0.0


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer < check_interval:
		return
	_timer = 0.0

	var exclude: Array[RID] = []
	if body_to_exclude:
		exclude.append(body_to_exclude.get_rid())

	var now := indoors == 0 and SunClock.is_in_sun(
			global_position, get_world_2d().direct_space_state, exclude)

	if now != in_sun:
		in_sun = now
		(entered_sun if now else entered_shadow).emit()
		
	queue_redraw()


func _draw() -> void:
	var dir := SunClock.to_sun()

	var q := PhysicsRayQueryParameters2D.create(
		global_position,
		global_position + dir * SunClock.ray_length,
		SunClock.SUN_BLOCKER_MASK
	)

	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	var end := to_local(hit.position) if not hit.is_empty() else dir * SunClock.ray_length
	draw_line(Vector2.ZERO, end, Color.GREEN if not hit.is_empty() else Color.RED, 2.0)
