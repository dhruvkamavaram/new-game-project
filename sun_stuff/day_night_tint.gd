# day_night_tint.gd
# Attach to the CanvasModulate node. It tints the whole scene by time of day.
# (You no longer need a DirectionalLight2D: shadows are drawn by shadow_layer.gd.
#  PointLight2D lamps still work on top of this for night scenes.)
extends CanvasModulate

@export var night_color: Color = Color(0.12, 0.14, 0.30)
@export var day_color: Color = Color(1.0, 1.0, 1.0)
@export var dusk_color: Color = Color(1.0, 0.65, 0.45)   # warm tint near sunrise/sunset


func _process(_delta: float) -> void:
	var e: float = SunClock.elevation()
	var base: Color = night_color.lerp(day_color, smoothstep(0.0, 0.45, e))
	# Peaks when the sun is low but above the horizon, zero at night and at noon.
	var warm: float = smoothstep(0.0, 0.15, e) * (1.0 - smoothstep(0.15, 0.5, e))
	color = base.lerp(dusk_color, warm * 0.6)
