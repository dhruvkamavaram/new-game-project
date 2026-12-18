# sun_blocker.gd
class_name SunBlocker
extends StaticBody2D


func _ready() -> void:
	# Make sure the sun raycast can see this body (physics layer 5).
	set_collision_layer_value(5, true)

	var occluder := _find_child_of_type(LightOccluder2D) as LightOccluder2D
	if occluder == null:
		occluder = LightOccluder2D.new()
		add_child(occluder)

	var points := PackedVector2Array()
	var offset := Vector2.ZERO

	var poly_node := _find_child_of_type(CollisionPolygon2D) as CollisionPolygon2D
	var shape_node := _find_child_of_type(CollisionShape2D) as CollisionShape2D

	if poly_node:
		points = poly_node.polygon
		offset = poly_node.position
	elif shape_node and shape_node.shape is RectangleShape2D:
		var half: Vector2 = (shape_node.shape as RectangleShape2D).size / 2.0
		points = PackedVector2Array([
			Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
			Vector2(half.x, half.y), Vector2(-half.x, half.y),
		])
		offset = shape_node.position
	else:
		push_error("SunBlocker: add a CollisionShape2D (rectangle) or CollisionPolygon2D.")
		return

	var poly := OccluderPolygon2D.new()
	poly.polygon = points
	occluder.occluder = poly
	occluder.position = offset
	occluder.occluder_light_mask = 1


func _find_child_of_type(type: Variant) -> Node:
	for c in get_children():
		if is_instance_of(c, type):
			return c
	return null
