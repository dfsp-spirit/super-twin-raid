extends Node2D

const Config := preload("res://scripts/game_config.gd")
const OFFSCREEN_X := -360.0
const HALF_WIDTH := 24.0

## Ground pit that periodically launches big, slow, destructible missiles
## straight up. Driving over the pit itself is harmless; only the emerging
## missiles are dangerous.

@export var missile_scene: PackedScene
@export var entry_wait := 1.2
@export var fire_interval := 2.2
@export var missile_speed := 180.0
@export var muzzle_offset := Vector2(0, -2)

var _projectiles: Node2D
var _screen_half_width := 320.0
var _entered := false
var _fire_timer := 0.0


func _ready() -> void:
	_screen_half_width = float(
		ProjectSettings.get_setting("display/window/size/viewport_width", 640)
	) * 0.5
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	position.x -= Config.SCROLL_SPEED * delta
	if position.x < OFFSCREEN_X:
		queue_free()
		return
	if not _entered:
		if position.x <= _screen_half_width - HALF_WIDTH:
			_entered = true
			_fire_timer = entry_wait
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()


func _fire() -> void:
	if missile_scene == null:
		return
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = to_global(muzzle_offset)
	missile.rotation = -PI / 2.0
	missile.speed = missile_speed
	Sfx.play("enemy_missile_launch", -4.0, 0.1)
