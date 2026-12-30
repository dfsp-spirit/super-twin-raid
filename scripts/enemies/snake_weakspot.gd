extends Area2D

## Weak spot underneath the Snake Heli. Bullets hitting it deal double damage.


func take_hit(damage: float, source: Node = null) -> void:
	var parent := get_parent()
	if parent != null and parent.has_method("take_hit"):
		parent.take_hit(damage * 2, source)
