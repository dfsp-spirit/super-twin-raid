extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")
const HALF_WIDTH := 24.0

@export var missile_scene: PackedScene
@export var entry_wait := 0.8
@export var fire_interval := 2.0
@export var missile_speed := 170.0

@onready var _muzzle: Marker2D = $Muzzle

var _projectiles: Node2D
var _screen_half_width := 320.0
var _entered_screen := false
var _fire_timer := 0.0


func _ready() -> void:
	# Ground-fixed: drifts left at scroll speed, as if bolted to the world.
	speed = -Config.SCROLL_SPEED
	super()
	add_to_group("enemy_turret")
	_screen_half_width = float(
		ProjectSettings.get_setting("display/window/size/viewport_width", 640)
	) * 0.5
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent or is_queued_for_deletion():
		return
	if not _entered_screen:
		if position.x <= _screen_half_width - HALF_WIDTH:
			_entered_screen = true
			_fire_timer = entry_wait
		return
	if position.x < -_screen_half_width:
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()


## Blindly fires an indestructible shell straight left along the ground,
## regardless of where the players currently are.
func _fire() -> void:
	if missile_scene == null:
		return
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = _muzzle.global_position
	missile.rotation = PI
	missile.speed = missile_speed
	Sfx.play("enemy_missile_launch")
