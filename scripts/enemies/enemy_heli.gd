extends "res://scripts/enemies/enemy_base.gd"


func _ready() -> void:
	super()
	add_to_group("enemy_heli")
