# day_night_visuals.gd
extends Node2D

@export var sun: DirectionalLight2D
@export var ambient: CanvasModulate
@export var ambient_gradient: Gradient
@export var sun_gradient: Gradient
@export var max_energy := 1.0
@export var rotation_offset := -PI / 2.0


func _ready() -> void:
	# Fall back to nodes with these names if exports weren't assigned.
	if sun == null:
		sun = get_node_or_null("Sun") as DirectionalLight2D
	if ambient == null:
		ambient = get_node_or_null("CanvasModulate") as CanvasModulate

	if sun == null or ambient == null:
		push_error("day_night_visuals: assign 'sun' (DirectionalLight2D) and 'ambient' (CanvasModulate), or name the children 'Sun' and 'CanvasModulate'.")
		set_process(false)
		return

	if ambient_gradient == null:
		ambient_gradient = _make_gradient(
			[0.0, 0.22, 0.30, 0.5, 0.70, 0.78, 1.0],
			[Color(0.12, 0.14, 0.30), Color(0.12, 0.14, 0.30), Color(1.0, 0.7, 0.55),
			 Color(1, 1, 1), Color(1.0, 0.6, 0.45), Color(0.12, 0.14, 0.30), Color(0.12, 0.14, 0.30)])
	if sun_gradient == null:
		sun_gradient = _make_gradient(
			[0.0, 0.25, 0.5, 0.75, 1.0],
			[Color(0.6, 0.7, 1.0), Color(1.0, 0.7, 0.5), Color(1, 1, 0.95),
			 Color(1.0, 0.6, 0.4), Color(0.6, 0.7, 1.0)])


func _make_gradient(offsets: Array, colors: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colors)
	return g


func _process(_delta: float) -> void:
	var to_sun := SunClock.to_sun()
	var e := SunClock.elevation()
	var t := SunClock.hour / 24.0

	sun.rotation = (-to_sun).angle() + rotation_offset
	sun.color = sun_gradient.sample(t)
	sun.energy = max_energy * smoothstep(0.0, 0.3, e)
	sun.shadow_enabled = e > 0.02
	sun.shadow_color = Color(0, 0, 0, smoothstep(0.0, 0.2, e))
	ambient.color = ambient_gradient.sample(t)
