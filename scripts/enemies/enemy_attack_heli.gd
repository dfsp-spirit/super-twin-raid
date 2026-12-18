extends "res://scripts/enemies/enemy_base.gd"

## Slower attack helicopter that periodically fires at both players, either
## indestructible unguided missiles or destructible homing missiles.

const HALF_WIDTH := 52.0

@export var missile_scene: PackedScene
@export var guided := false
@export var fire_interval := 1.7
@export var first_delay := 0.8
@export var missile_speed := 170.0
@export var min_target_distance_x := 90.0

@onready var _rotor: Polygon2D = $Visual/Rotor

var _projectiles: Node2D
var _screen_half_width := 320.0
var _entered := false
var _fire_timer := 0.0
var _target_toggle := true
var _rotor_t := 0.0


func _ready() -> void:
	super()
	add_to_group("attack_heli")
	_screen_half_width = float(
		ProjectSettings.get_setting("display/window/size/viewport_width", 640)
	) * 0.5
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent:
		return
	_rotor_t += delta
	_rotor.scale.x = maxf(absf(cos(_rotor_t * 20.0)), 0.25)
	if not _entered:
		if position.x <= _screen_half_width - HALF_WIDTH:
			_entered = true
			_fire_timer = first_delay
		return
	if position.x < -_screen_half_width:
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()


func _fire() -> void:
	if missile_scene == null:
		return
	var target := _pick_target()
	if target == null:
		return
	var muzzle_pos := global_position + Vector2(-40.0, 2.0)
	if absf(target.global_position.x - muzzle_pos.x) < min_target_distance_x:
		return
	var dir := muzzle_pos.direction_to(target.global_position)
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = muzzle_pos
	missile.rotation = dir.angle()
	missile.speed = missile_speed
	if guided:
		missile.target = target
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
