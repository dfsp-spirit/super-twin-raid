extends "res://scripts/enemies/enemy_base.gd"

## Slow, dangerous heli that periodically fires 8 indestructible rockets all
## at once in 8 evenly spaced directions.

const HALF_WIDTH := 48.0

@export var rocket_scene: PackedScene
@export var fire_interval := 2.2
@export var first_delay := 1.0
@export var rocket_speed := 150.0

@onready var _rotor: Polygon2D = $Visual/Rotor

var _projectiles: Node2D
var _screen_half_width := 320.0
var _entered := false
var _fire_timer := 0.0
var _rotor_t := 0.0


func _ready() -> void:
	super()
	add_to_group("spinner")
	_screen_half_width = float(
		ProjectSettings.get_setting("display/window/size/viewport_width", 640)
	) * 0.5
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent:
		return
	_rotor_t += delta
	_rotor.scale.x = maxf(absf(cos(_rotor_t * 16.0)), 0.25)
	if not _entered:
		if position.x <= _screen_half_width - HALF_WIDTH:
			_entered = true
			_fire_timer = first_delay
		return
	if position.x < -_screen_half_width:
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()


func _fire() -> void:
	if rocket_scene == null:
		return
	for i in 8:
		var rocket := rocket_scene.instantiate()
		_projectiles.add_child(rocket)
		rocket.global_position = global_position
		rocket.rotation = i * PI / 4.0
		rocket.speed = rocket_speed
	Sfx.play("enemy_missile_launch", -3.0, 0.08)
