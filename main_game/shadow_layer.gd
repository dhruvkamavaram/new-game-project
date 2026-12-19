# shadow_layer.gd
# One Node2D that draws every shadow. Place it in the world scene
# ABOVE the ground and BELOW the characters/objects (ground z_index -10, this -5, entities 0).
# Do not put it inside a CanvasLayer.
extends Node2D

## Colour and opacity of ALL shadows. Dark gray, a little transparent.
@export var shadow_color: Color = Color(0.12, 0.12, 0.14, 0.45)
## Draw the exact polygons gameplay uses: green = shadows, blue = always-shade zones.
@export var debug_outlines: bool = false

const SHADER_CODE := """
shader_type canvas_item;
uniform vec4 shadow_color = vec4(0.12, 0.12, 0.14, 0.45);
void fragment() {
	// Keep only the shape (alpha) of whatever is drawn; replace its colour.
	COLOR = vec4(shadow_color.rgb, COLOR.a * shadow_color.a);
}
"""

var _material: ShaderMaterial
var _debug_node: Node2D


func _ready() -> void:
	var shader := Shader.new()
	shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	material = _material

	# Separate child for debug lines, so the shadow shader doesn't recolour them.
	_debug_node = Node2D.new()
	_debug_node.draw.connect(_draw_debug)
	add_child(_debug_node)


func _process(_delta: float) -> void:
	var c: Color = shadow_color
	c.a *= SunClock.shadow_strength()
	_material.set_shader_parameter("shadow_color", c)
	queue_redraw()
	if debug_outlines:
		_debug_node.queue_redraw()


func _draw() -> void:
	# Shadow data is in world space; convert so this node may sit anywhere.
	var world_to_canvas: Transform2D = global_transform.affine_inverse()
	for entry in SunClock.shadow_blockers:
		if is_instance_valid(entry):
			(entry as SunBlocker).draw_shadow(self, world_to_canvas)


func _draw_debug() -> void:
	if not debug_outlines:
		return
	var xf: Transform2D = _debug_node.global_transform.affine_inverse()
	for entry in SunClock.shadow_blockers:
		if is_instance_valid(entry):
			_outline(xf, (entry as SunBlocker).shadow_polygon, Color(0.2, 1.0, 0.2))
	for poly in SunClock.shade_zones:
		_outline(xf, poly, Color(0.2, 0.6, 1.0))


func _outline(xf: Transform2D, world_poly: PackedVector2Array, col: Color) -> void:
	if world_poly.size() < 2:
		return
	var pts: PackedVector2Array = xf * world_poly
	pts.append(pts[0])
	_debug_node.draw_polyline(pts, col, 2.0)
