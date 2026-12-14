extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")


func _ready() -> void:
	# Ground-fixed: drifts left at scroll speed, as if bolted to the world.
	speed = -Config.SCROLL_SPEED
	super()
	add_to_group("enemy_turret")
