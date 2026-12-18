extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")

## Minimum turning radius in pixels. Together with `speed` this sets the max
## turn rate (speed / turn_radius), so close targets are circled instead of hit.
@export var turn_radius := 60.0
const DESPAWN_X := 420.0
const DESPAWN_Y := 300.0

var target: Node2D


func _ready() -> void:
	super()
	add_to_group("homing_missiles")


func _on_body_entered(body: Node) -> void:
	if body.has_method("hit"):
		body.hit()
	_die()


func _physics_process(delta: float) -> void:
	_steer(delta)
	position += Vector2.RIGHT.rotated(rotation) * speed * delta
	if position.y >= Config.GROUND_Y:
		_die()
		return
	if absf(position.x) > DESPAWN_X or position.y < -DESPAWN_Y:
		queue_free()


func _steer(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree() or not target.is_alive():
		target = null
		return
	var to_target := target.global_position - global_position
	if to_target.length_squared() < 1.0:
		return
	var max_turn := speed * delta / turn_radius
	var diff := wrapf(to_target.angle() - rotation, -PI, PI)
	rotation += clampf(diff, -max_turn, max_turn)
