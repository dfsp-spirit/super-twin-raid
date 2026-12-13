extends CharacterBody2D

const SPEED := 260.0
const ACCELERATION := 2000.0
const FRICTION := 2400.0
const GRAVITY := 1500.0
const JUMP_VELOCITY := -560.0
const AIM_SPEED_DEG := 130.0
const FIRE_COOLDOWN := 0.12
const BULLET_SPEED := 900.0
const MIN_X := -290.0
const MAX_X := 290.0

@export var bullet_scene: PackedScene

@onready var _turret: Node2D = $TurretPivot
@onready var _muzzle: Marker2D = $TurretPivot/MuzzleMarker
@onready var _projectiles: Node2D = get_parent().get_node("Projectiles")

var _fire_timer := 0.0
var _autofire := false


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("jeep_left", "jeep_right")
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * SPEED, ACCELERATION * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	if Input.is_action_just_pressed("jeep_jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	move_and_slide()
	position.x = clampf(position.x, MIN_X, MAX_X)

	# -1 = aim up, +1 = aim down, 0 = keep current angle
	var aim := Input.get_axis("jeep_aim_up", "jeep_aim_down")
	if aim != 0.0:
		_turret.rotation = clampf(
			_turret.rotation + aim * deg_to_rad(AIM_SPEED_DEG) * delta,
			deg_to_rad(-90.0), 0.0
		)

	if Input.is_action_just_pressed("jeep_autofire"):
		_autofire = not _autofire

	_fire_timer -= delta
	if (Input.is_action_pressed("jeep_fire") or _autofire) and _fire_timer <= 0.0:
		_fire_timer = FIRE_COOLDOWN
		_shoot()


func _shoot() -> void:
	var bullet := bullet_scene.instantiate()
	_projectiles.add_child(bullet)
	bullet.global_position = _muzzle.global_position
	bullet.rotation = _turret.global_rotation
	bullet.speed = BULLET_SPEED
