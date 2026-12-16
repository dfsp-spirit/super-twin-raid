class_name Jeep
extends CharacterBody2D

const PadInput := preload("res://scripts/pad_input.gd")

const SPEED := 260.0
const ACCELERATION := 2000.0
const FRICTION := 2400.0
const GRAVITY := 1500.0
const JUMP_VELOCITY := -560.0
const AIM_SPEED_DEG := 130.0
const FIRE_COOLDOWN := 0.12
const BULLET_SPEED := 900.0
const POWER_SHOT_SPREAD_DEG := 6.0
const SHIELD_TIME := 8.0
const INVULNERABLE_TIME := 1.0
const MIN_X := -290.0
const MAX_X := 290.0

@export var bullet_scene: PackedScene

## Gamepad device id, or -1 for keyboard only.
var pad_device := -1

@onready var _turret: Node2D = $TurretPivot
@onready var _muzzle: Marker2D = $TurretPivot/MuzzleMarker
@onready var _shield_bubble: Polygon2D = $ShieldBubble
@onready var _projectiles: Node2D = get_parent().get_node("Projectiles")

var _fire_timer := 0.0
var _autofire := false
var _jump_was_down := false
var _autofire_was_down := false
var _invulnerable := 0.0
var has_power_shot := false
var _shield_time := 0.0


func _ready() -> void:
	add_to_group("player_jeep")


func _physics_process(delta: float) -> void:
	var direction := PadInput.axis(
		pad_device, "jeep_left", "jeep_right",
		JOY_AXIS_LEFT_X, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT
	)
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * SPEED, ACCELERATION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	var jump_down := _jump_down()
	if jump_down and not _jump_was_down and is_on_floor():
		velocity.y = JUMP_VELOCITY
	_jump_was_down = jump_down

	move_and_slide()
	position.x = clampf(position.x, MIN_X, MAX_X)

	# -1 = aim up, +1 = aim down, 0 = keep current angle
	var aim := Input.get_axis("jeep_aim_up", "jeep_aim_down")
	if pad_device >= 0:
		aim -= float(Input.is_joy_button_pressed(pad_device, JOY_BUTTON_LEFT_SHOULDER))
		aim += float(Input.is_joy_button_pressed(pad_device, JOY_BUTTON_RIGHT_SHOULDER))
		var right_stick := Input.get_joy_axis(pad_device, JOY_AXIS_RIGHT_Y)
		if absf(right_stick) > PadInput.DEADZONE:
			aim += right_stick
		aim = clampf(aim, -1.0, 1.0)
	if aim != 0.0:
		_turret.rotation = clampf(
			_turret.rotation + aim * deg_to_rad(AIM_SPEED_DEG) * delta,
			deg_to_rad(-90.0), 0.0
		)

	var autofire_down := PadInput.down(pad_device, "jeep_autofire", [JOY_BUTTON_Y])
	if autofire_down and not _autofire_was_down:
		_autofire = not _autofire
	_autofire_was_down = autofire_down

	_fire_timer -= delta
	var fire_down := PadInput.down(pad_device, "jeep_fire", [JOY_BUTTON_X], JOY_AXIS_TRIGGER_RIGHT)
	if (fire_down or _autofire) and _fire_timer <= 0.0:
		_fire_timer = FIRE_COOLDOWN
		_shoot()


func _process(delta: float) -> void:
	if _shield_time > 0.0:
		_shield_time = maxf(_shield_time - delta, 0.0)
		_shield_bubble.visible = _shield_time > 0.0
	if _invulnerable > 0.0:
		_invulnerable -= delta
		modulate.a = 0.35 if int(_invulnerable * 20.0) % 2 == 0 else 1.0
		if _invulnerable <= 0.0:
			modulate.a = 1.0


## Called by enemies on contact. Placeholder until lives/respawn exist.
func hit() -> void:
	if is_invulnerable():
		return
	_invulnerable = INVULNERABLE_TIME
	has_power_shot = false


func grant_power_shot() -> void:
	has_power_shot = true


func grant_shield() -> void:
	_shield_time = SHIELD_TIME
	_shield_bubble.visible = true


func is_invulnerable() -> bool:
	return _invulnerable > 0.0 or _shield_time > 0.0


func has_shield() -> bool:
	return _shield_time > 0.0


## Forget held-button edges so nothing queued while paused fires on resume.
func reset_input() -> void:
	_jump_was_down = _jump_down()
	_autofire_was_down = PadInput.down(pad_device, "jeep_autofire", [JOY_BUTTON_Y])


func _jump_down() -> bool:
	return PadInput.down(
		pad_device, "jeep_jump",
		[JOY_BUTTON_A, JOY_BUTTON_DPAD_UP], JOY_AXIS_TRIGGER_LEFT
	)


func _shoot() -> void:
	_spawn_bullet(0.0)
	if has_power_shot:
		_spawn_bullet(-deg_to_rad(POWER_SHOT_SPREAD_DEG))


func _spawn_bullet(angle_offset: float) -> void:
	var bullet := bullet_scene.instantiate()
	_projectiles.add_child(bullet)
	bullet.global_position = _muzzle.global_position
	bullet.rotation = _turret.global_rotation + angle_offset
	bullet.speed = BULLET_SPEED
