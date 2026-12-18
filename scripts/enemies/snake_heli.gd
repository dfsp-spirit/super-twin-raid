extends "res://scripts/enemies/enemy_base.gd"

## Sub-boss Snake Heli: several parts fly in one by one and assemble in the
## air over a couple of seconds. It is already vulnerable during assembly.
## Once assembled it hovers and fires bursts of indestructible unguided
## missiles at both players. Its glowing belly weak spot takes double damage
## and is easy for the jeep to hit from below.

@export var missile_scene: PackedScene
@export var hold_x := 140.0
@export var hover_y_center := -60.0
@export var hover_y_amplitude := 26.0
@export var part_delay := 0.35
@export var part_travel_time := 0.6
@export var part_start_offset := Vector2(260.0, 0.0)
@export var idle_time := 1.6
@export var burst_interval := 0.14
@export var per_burst := 4
@export var missile_speed := 180.0
@export var min_target_distance_x := 80.0

@onready var _parts: Node2D = $Parts

var _projectiles: Node2D
var _part_finals: Array[Vector2] = []
var _part_starts: Array[Vector2] = []
var _assembly_t := 0.0
var _assembled := false
var _entered := false
var _hover_t := 0.0
var _attacking := false
var _burst_left := 0
var _burst_timer := 0.0
var _attack_timer := 1.0
var _target_toggle := true


func _ready() -> void:
	speed = -150.0
	super()
	add_to_group("sub_boss")
	add_to_group("snake_heli")
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")
	for i in _parts.get_child_count():
		var part := _parts.get_child(i) as Node2D
		_part_finals.append(part.position)
		_part_starts.append(part.position + part_start_offset + Vector2(i * 30.0, 0.0))
		part.position = _part_starts[i]


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent:
		return
	_update_parts(delta)
	if not _entered:
		if position.x <= hold_x:
			_entered = true
			speed = 0.0
		return
	_hover_t += delta
	position.y = hover_y_center + sin(_hover_t * 1.1) * hover_y_amplitude
	if not _assembled:
		return
	_update_attack(delta)


func _update_parts(delta: float) -> void:
	_assembly_t += delta
	var all_done := true
	for i in _parts.get_child_count():
		var part := _parts.get_child(i) as Node2D
		var start_time := i * part_delay
		var t := clampf((_assembly_t - start_time) / part_travel_time, 0.0, 1.0)
		var eased := t * t * (3.0 - 2.0 * t)
		part.position = _part_starts[i].lerp(_part_finals[i], eased)
		if t < 1.0:
			all_done = false
	if all_done and not _assembled:
		_assembled = true


func _update_attack(delta: float) -> void:
	if not _attacking:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_attacking = true
			_burst_left = per_burst
			_burst_timer = 0.0
		return
	_burst_timer -= delta
	if _burst_timer > 0.0:
		return
	_burst_timer = burst_interval
	_fire_one()
	_burst_left -= 1
	if _burst_left <= 0:
		_attacking = false
		_attack_timer = idle_time


func _fire_one() -> void:
	if missile_scene == null:
		return
	var target := _pick_target()
	if target == null:
		return
	var muzzle_pos := global_position + Vector2(-40.0, 12.0)
	if absf(target.global_position.x - muzzle_pos.x) < min_target_distance_x:
		return
	var dir := muzzle_pos.direction_to(target.global_position)
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = muzzle_pos
	missile.rotation = dir.angle()
	missile.speed = missile_speed
	Sfx.play("enemy_missile_launch", -2.0, 0.08)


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
