extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")

## Static mine/obstacle that drifts left with the world. Indestructible ones
## live on an unused collision layer so player bullets pass over them.
@export var indestructible := false


func _ready() -> void:
	speed = -Config.SCROLL_SPEED
	super()
	if indestructible:
		collision_layer = 256


func take_hit(damage: float, source: Node = null) -> void:
	if indestructible:
		return
	super.take_hit(damage, source)
