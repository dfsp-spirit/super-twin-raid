extends "res://scripts/enemies/enemy_base.gd"

## Large Heli Boss: enters from the right, hovers near the left side while
## slowly weaving up/down and left/right, and alternates bursts of
## indestructible unguided missiles and destructible homing missiles.

@export var missile_scene: PackedScene
@export var homing_scene: PackedScene
@export var hover_x := 150.0
@export var hover_y_center := -40.0
@export var hover_y_amplitude := 70.0
@export var hover_x_amplitude := 30.0
@export var idle_time := 1.2
@export var burst_interval := 0.18
@export var unguided_per_burst := 4
@export var guided_per_burst := 3
@export var unguided_speed := 170.0
@export var guided_speed := 130.0
@export var min_target_distance_x := 90.0

@onready var _rotor: Polygon2D = $Rotor

var _projectiles: Node2D
var _entered := false
var _motion_t := 0.0
var _rotor_t := 0.0
var _attacking := false
var _guided_phase := false
var _burst_left := 0
var _burst_timer := 0.0
var _attack_timer := 1.0
var _target_toggle := true


func _ready() -> void:
	speed = -220.0
	super()
	add_to_group("boss")
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent:
		return
	if not _entered:
		if position.x <= hover_x:
			_entered = true
			speed = 0.0
			_motion_t = 0.0
		return
	_motion_t += delta
	position.x = hover_x + sin(_motion_t * 0.8) * hover_x_amplitude
	position.y = hover_y_center + sin(_motion_t * 0.6) * hover_y_amplitude
	_rotor_t += delta
	_rotor.scale.x = maxf(absf(cos(_rotor_t * 20.0)), 0.25)
	_update_attack(delta)


func _update_attack(delta: float) -> void:
	if not _attacking:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_attacking = true
			_guided_phase = not _guided_phase
			_burst_left = guided_per_burst if _guided_phase else unguided_per_burst
			_burst_timer = 0.0
		return
	_burst_timer -= delta
	if _burst_timer > 0.0:
		return
	_burst_timer = burst_interval
	_fire_one(_guided_phase)
	_burst_left -= 1
	if _burst_left <= 0:
		_attacking = false
		_attack_timer = idle_time


func _fire_one(guided: bool) -> void:
	var target := _pick_target()
	if target == null:
		return
	var muzzle := global_position + Vector2(-30.0, 26.0 if _target_toggle else -26.0)
	if absf(target.global_position.x - muzzle.x) < min_target_distance_x:
		return
	if guided:
		if homing_scene == null:
			return
		var homing := homing_scene.instantiate()
		_projectiles.add_child(homing)
		homing.global_position = muzzle
		homing.rotation = muzzle.direction_to(target.global_position).angle()
		homing.speed = guided_speed
		homing.target = target
		Sfx.play("homing_missile_launch")
	else:
		if missile_scene == null:
			return
		var missile := missile_scene.instantiate()
		_projectiles.add_child(missile)
		missile.global_position = muzzle
		missile.rotation = muzzle.direction_to(target.global_position).angle()
		missile.speed = unguided_speed
		Sfx.play("enemy_missile_launch")


## Alternates between living players so each burst threatens both.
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
