extends Node2D

@export var enemy_heli_scene: PackedScene
@export var turret_scene: PackedScene
@export var missile_turret_scene: PackedScene
@export var power_shot_scene: PackedScene
@export var shield_scene: PackedScene
@export var heli_interval := 2.0
@export var turret_interval := 3.0
@export var missile_turret_interval := 5.0
@export var pickup_interval := 8.0
@export var max_pickups := 2
@export var shield_interval := 12.0
@export var max_shields := 2
@export var max_helis := 3
@export var max_turrets := 2
@export var max_missile_turrets := 2
@export var spawn_x := 350.0
@export var heli_min_y := -160.0
@export var heli_max_y := 50.0
@export var turret_y := 108.0
@export var jeep_pickup_y := 100.0
@export var heli_pickup_y := -40.0

@onready var _enemies: Node2D = $"../Enemies"
@onready var _heli: Node2D = $"../Heli"

var _heli_timer := 1.0
var _turret_timer := 2.5
var _missile_turret_timer := 5.0
var _pickup_timer := 4.0
var _next_pickup_for_heli := false
var _shield_timer := 6.0
var _next_shield_for_heli := false


func _physics_process(delta: float) -> void:
	_heli_timer -= delta
	if _heli_timer <= 0.0:
		_heli_timer = heli_interval
		if _count_in_group("enemy_heli") < max_helis:
			_spawn_heli()

	_turret_timer -= delta
	if _turret_timer <= 0.0:
		_turret_timer = turret_interval
		if _count_in_group("enemy_turret") < max_turrets:
			_spawn_turret()

	_missile_turret_timer -= delta
	if _missile_turret_timer <= 0.0:
		_missile_turret_timer = missile_turret_interval
		if _count_in_group("enemy_missile_turret") < max_missile_turrets:
			_spawn_missile_turret()

	_pickup_timer -= delta
	if _pickup_timer <= 0.0:
		_pickup_timer = pickup_interval
		if _count_in_group("pickups") < max_pickups:
			_spawn_pickup()

	_shield_timer -= delta
	if _shield_timer <= 0.0:
		_shield_timer = shield_interval
		if _count_in_group("shield_pickups") < max_shields:
			_spawn_shield()


func _spawn_heli() -> void:
	var enemy := enemy_heli_scene.instantiate()
	enemy.position = Vector2(
		spawn_x,
		clampf(_heli.position.y + randf_range(-20.0, 20.0), heli_min_y, heli_max_y)
	)
	_enemies.add_child(enemy)


func _spawn_turret() -> void:
	var enemy := turret_scene.instantiate()
	enemy.position = Vector2(spawn_x, turret_y)
	_enemies.add_child(enemy)


func _spawn_missile_turret() -> void:
	var enemy := missile_turret_scene.instantiate()
	enemy.position = Vector2(spawn_x, turret_y)
	_enemies.add_child(enemy)


func _spawn_pickup() -> void:
	var pickup := power_shot_scene.instantiate()
	pickup.for_heli = _next_pickup_for_heli
	_next_pickup_for_heli = not _next_pickup_for_heli
	pickup.position = Vector2(spawn_x, heli_pickup_y if pickup.for_heli else jeep_pickup_y)
	_enemies.add_child(pickup)


func _spawn_shield() -> void:
	var shield := shield_scene.instantiate()
	shield.for_heli = _next_shield_for_heli
	_next_shield_for_heli = not _next_shield_for_heli
	shield.position = Vector2(spawn_x, heli_pickup_y if shield.for_heli else jeep_pickup_y)
	_enemies.add_child(shield)


func _count_in_group(group: String) -> int:
	return get_tree().get_nodes_in_group(group).size()
