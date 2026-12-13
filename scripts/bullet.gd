extends Area2D

var speed := 900.0


func _physics_process(delta: float) -> void:
	position += Vector2.RIGHT.rotated(rotation) * speed * delta
	if absf(position.x) > 400.0 or absf(position.y) > 260.0:
		queue_free()
