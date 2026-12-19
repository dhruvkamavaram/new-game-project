# sun_blocker.gd
# Add a "SunBlocker" (Node2D) as a child of anything that should cast a shadow,
# or as a standalone node to mark a region that is always in shade (indoors, caves).
# Move it to the object's BASE and set its size to the footprint on the ground.
# It has nothing to do with physics: no collision layers, no masks.
@tool
class_name SunBlocker
extends Node2D

const GROUP := &"sun_blockers"
const ELLIPSE_STEPS := 16

enum Kind { CAST_SHADOW, ALWAYS_SHADE }
enum Shape { BOX, ELLIPSE }

## CAST_SHADOW: casts a shadow that follows the sun.
## ALWAYS_SHADE: a region that is always shaded (indoors, caves, awnings). Nothing is drawn for it.
@export var kind: Kind = Kind.CAST_SHADOW:
	set(value):
		kind = value
		queue_redraw()

## Shape of the footprint on the ground (box for crates and walls, ellipse for trunks and rocks).
@export var shape: Shape = Shape.BOX:
	set(value):
		shape = value
		queue_redraw()

## Footprint size in pixels, centered on this node.
@export var size: Vector2 = Vector2(32, 32):
	set(value):
		size = value
		queue_redraw()

## How tall the object is, in pixels. Shadow length = height * (a factor that depends on the sun).
@export var height: float = 48.0

## Turn off to stop casting shade (or just queue_free the object).
@export var enabled: bool = true

## Draw the footprint outline while the game runs (debugging).
@export var show_outline_in_game: bool = false:
	set(value):
		show_outline_in_game = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)


# Footprint corners in this node's local space.
func _local_footprint() -> PackedVector2Array:
	var pts := PackedVector2Array()
	var half: Vector2 = size.abs() * 0.5
	if shape == Shape.ELLIPSE:
		for i in ELLIPSE_STEPS:
			var a: float = TAU * float(i) / float(ELLIPSE_STEPS)
			pts.append(Vector2(cos(a) * half.x, sin(a) * half.y))
	else:
		pts.append(Vector2(-half.x, -half.y))
		pts.append(Vector2(half.x, -half.y))
		pts.append(Vector2(half.x, half.y))
		pts.append(Vector2(-half.x, half.y))
	return pts


# Footprint corners in world space (follows position, rotation and scale).
func get_footprint_global() -> PackedVector2Array:
	var out := PackedVector2Array()
	var xf: Transform2D = global_transform
	for p in _local_footprint():
		out.append(xf * p)
	return out


func _draw() -> void:
	if not (Engine.is_editor_hint() or show_outline_in_game):
		return
	var pts: PackedVector2Array = _local_footprint()
	pts.append(pts[0])
	var col: Color = Color(0.2, 0.6, 1.0) if kind == Kind.ALWAYS_SHADE else Color(1.0, 0.6, 0.1)
	draw_polyline(pts, col, 1.0)
