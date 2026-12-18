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

const SPAWN_X := 350.0
const TURRET_Y := 108.0
const JEEP_PICKUP_Y := 100.0
const HELI_PICKUP_Y := -40.0
const BOSS_COMPLETION_DELAY := 1.5
const LEVEL2_LENGTH := 82.0

@onready var _enemies: Node2D = $"../Enemies"

var _events: Array[Dictionary] = []
var _next_event := 0
var _elapsed := 0.0
var _boss_spawned := false
var _done := false
var _completion_timer := -1.0


## Called by Main once before physics starts. Level numbers are 0-based.
func setup(level_number: int) -> void:
	if level_number <= 0:
		_build_level1_timeline()
	else:
		_build_level2_timeline()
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


## Randomized wave order and enemy positions, with fixed pickup placements.
func _build_level2_timeline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var t := 3.0
	while t < LEVEL2_LENGTH - 3.0:
		match rng.randi_range(0, 2):
			0:
				var count := rng.randi_range(4, 6)
				var y := rng.randf_range(-130.0, 15.0)
				var spacing_x := rng.randf_range(48.0, 58.0)
				var spacing_y := rng.randf_range(-12.0, 12.0)
				var speed := rng.randf_range(-320.0, -270.0)
				_add(t, _spawn_heli_squad.bind(count, y, spacing_x, spacing_y, speed))
			1:
				var count := rng.randi_range(1, 3)
				var spacing := rng.randf_range(70.0, 100.0)
				_add(t, _spawn_turrets.bind(count, spacing))
			_:
				var count := rng.randi_range(1, 2)
				var spacing := rng.randf_range(90.0, 130.0)
				_add(t, _spawn_missile_turrets.bind(count, spacing))
		t += rng.randf_range(3.5, 6.0)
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
	_add(LEVEL2_LENGTH, _spawn_boss)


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
	var boss := boss_scene.instantiate()
	boss.position = Vector2(SPAWN_X + 120.0, -40.0)
	_enemies.add_child(boss)
