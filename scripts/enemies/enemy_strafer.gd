extends "res://scripts/enemies/enemy_base.gd"

## Flies low and silently across the screen. Near the middle of the screen it
## accelerates and starts spraying a stream of destructible missiles down-left
## at 45 degrees at the jeep until it leaves screen or is destroyed.

@export var missile_scene: PackedScene
@export var trigger_x := 0.0
@export var boost_speed := -380.0
@export var fire_interval := 0.14
@export var missile_speed := 230.0

@onready var _rotor: Polygon2D = $Visual/Rotor

var _projectiles: Node2D
var _attacking := false
var _fire_timer := 0.0
var _rotor_t := 0.0


func _ready() -> void:
	super()
	add_to_group("enemy_strafer")
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent:
		return
	_rotor_t += delta
	_rotor.scale.x = maxf(absf(cos(_rotor_t * 22.0)), 0.25)
	if not _attacking:
		if position.x <= trigger_x:
			_attacking = true
			speed = boost_speed
			_fire_timer = 0.0
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()


func _fire() -> void:
	if missile_scene == null:
		return
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = global_position + Vector2(-34.0, 10.0)
	missile.rotation = 3.0 * PI / 4.0
	missile.speed = missile_speed
	Sfx.play("enemy_missile_launch", -12.0, 0.12)
