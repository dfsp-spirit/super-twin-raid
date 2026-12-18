extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")
const HALF_WIDTH := 24.0
const ENTRY_WAIT := 2.0
const FIRE_INTERVAL := 2.0

@export var homing_missile_scene: PackedScene

@onready var _muzzle: Marker2D = $Muzzle

var _projectiles: Node2D
var _screen_half_width := 320.0
var _entered_screen := false
var _fire_timer := 0.0


func _ready() -> void:
	# Ground-fixed: drifts left at scroll speed, as if bolted to the world.
	speed = -Config.SCROLL_SPEED
	super()
	add_to_group("enemy_missile_turret")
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
			_fire_timer = ENTRY_WAIT
		return
	if position.x < -_screen_half_width:
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_INTERVAL
		_fire()


func _fire() -> void:
	if homing_missile_scene == null:
		return
	var target := _pick_target()
	if target == null:
		return
	var missile := homing_missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = _muzzle.global_position
	missile.rotation = -PI / 2.0
	missile.target = target
	Sfx.play("homing_missile_launch")


## Prefers the helicopter whenever one is present; falls back to the jeep.
func _pick_target() -> Node2D:
	var heli := _player_in_group("player_heli")
	if heli != null:
		return heli
	return _player_in_group("player_jeep")


func _player_in_group(group_name: String) -> Node2D:
	for player in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.is_alive():
			return player
	return null
