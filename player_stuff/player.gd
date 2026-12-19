# player.gd
extends CharacterBody2D

const SPEED = 200.0
const DASH_SPEED = 600.0
const DASH_DURATION = 0.15
const DASH_COOLDOWN = 1.0

# --- Sun flash tuning ---
const SUN_FLASH_COLOR := Color(1.0, 0.25, 0.25)
const SUN_FLASH_SPEED := 10.0   # pulse speed
const SUN_FADE_SPEED := 6.0     # how quickly the red fades in and out

## Leave empty to auto-find your Sprite2D / AnimatedSprite2D child.
@export var sprite: CanvasItem
## Where the feet are, relative to this node's origin. The sun check samples this point.
@export var feet_offset: Vector2 = Vector2.ZERO
## Draws a dot at the sample point: red = in sun, green = in shade.
@export var debug_sun: bool = false

var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.RIGHT

var in_sun: bool = false
var _flash_strength: float = 0.0
var _flash_time: float = 0.0
var _was_flashing: bool = false


func _ready() -> void:
	if sprite == null:
		sprite = _find_sprite()
	if sprite == null:
		push_warning("player.gd: no Sprite2D/AnimatedSprite2D child found. Assign 'sprite' in the Inspector.")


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

	# Sun check: the same polygons that are drawn on screen.
	# Passing `self` stops the player's own shadow from counting as shade.
	in_sun = SunClock.is_in_sun(to_global(feet_offset), self)
	# if in_sun:
	#	health -= burn_rate * delta

	if debug_sun:
		queue_redraw()


func _process(delta: float) -> void:
	_update_sun_flash(delta)


func _update_sun_flash(delta: float) -> void:
	if sprite == null:
		return

	var target: float = 1.0 if in_sun else 0.0
	_flash_strength = move_toward(_flash_strength, target, SUN_FADE_SPEED * delta)

	if _flash_strength <= 0.0:
		# Only reset the colour once, so other effects (hit flash etc.) are left alone in shade.
		if _was_flashing:
			sprite.modulate = Color.WHITE
			_was_flashing = false
		_flash_time = 0.0
		return

	_was_flashing = true
	_flash_time += delta * SUN_FLASH_SPEED
	var pulse: float = 0.5 + 0.5 * sin(_flash_time)
	sprite.modulate = Color.WHITE.lerp(SUN_FLASH_COLOR, pulse * _flash_strength)


func _draw() -> void:
	if debug_sun:
		draw_circle(feet_offset, 4.0, Color.RED if in_sun else Color.GREEN)


func _find_sprite() -> CanvasItem:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D:
			return child as CanvasItem
	return null
