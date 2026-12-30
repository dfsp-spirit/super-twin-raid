extends Area2D

## Shootable parachute of the crash tank. One hit cuts it, making the tank
## drop faster; the tank itself can still be damaged normally.

var _cut := false


func take_hit(_damage: float = 1.0, _source: Node = null) -> void:
	if _cut:
		return
	_cut = true
	collision_layer = 0
	visible = false
	var tank := get_parent()
	if tank.has_method("cut_parachute"):
		tank.cut_parachute()
