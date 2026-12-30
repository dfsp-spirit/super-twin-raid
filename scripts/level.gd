extends Node2D

signal level_completed

## Executes a LevelDefinition: spawns its scheduled waves in elapsed time
## (the world scrolls at constant speed, so time maps directly to distance)
## and completes it according to the definition's end condition.

const BOSS_COMPLETION_DELAY := 1.5

@onready var _enemies: Node2D = $"../Enemies"

var _definition: LevelDefinition
var _events: Array = []
var _next_event := 0
var _elapsed := 0.0
var _boss_spawned := false
var _done := false
var _completion_timer := -1.0


## Called by Main once before physics starts.
func setup(definition: LevelDefinition) -> void:
	_definition = definition
	_events = []
	_next_event = 0
	_elapsed = 0.0
	_boss_spawned = false
	_done = false
	_completion_timer = -1.0
	if not definition.random_waves.is_empty():
		_events.append_array(_build_random_events(definition))
	for event in definition.events:
		_events.append(event.duplicate(true))
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["time"]) < float(b["time"])
	)


func _build_random_events(definition: LevelDefinition) -> Array:
	var config: Dictionary = definition.random_waves
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var harder := bool(config.get("harder", false))
	var min_count := 5 if harder else 4
	var max_count := 7 if harder else 6
	var max_ground := 3 if harder else 2
	var max_air := 3 if harder else 2
	var max_branch := 11 if harder else 10
	var interval_min := float(config.get("interval_min", 3.5))
	var interval_max := float(config.get("interval_max", 6.0))
	var end_time := float(definition.length) - float(config.get("end_margin", 3.0))
	var t := float(config.get("start_time", 3.0))
	var events: Array = []
	while t < end_time:
		match rng.randi_range(0, max_branch):
			0:
				var count := rng.randi_range(min_count, max_count)
				var y := rng.randf_range(-130.0, 15.0)
				var spacing_x := rng.randf_range(48.0, 58.0)
				var spacing_y := rng.randf_range(-12.0, 12.0)
				var speed := rng.randf_range(-320.0, -270.0)
				events.append(_event(t, "enemy_heli", {
					"count": count,
					"y": y,
					"spacing_x": spacing_x,
					"spacing_y": spacing_y,
					"props": {"speed": speed},
				}))
			1:
				var count := rng.randi_range(1, max_ground)
				var spacing := rng.randf_range(70.0, 100.0)
				events.append(_event(t, "turret", {"count": count, "spacing_x": spacing}))
			2:
				var count := rng.randi_range(1, max_air)
				var spacing := rng.randf_range(90.0, 130.0)
				events.append(_event(t, "missile_turret", {"count": count, "spacing_x": spacing}))
			3:
				events.append(_event(t, "strafer"))
			4:
				var count := rng.randi_range(1, max_ground)
				var hard := rng.randf() < 0.4
				var spacing := rng.randf_range(70.0, 110.0)
				events.append(_event(t, "ground_mine_indestructible" if hard else "ground_mine", {
					"count": count,
					"spacing_x": spacing,
				}))
				if rng.randf() < 0.4:
					var air_hard := rng.randf() < 0.5
					var air_y := rng.randf_range(-120.0, -50.0)
					events.append(_event(t + 0.1, "air_mine_indestructible" if air_hard else "air_mine", {
						"count": 1,
						"y": air_y,
					}))
			5:
				var count := rng.randi_range(1, 2)
				events.append(_event(t, "crash_tank", {"count": count}))
			6:
				events.append(_event(t, "charged_battery"))
			7:
				events.append(_event(t, "flak_turret"))
			8:
				var guided := rng.randf() < 0.5
				var count := rng.randi_range(1, max_air)
				var y := rng.randf_range(-110.0, 0.0)
				events.append(_event(t, "attack_heli_guided" if guided else "attack_heli_unguided", {
					"count": count,
					"y": y,
					"spacing_x": 90.0,
				}))
			9:
				var guided := rng.randf() < 0.5
				var count := rng.randi_range(1, max_ground)
				events.append(_event(t, "tank_guided" if guided else "tank_unguided", {
					"count": count,
					"spacing_x": 120.0,
				}))
			10:
				events.append(_event(t, "spinner"))
			_:
				var count := rng.randi_range(4, 6)
				var y := rng.randf_range(-120.0, 10.0)
				events.append(_event(t, "attack_jet", {
					"count": count,
					"y": y,
					"spacing_x": 58.0,
				}))
		t += rng.randf_range(interval_min, interval_max)
	return events


func _event(at_sec: float, entity: String, options: Dictionary = {}) -> Dictionary:
	var result := {"time": at_sec, "entity": entity}
	result.merge(options, true)
	return result


func _physics_process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	while _next_event < _events.size() and _elapsed >= float(_events[_next_event]["time"]):
		_spawn_event(_events[_next_event])
		_next_event += 1
	if _definition.end_condition == LevelDefinition.EndCondition.DURATION:
		if _elapsed >= _definition.length:
			_finish_level()
		return
	if _boss_spawned and _completion_timer < 0.0 and get_tree().get_nodes_in_group("boss").is_empty():
		_completion_timer = BOSS_COMPLETION_DELAY
	if _completion_timer >= 0.0:
		_completion_timer -= delta
		if _completion_timer <= 0.0:
			_finish_level()


func _finish_level() -> void:
	if _done:
		return
	_done = true
	level_completed.emit()


func _spawn_event(event: Dictionary) -> void:
	var entity_id := str(event.get("entity", ""))
	var info: Dictionary = LevelEntityCatalog.info(entity_id)
	if info.is_empty():
		push_error("Unknown level entity: %s" % entity_id)
		return
	var scene: PackedScene = info["scene"]
	var count := int(event.get("count", 1))
	var base_x := float(event.get("x", info.get("x", 0.0)))
	var base_y := float(event.get("y", info.get("y", 0.0)))
	var spacing_x := float(event.get("spacing_x", info.get("spacing_x", 0.0)))
	var spacing_y := float(event.get("spacing_y", info.get("spacing_y", 0.0)))
	var props: Dictionary = event.get("props", {})
	if bool(info.get("boss", false)):
		_boss_spawned = true
	for i in count:
		var enemy := scene.instantiate()
		enemy.position = Vector2(base_x + i * spacing_x, base_y + i * spacing_y)
		for key in props:
			enemy.set(key, props[key])
		_enemies.add_child(enemy)
