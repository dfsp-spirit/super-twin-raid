extends Node2D

const DURATION := 0.28

var _time := 0.0


func _ready() -> void:
	add_to_group("effects")


func _process(delta: float) -> void:
	_time += delta
	var progress := _time / DURATION
	scale = Vector2.ONE * (0.6 + progress * 1.8)
	modulate = Color(1, 1, 1, 1.0 - progress)
	if _time >= DURATION:
		queue_free()
