extends Node2D

@export var enemy_heli_scene: PackedScene
@export var turret_scene: PackedScene
@export var heli_interval := 2.0
@export var turret_interval := 3.0
@export var max_helis := 3
@export var max_turrets := 2
@export var spawn_x := 350.0
@export var heli_min_y := -160.0
@export var heli_max_y := 50.0
@export var turret_y := 108.0

@onready var _enemies: Node2D = $"../Enemies"
@onready var _heli: Node2D = $"../Heli"

var _heli_timer := 1.0
var _turret_timer := 2.5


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


func _count_in_group(group: String) -> int:
	return get_tree().get_nodes_in_group(group).size()
