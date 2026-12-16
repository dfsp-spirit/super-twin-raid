class_name Heli
extends CharacterBody2D

const PadInput := preload("res://scripts/pad_input.gd")

const SPEED := 280.0
const ACCELERATION := 2400.0
const FRICTION := 3000.0
const FIRE_COOLDOWN := 0.09
const BULLET_SPEED := 900.0
const POWER_SHOT_OFFSET := Vector2(40, 6)
const SHIELD_TIME := 8.0
const ROTOR_SPEED := 26.0
const INVULNERABLE_TIME := 1.0
const MIN_X := -290.0
const MAX_X := 290.0
const MIN_Y := -160.0
const MAX_Y := 50.0

@export var bullet_scene: PackedScene

## Gamepad device id, or -1 for keyboard only.
var pad_device := -1

@onready var _rotor: Polygon2D = $Rotor
@onready var _shield_bubble: Polygon2D = $ShieldBubble
@onready var _projectiles: Node2D = get_parent().get_node("Projectiles")

var _fire_timer := 0.0
var _autofire := false
var _autofire_was_down := false
var _rotor_phase := 0.0
var _invulnerable := 0.0
var has_power_shot := false
var _shield_time := 0.0


func _ready() -> void:
	add_to_group("player_heli")


func _physics_process(delta: float) -> void:
	var direction := PadInput.move(pad_device, "heli_left", "heli_right", "heli_up", "heli_down")
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction.normalized() * SPEED, ACCELERATION * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)

	position += velocity * delta
	position.x = clampf(position.x, MIN_X, MAX_X)
	position.y = clampf(position.y, MIN_Y, MAX_Y)

	var autofire_down := PadInput.down(pad_device, "heli_autofire", [JOY_BUTTON_Y])
	if autofire_down and not _autofire_was_down:
		_autofire = not _autofire
	_autofire_was_down = autofire_down

	_fire_timer -= delta
	var fire_down := PadInput.down(pad_device, "heli_fire", [JOY_BUTTON_X], JOY_AXIS_TRIGGER_RIGHT)
	if (fire_down or _autofire) and _fire_timer <= 0.0:
		_fire_timer = FIRE_COOLDOWN
		_shoot()


func _process(delta: float) -> void:
	# Fake a spinning rotor by squashing the rotor bar horizontally.
	_rotor_phase += delta * ROTOR_SPEED
	_rotor.scale.x = maxf(absf(cos(_rotor_phase)), 0.15)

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
	_autofire_was_down = PadInput.down(pad_device, "heli_autofire", [JOY_BUTTON_Y])


func _shoot() -> void:
	_spawn_bullet(Vector2(40, -1), 0.0)
	if has_power_shot:
		_spawn_bullet(POWER_SHOT_OFFSET, 0.0)
	_spawn_bullet(Vector2(26, 10), deg_to_rad(45.0))


func _spawn_bullet(offset: Vector2, angle: float) -> void:
	var bullet := bullet_scene.instantiate()
	_projectiles.add_child(bullet)
	bullet.global_position = global_position + offset
	bullet.rotation = angle
	bullet.speed = BULLET_SPEED
