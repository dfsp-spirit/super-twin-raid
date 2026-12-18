extends Area2D

const Config := preload("res://scripts/game_config.gd")
const OFFSCREEN_X := -360.0

## True for the airborne pickup meant for the helicopter, false for ground pickup for jeep.
@export var for_heli := false


func _ready() -> void:
	collision_mask = 4 if for_heli else 2
	add_to_group("pickups")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position.x -= Config.SCROLL_SPEED * delta
	if position.x < OFFSCREEN_X:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if not body.has_method("grant_power_shot"):
		return
	if body.has_power_shot:
		body.add_score(Config.POWER_SHOT_BONUS)
		Sfx.play("power_shot_pickup")
	else:
		body.grant_power_shot()
	queue_free()
