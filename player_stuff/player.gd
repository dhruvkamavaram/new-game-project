extends CharacterBody2D

const SPEED = 200.0
const DASH_SPEED = 600.0
const DASH_DURATION = 0.15
const DASH_COOLDOWN = 1.0

var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.RIGHT

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)

	var direction := Input.get_vector("left", "right", "forward", "backward")

	if Input.is_action_just_pressed("dash") and not is_dashing and dash_cooldown_left == 0.0:
		is_dashing = true
		dash_time_left = DASH_DURATION
		dash_cooldown_left = DASH_COOLDOWN
		dash_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT

	if is_dashing:
		velocity = dash_direction * DASH_SPEED
		dash_time_left -= delta
		if dash_time_left <= 0.0:
			is_dashing = false
	else:
		velocity = direction * SPEED

	move_and_slide()
