extends CharacterBody2D

const SPEED = 200.0
const DASH_SPEED = 600.0
const DASH_DURATION = 0.15
const DASH_COOLDOWN = 1.0

# --- Sun flash tuning ---
const SUN_FLASH_COLOR := Color(1.0, 0.25, 0.25)
const SUN_FLASH_SPEED := 10.0     # pulses per second (radians/sec of the sine)
const SUN_FADE_SPEED := 6.0       # how fast the red fades in/out

var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.RIGHT

var _flash_strength := 0.0        # 0..1, eased toward 1 in sun, 0 in shade
var _flash_time := 0.0

@onready var sun_exposure: SunExposure = $SunExposure
@onready var sprite: CanvasItem = $Sprite2D   # change to your sprite node (AnimatedSprite2D works too)


func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)

	var input_direction := Input.get_vector("left", "right", "forward", "backward")
	var direction := input_direction.normalized()

	if Input.is_action_just_pressed("dash") and not is_dashing and dash_cooldown_left == 0.0:
		is_dashing = true
		dash_time_left = DASH_DURATION
		dash_cooldown_left = DASH_COOLDOWN
		dash_direction = direction if direction != Vector2.ZERO else Vector2.RIGHT

	if is_dashing:
		velocity = dash_direction * DASH_SPEED
		dash_time_left -= delta
		if dash_time_left <= 0.0:
			is_dashing = false
	else:
		velocity = direction * SPEED

	move_and_slide()


func _process(delta: float) -> void:
	_update_sun_flash(delta)


func _update_sun_flash(delta: float) -> void:
	var target := 1.0 if sun_exposure.in_sun else 0.0
	_flash_strength = move_toward(_flash_strength, target, SUN_FADE_SPEED * delta)

	if _flash_strength <= 0.0:
		sprite.modulate = Color.WHITE
		_flash_time = 0.0
		return

	_flash_time += delta * SUN_FLASH_SPEED
	var pulse := 0.5 + 0.5 * sin(_flash_time)          # 0..1
	sprite.modulate = Color.WHITE.lerp(SUN_FLASH_COLOR, pulse * _flash_strength)
