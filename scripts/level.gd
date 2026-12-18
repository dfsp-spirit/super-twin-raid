extends Node2D

signal level_completed

## Hand-built prototype level: a fixed timeline of waves keyed to elapsed time
## (the world scrolls at constant speed, so time maps directly to distance).
## Waves are squads of identical enemies entering from off-screen right.

@export var heli_scene: PackedScene
@export var turret_scene: PackedScene
@export var missile_turret_scene: PackedScene
@export var power_shot_scene: PackedScene
@export var shield_scene: PackedScene
@export var extra_life_scene: PackedScene
@export var boss_scene: PackedScene
@export var tank_boss_scene: PackedScene
@export var strafer_scene: PackedScene
@export var ground_mine_scene: PackedScene
@export var ground_mine_hard_scene: PackedScene
@export var air_mine_scene: PackedScene
@export var air_mine_hard_scene: PackedScene
@export var crash_tank_scene: PackedScene
@export var missile_silo_scene: PackedScene
@export var charged_battery_scene: PackedScene
@export var flak_turret_scene: PackedScene
@export var attack_heli_unguided_scene: PackedScene
@export var attack_heli_guided_scene: PackedScene
@export var tank_unguided_scene: PackedScene
@export var tank_guided_scene: PackedScene
@export var spinner_scene: PackedScene
@export var attack_jet_scene: PackedScene
@export var snake_heli_scene: PackedScene

const SPAWN_X := 350.0
const TURRET_Y := 108.0
const JEEP_PICKUP_Y := 100.0
const HELI_PICKUP_Y := -40.0
const GROUND_MINE_Y := 112.0
const STRAFER_Y := 36.0
const CRASH_TANK_SPAWN_X := 660.0
const CRASH_TANK_SPAWN_Y := -170.0
const TANK_BOSS_Y := 99.0
const BOSS_COMPLETION_DELAY := 1.5
const LEVEL2_LENGTH := 82.0
const LEVEL3_LENGTH := 90.0

@onready var _enemies: Node2D = $"../Enemies"

var _events: Array[Dictionary] = []
var _level_number := 0
var _next_event := 0
var _elapsed := 0.0
var _boss_spawned := false
var _done := false
var _completion_timer := -1.0


## Called by Main once before physics starts. Level numbers are 0-based.
func setup(level_number: int) -> void:
	_level_number = level_number
	if level_number <= 0:
		_build_level1_timeline()
	elif level_number == 1:
		_build_level2_timeline()
	else:
		_build_level3_timeline()
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["t"]) < float(b["t"])
	)


func _build_level1_timeline() -> void:
	_add(2.5, _spawn_turrets.bind(1))
	_add(6.0, _spawn_heli_squad.bind(4, -110.0, 55.0, 12.0))
	_add(11.0, _spawn_power_shot.bind(false))
	_add(13.0, _spawn_turrets.bind(2, 80.0))
	_add(18.0, _spawn_heli_squad.bind(5, -30.0, 50.0, 0.0))
	_add(24.0, _spawn_missile_turrets.bind(1))
	_add(27.0, _spawn_shield.bind(true))
	_add(30.0, _spawn_heli_squad.bind(5, 20.0, 50.0, -14.0))
	_add(36.0, _spawn_turrets.bind(3, 70.0))
	_add(40.0, _spawn_power_shot.bind(true))
	_add(44.0, _spawn_missile_turrets.bind(2, 100.0))
	_add(48.0, _spawn_heli_squad.bind(6, -120.0, 48.0, 10.0, -320.0))
	_add(51.0, _spawn_extra_life.bind(false))
	_add(52.0, _spawn_extra_life.bind(true))
	_add(54.0, _spawn_shield.bind(false))
	_add(58.0, _spawn_turrets.bind(2, 90.0))
	_add(61.0, _spawn_missile_turrets.bind(1))
	_add(66.0, _spawn_heli_squad.bind(5, -70.0, 52.0, 8.0))
	_add(70.0, _spawn_power_shot.bind(false))
	_add(72.0, _spawn_power_shot.bind(true))
	_add(74.0, _spawn_shield.bind(false))
	_add(76.0, _spawn_shield.bind(true))
	_add(82.0, _spawn_boss)
	_add(10.0, _spawn_ground_mines.bind(1, false))
	_add(20.0, _spawn_ground_mines.bind(2, false, 90.0))
	_add(26.0, _spawn_air_mines.bind(2, false, -50.0))
	_add(33.0, _spawn_strafer)
	_add(46.0, _spawn_ground_mines.bind(1, true))
	_add(52.0, _spawn_crash_tank_squad.bind(2))
	_add(63.0, _spawn_strafer)
	_add(69.0, _spawn_air_mines.bind(1, true, -100.0))
	_add(73.0, _spawn_ground_mines.bind(2, true, 80.0))
	_add(15.0, _spawn_flak_turret)
	_add(29.0, _spawn_charged_battery)
	_add(38.0, _spawn_missile_silo)
	_add(49.0, _spawn_flak_turret)
	_add(60.0, _spawn_charged_battery)
	_add(68.0, _spawn_missile_silo)
	_add(23.0, _spawn_air_squad.bind(attack_heli_unguided_scene, 2, -100.0, 90.0))
	_add(35.0, _spawn_ground_squad.bind(tank_unguided_scene, 1, 120.0))
	_add(42.0, _spawn_spinner)
	_add(55.0, _spawn_air_squad.bind(attack_heli_guided_scene, 2, -30.0, 90.0))
	_add(64.0, _spawn_ground_squad.bind(tank_guided_scene, 1, 120.0))
	_add(71.0, _spawn_spinner)


## Randomized wave order and enemy positions, with fixed pickup placements.
func _build_level2_timeline() -> void:
	_build_random_timeline(LEVEL2_LENGTH, 3.5, 6.0, false)


func _build_level3_timeline() -> void:
	_build_random_timeline(LEVEL3_LENGTH, 3.0, 5.0, true)
	_add(40.0, _spawn_snake_heli)


func _build_random_timeline(
	length: float, interval_min: float, interval_max: float, harder: bool
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var min_count := 5 if harder else 4
	var max_count := 7 if harder else 6
	var max_ground := 3 if harder else 2
	var max_air := 3 if harder else 2
	var t := 3.0
	var max_branch := 11 if harder else 10
	while t < length - 3.0:
		match rng.randi_range(0, max_branch):
			0:
				var count := rng.randi_range(min_count, max_count)
				var y := rng.randf_range(-130.0, 15.0)
				var spacing_x := rng.randf_range(48.0, 58.0)
				var spacing_y := rng.randf_range(-12.0, 12.0)
				var speed := rng.randf_range(-320.0, -270.0)
				_add(t, _spawn_heli_squad.bind(count, y, spacing_x, spacing_y, speed))
			1:
				var count := rng.randi_range(1, max_ground)
				var spacing := rng.randf_range(70.0, 100.0)
				_add(t, _spawn_turrets.bind(count, spacing))
			2:
				var count := rng.randi_range(1, max_air)
				var spacing := rng.randf_range(90.0, 130.0)
				_add(t, _spawn_missile_turrets.bind(count, spacing))
			3:
				_add(t, _spawn_strafer)
			4:
				var count := rng.randi_range(1, max_ground)
				var hard := rng.randf() < 0.4
				_add(t, _spawn_ground_mines.bind(count, hard, rng.randf_range(70.0, 110.0)))
				if rng.randf() < 0.4:
					_add(t + 0.1, _spawn_air_mines.bind(1, rng.randf() < 0.5, rng.randf_range(-120.0, -50.0)))
			5:
				var count := rng.randi_range(1, 2)
				_add(t, _spawn_crash_tank_squad.bind(count))
			6:
				_add(t, _spawn_charged_battery)
			7:
				_add(t, _spawn_flak_turret)
			8:
				var scene: PackedScene = attack_heli_guided_scene if rng.randf() < 0.5 else attack_heli_unguided_scene
				_add(t, _spawn_air_squad.bind(scene, rng.randi_range(1, max_air), rng.randf_range(-110.0, 0.0), 90.0))
			9:
				var scene: PackedScene = tank_guided_scene if rng.randf() < 0.5 else tank_unguided_scene
				_add(t, _spawn_ground_squad.bind(scene, rng.randi_range(1, max_ground), 120.0))
			10:
				_add(t, _spawn_spinner)
			_:
				var count := rng.randi_range(4, 6)
				var y := rng.randf_range(-120.0, 10.0)
				_add(t, _spawn_air_squad.bind(attack_jet_scene, count, y, 58.0))
		t += rng.randf_range(interval_min, interval_max)
	_add(16.0, _spawn_missile_silo)
	_add(46.0, _spawn_missile_silo)
	_add(10.0, _spawn_power_shot.bind(false))
	_add(13.0, _spawn_shield.bind(true))
	_add(24.0, _spawn_extra_life.bind(false))
	_add(27.0, _spawn_power_shot.bind(true))
	_add(38.0, _spawn_shield.bind(false))
	_add(44.0, _spawn_extra_life.bind(true))
	_add(55.0, _spawn_power_shot.bind(false))
	_add(58.0, _spawn_shield.bind(true))
	_add(66.0, _spawn_power_shot.bind(true))
	_add(68.0, _spawn_shield.bind(false))
	_add(length, _spawn_boss)


func _add(at_sec: float, fn: Callable) -> void:
	_events.append({"t": at_sec, "fn": fn})


func _physics_process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	while _next_event < _events.size() and _elapsed >= float(_events[_next_event]["t"]):
		var fn: Callable = _events[_next_event]["fn"]
		fn.call()
		_next_event += 1
	if _boss_spawned and _completion_timer < 0.0 and get_tree().get_nodes_in_group("boss").is_empty():
		_completion_timer = BOSS_COMPLETION_DELAY
	if _completion_timer >= 0.0:
		_completion_timer -= delta
		if _completion_timer <= 0.0:
			_done = true
			level_completed.emit()


func _spawn_heli_squad(
	count: int, y: float, spacing_x := 55.0, spacing_y := 0.0, speed := -280.0
) -> void:
	for i in count:
		var enemy := heli_scene.instantiate()
		enemy.position = Vector2(SPAWN_X + i * spacing_x, y + i * spacing_y)
		enemy.speed = speed
		_enemies.add_child(enemy)


func _spawn_turrets(count: int, spacing := 90.0) -> void:
	for i in count:
		var enemy := turret_scene.instantiate()
		enemy.position = Vector2(SPAWN_X + i * spacing, TURRET_Y)
		_enemies.add_child(enemy)


func _spawn_missile_turrets(count: int, spacing := 100.0) -> void:
	for i in count:
		var enemy := missile_turret_scene.instantiate()
		enemy.position = Vector2(SPAWN_X + i * spacing, TURRET_Y)
		_enemies.add_child(enemy)


func _spawn_power_shot(for_heli: bool) -> void:
	var pickup := power_shot_scene.instantiate()
	pickup.for_heli = for_heli
	pickup.position = Vector2(SPAWN_X, HELI_PICKUP_Y if for_heli else JEEP_PICKUP_Y)
	_enemies.add_child(pickup)


func _spawn_shield(for_heli: bool) -> void:
	var shield := shield_scene.instantiate()
	shield.for_heli = for_heli
	shield.position = Vector2(SPAWN_X, HELI_PICKUP_Y if for_heli else JEEP_PICKUP_Y)
	_enemies.add_child(shield)


func _spawn_extra_life(for_heli: bool) -> void:
	var pickup := extra_life_scene.instantiate()
	pickup.for_heli = for_heli
	pickup.position = Vector2(SPAWN_X, HELI_PICKUP_Y if for_heli else JEEP_PICKUP_Y)
	_enemies.add_child(pickup)


func _spawn_boss() -> void:
	_boss_spawned = true
	var use_tank_boss := _level_number == 1
	var scene: PackedScene = tank_boss_scene if use_tank_boss else boss_scene
	var boss := scene.instantiate()
	if use_tank_boss:
		boss.position = Vector2(SPAWN_X + 120.0, TANK_BOSS_Y)
	else:
		boss.position = Vector2(SPAWN_X + 120.0, -40.0)
	_enemies.add_child(boss)


func _spawn_strafer() -> void:
	var enemy := strafer_scene.instantiate()
	enemy.position = Vector2(SPAWN_X, STRAFER_Y)
	_enemies.add_child(enemy)


func _spawn_ground_mines(count: int, indestructible: bool, spacing := 80.0) -> void:
	var scene: PackedScene = ground_mine_hard_scene if indestructible else ground_mine_scene
	for i in count:
		var mine := scene.instantiate()
		mine.position = Vector2(SPAWN_X + i * spacing, GROUND_MINE_Y)
		_enemies.add_child(mine)


func _spawn_air_mines(count: int, indestructible: bool, y := -60.0, spacing := 70.0) -> void:
	var scene: PackedScene = air_mine_hard_scene if indestructible else air_mine_scene
	for i in count:
		var mine := scene.instantiate()
		mine.position = Vector2(SPAWN_X + i * spacing, y)
		_enemies.add_child(mine)


func _spawn_crash_tank_squad(count: int) -> void:
	for i in count:
		var tank := crash_tank_scene.instantiate()
		tank.position = Vector2(CRASH_TANK_SPAWN_X + i * 70.0, CRASH_TANK_SPAWN_Y)
		_enemies.add_child(tank)


func _spawn_missile_silo() -> void:
	var silo := missile_silo_scene.instantiate()
	silo.position = Vector2(SPAWN_X, GROUND_MINE_Y)
	_enemies.add_child(silo)


func _spawn_charged_battery() -> void:
	var enemy := charged_battery_scene.instantiate()
	enemy.position = Vector2(SPAWN_X, TURRET_Y)
	_enemies.add_child(enemy)


func _spawn_flak_turret() -> void:
	var enemy := flak_turret_scene.instantiate()
	enemy.position = Vector2(SPAWN_X, TURRET_Y)
	_enemies.add_child(enemy)


func _spawn_air_squad(scene: PackedScene, count: int, y: float, spacing_x := 90.0) -> void:
	for i in count:
		var enemy := scene.instantiate()
		enemy.position = Vector2(SPAWN_X + i * spacing_x, y)
		_enemies.add_child(enemy)


func _spawn_ground_squad(scene: PackedScene, count: int, spacing := 120.0) -> void:
	for i in count:
		var enemy := scene.instantiate()
		enemy.position = Vector2(SPAWN_X + i * spacing, TURRET_Y)
		_enemies.add_child(enemy)


func _spawn_spinner() -> void:
	var enemy := spinner_scene.instantiate()
	enemy.position = Vector2(SPAWN_X, -60.0)
	_enemies.add_child(enemy)


func _spawn_snake_heli() -> void:
	var enemy := snake_heli_scene.instantiate()
	enemy.position = Vector2(SPAWN_X + 40.0, -60.0)
	_enemies.add_child(enemy)
