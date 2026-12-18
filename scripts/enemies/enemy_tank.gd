extends "res://scripts/enemies/enemy_base.gd"

## Ground tank that stays fixed to the world, aims its turret at a player and
## fires either indestructible unguided missiles or destructible homing ones,
## alternating between the jeep and the helicopter.

const Config := preload("res://scripts/game_config.gd")
const HALF_WIDTH := 28.0

@export var missile_scene: PackedScene
@export var guided := false
@export var fire_interval := 1.8
@export var first_delay := 0.7
@export var missile_speed := 170.0
@export var min_target_distance_x := 90.0

@onready var _pivot: Node2D = $TurretPivot
@onready var _muzzle: Marker2D = $TurretPivot/Muzzle

var _projectiles: Node2D
var _screen_half_width := 320.0
var _entered := false
var _fire_timer := 0.0
var _target_toggle := true
var _target: Node2D


func _ready() -> void:
	speed = -Config.SCROLL_SPEED
	super()
	add_to_group("attack_tank")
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
	if not _entered:
		if position.x <= _screen_half_width - HALF_WIDTH:
			_entered = true
			_fire_timer = first_delay
			_target = _pick_target()
		return
	if position.x < -_screen_half_width:
		return
	if target_invalid():
		_target = _pick_target()
	if _target != null:
		var dir := _pivot.global_position.direction_to(_target.global_position)
		# Barrel polygon points left, so left-side angle = direction angle - PI.
		_pivot.rotation = dir.angle() - PI
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()
		_target = _pick_target()


func target_invalid() -> bool:
	return _target == null or not is_instance_valid(_target) or not _target.is_alive()


func _fire() -> void:
	if missile_scene == null or target_invalid():
		return
	var muzzle_pos := _muzzle.global_position
	if absf(_target.global_position.x - muzzle_pos.x) < min_target_distance_x:
		return
	var dir := muzzle_pos.direction_to(_target.global_position)
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = muzzle_pos
	missile.rotation = dir.angle()
	missile.speed = missile_speed
	if guided:
		missile.target = _target
	Sfx.play("homing_missile_launch" if guided else "enemy_missile_launch", -2.0, 0.08)


func _pick_target() -> Node2D:
	var heli := _player_in_group("player_heli")
	var jeep := _player_in_group("player_jeep")
	_target_toggle = not _target_toggle
	if heli != null and jeep != null:
		return heli if _target_toggle else jeep
	if heli != null:
		return heli
	return jeep


func _player_in_group(group_name: String) -> Node2D:
	for player in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.is_alive():
			return player
	return null
