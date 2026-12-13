extends CharacterBody2D

const SPEED := 280.0
const ACCELERATION := 2400.0
const FRICTION := 3000.0
const FIRE_COOLDOWN := 0.09
const BULLET_SPEED := 900.0
const ROTOR_SPEED := 26.0
const MIN_X := -290.0
const MAX_X := 290.0
const MIN_Y := -160.0
const MAX_Y := 50.0

@export var bullet_scene: PackedScene

@onready var _rotor: Polygon2D = $Rotor
@onready var _projectiles: Node2D = get_parent().get_node("Projectiles")

var _fire_timer := 0.0
var _autofire := false
var _rotor_phase := 0.0


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("heli_left", "heli_right", "heli_up", "heli_down")
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction.normalized() * SPEED, ACCELERATION * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)

	position += velocity * delta
	position.x = clampf(position.x, MIN_X, MAX_X)
	position.y = clampf(position.y, MIN_Y, MAX_Y)

	if Input.is_action_just_pressed("heli_autofire"):
		_autofire = not _autofire

	_fire_timer -= delta
	if (Input.is_action_pressed("heli_fire") or _autofire) and _fire_timer <= 0.0:
		_fire_timer = FIRE_COOLDOWN
		_shoot()


func _process(delta: float) -> void:
	# Fake a spinning rotor by squashing the rotor bar horizontally.
	_rotor_phase += delta * ROTOR_SPEED
	_rotor.scale.x = maxf(absf(cos(_rotor_phase)), 0.15)


func _shoot() -> void:
	_spawn_bullet(Vector2(40, -1), 0.0)
	_spawn_bullet(Vector2(26, 10), deg_to_rad(45.0))


func _spawn_bullet(offset: Vector2, angle: float) -> void:
	var bullet := bullet_scene.instantiate()
	_projectiles.add_child(bullet)
	bullet.global_position = global_position + offset
	bullet.rotation = angle
	bullet.speed = BULLET_SPEED
