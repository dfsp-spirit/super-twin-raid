extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")
const DESPAWN_X := 400.0
const DESPAWN_Y := -340.0


func _ready() -> void:
	super()
	add_to_group("silo_missiles")


func _physics_process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		modulate = Color(2.5, 2.5, 2.5) if _flash > 0.0 else Color.WHITE
	position += Vector2.RIGHT.rotated(rotation) * speed * delta
	# Stay anchored above the silo while rising in world space.
	position.x -= Config.SCROLL_SPEED * delta
	if absf(position.x) > DESPAWN_X or position.y < DESPAWN_Y:
		queue_free()
		return
	if _spent:
		return
	for body in get_overlapping_bodies():
		if body.has_method("hit"):
			body.hit()
