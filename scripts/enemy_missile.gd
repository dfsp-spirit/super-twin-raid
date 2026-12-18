extends Area2D

const Config := preload("res://scripts/game_config.gd")
const OFFSCREEN_X := 400.0
const OFFSCREEN_Y := 260.0

var speed := 150.0
var spawn_msec := 0
var _spent := false


func _ready() -> void:
	spawn_msec = Time.get_ticks_msec()
	add_to_group("enemy_missiles")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += Vector2.RIGHT.rotated(rotation) * speed * delta
	if absf(position.x) > OFFSCREEN_X or position.y < -OFFSCREEN_Y or position.y >= Config.GROUND_Y:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _spent:
		return
	_spent = true
	if body.has_method("hit"):
		body.hit()
	queue_free()
