extends Area2D

const Config := preload("res://scripts/game_config.gd")

var speed := 900.0
var source: Node = null

var _spent := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position += Vector2.RIGHT.rotated(rotation) * speed * delta
	if absf(position.x) > 400.0 or position.y < -260.0 or position.y >= Config.GROUND_Y:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _spent:
		return
	_spent = true
	if area.has_method("take_hit"):
		area.take_hit(Settings.scale_player_damage(1.0), source)
	queue_free()
