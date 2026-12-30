class_name LevelCatalog
extends RefCounted

const LEVEL_IDS := ["green_hills", "yellow_desert", "seascape"]
const HELI_PICKUP_Y := -40.0
const JEEP_PICKUP_Y := 100.0

static var _levels: Dictionary = {}


static func has(level_id: String) -> bool:
	return LEVEL_IDS.has(level_id)


static func get_level(level_id: String) -> LevelDefinition:
	_ensure_loaded()
	return _levels.get(level_id)


static func list() -> Array[LevelDefinition]:
	_ensure_loaded()
	var result: Array[LevelDefinition] = []
	for level_id in LEVEL_IDS:
		result.append(_levels[level_id])
	return result


static func level_number(level_id: String) -> int:
	var index := LEVEL_IDS.find(level_id)
	return index + 1 if index >= 0 else 1


static func _ensure_loaded() -> void:
	if not _levels.is_empty():
		return
	_levels = {
		"green_hills": _make_green_hills(),
		"yellow_desert": _make_yellow_desert(),
		"seascape": _make_seascape(),
	}


static func _make_green_hills() -> LevelDefinition:
	var definition := LevelDefinition.new()
	definition.id = "green_hills"
	definition.display_name = "Green Hills"
	definition.background_segments = [
		{"id": "green_hills", "repeats": 8},
		{"id": "green_hills_dusk", "repeats": 8},
	]
	definition.ambient_layers = _cloud_layers()
	definition.length = 82.0
	definition.end_condition = LevelDefinition.EndCondition.BOSS_DEFEATED
	var events: Array[Dictionary] = []
	events.append(_ev(2.5, "turret", {"count": 1}))
	events.append(_heli_squad(6.0, 4, -110.0, 55.0, 12.0))
	events.append(_pickup(11.0, "power_shot", false))
	events.append(_ev(13.0, "turret", {"count": 2, "spacing_x": 80.0}))
	events.append(_heli_squad(18.0, 5, -30.0, 50.0, 0.0))
	events.append(_ev(24.0, "missile_turret", {"count": 1}))
	events.append(_pickup(27.0, "shield", true))
	events.append(_heli_squad(30.0, 5, 20.0, 50.0, -14.0))
	events.append(_ev(36.0, "turret", {"count": 3, "spacing_x": 70.0}))
	events.append(_pickup(40.0, "power_shot", true))
	events.append(_ev(44.0, "missile_turret", {"count": 2, "spacing_x": 100.0}))
	events.append(_heli_squad(48.0, 6, -120.0, 48.0, 10.0, -320.0))
	events.append(_pickup(51.0, "extra_life", false))
	events.append(_pickup(52.0, "extra_life", true))
	events.append(_pickup(54.0, "shield", false))
	events.append(_ev(58.0, "turret", {"count": 2, "spacing_x": 90.0}))
	events.append(_ev(61.0, "missile_turret", {"count": 1}))
	events.append(_heli_squad(66.0, 5, -70.0, 52.0, 8.0))
	events.append(_pickup(70.0, "power_shot", false))
	events.append(_pickup(72.0, "power_shot", true))
	events.append(_pickup(74.0, "shield", false))
	events.append(_pickup(76.0, "shield", true))
	events.append(_ev(82.0, "boss_large_heli"))
	events.append(_ev(10.0, "ground_mine", {"count": 1}))
	events.append(_ev(20.0, "ground_mine", {"count": 2, "spacing_x": 90.0}))
	events.append(_ev(26.0, "air_mine", {"count": 2, "y": -50.0}))
	events.append(_ev(33.0, "strafer"))
	events.append(_ev(46.0, "ground_mine_indestructible", {"count": 1}))
	events.append(_ev(52.0, "crash_tank", {"count": 2}))
	events.append(_ev(63.0, "strafer"))
	events.append(_ev(69.0, "air_mine_indestructible", {"count": 1, "y": -100.0}))
	events.append(_ev(73.0, "ground_mine_indestructible", {"count": 2}))
	events.append(_ev(15.0, "flak_turret"))
	events.append(_ev(29.0, "charged_battery"))
	events.append(_ev(38.0, "missile_silo"))
	events.append(_ev(49.0, "flak_turret"))
	events.append(_ev(60.0, "charged_battery"))
	events.append(_ev(68.0, "missile_silo"))
	events.append(_ev(23.0, "attack_heli_unguided", {"count": 2, "y": -100.0, "spacing_x": 90.0}))
	events.append(_ev(35.0, "tank_unguided", {"count": 1, "spacing_x": 120.0}))
	events.append(_ev(42.0, "spinner"))
	events.append(_ev(55.0, "attack_heli_guided", {"count": 2, "y": -30.0, "spacing_x": 90.0}))
	events.append(_ev(64.0, "tank_guided", {"count": 1, "spacing_x": 120.0}))
	events.append(_ev(71.0, "spinner"))
	definition.events = events
	return definition


static func _make_yellow_desert() -> LevelDefinition:
	var definition := LevelDefinition.new()
	definition.id = "yellow_desert"
	definition.display_name = "Yellow Desert"
	definition.background_segments = [
		{"id": "yellow_desert", "repeats": 16},
	]
	definition.ambient_layers = _cloud_layers()
	definition.length = 82.0
	definition.end_condition = LevelDefinition.EndCondition.BOSS_DEFEATED
	definition.random_waves = {
		"start_time": 3.0,
		"end_margin": 3.0,
		"interval_min": 3.5,
		"interval_max": 6.0,
		"harder": false,
	}
	definition.events = _random_level_fixed_events(82.0, "boss_large_tank")
	return definition


static func _make_seascape() -> LevelDefinition:
	var definition := LevelDefinition.new()
	definition.id = "seascape"
	definition.display_name = "Seascape"
	definition.background_segments = [
		{"id": "seascape", "repeats": 17},
	]
	definition.ambient_layers = _cloud_layers()
	definition.length = 90.0
	definition.end_condition = LevelDefinition.EndCondition.BOSS_DEFEATED
	definition.random_waves = {
		"start_time": 3.0,
		"end_margin": 3.0,
		"interval_min": 3.0,
		"interval_max": 5.0,
		"harder": true,
	}
	var events := _random_level_fixed_events(90.0, "boss_large_heli")
	events.append(_ev(40.0, "snake_heli"))
	definition.events = events
	return definition


static func _random_level_fixed_events(length: float, boss_id: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	events.append(_ev(16.0, "missile_silo"))
	events.append(_ev(46.0, "missile_silo"))
	events.append(_pickup(10.0, "power_shot", false))
	events.append(_pickup(13.0, "shield", true))
	events.append(_pickup(24.0, "extra_life", false))
	events.append(_pickup(27.0, "power_shot", true))
	events.append(_pickup(38.0, "shield", false))
	events.append(_pickup(44.0, "extra_life", true))
	events.append(_pickup(55.0, "power_shot", false))
	events.append(_pickup(58.0, "shield", true))
	events.append(_pickup(66.0, "power_shot", true))
	events.append(_pickup(68.0, "shield", false))
	events.append(_ev(length, boss_id))
	return events


static func _ev(at_sec: float, entity: String, options: Dictionary = {}) -> Dictionary:
	var event := {"time": at_sec, "entity": entity}
	event.merge(options, true)
	return event


static func _cloud_layers() -> Array[Dictionary]:
	return [
		{"visual": "clouds", "scroll_scale": 0.12, "scale": 0.7, "alpha": 0.45, "y": -120.0},
		{"visual": "clouds", "scroll_scale": 0.28, "scale": 1.0, "alpha": 0.75, "y": -80.0},
	]


static func _pickup(at_sec: float, entity: String, for_heli: bool) -> Dictionary:
	return _ev(at_sec, entity, {
		"y": HELI_PICKUP_Y if for_heli else JEEP_PICKUP_Y,
		"props": {"for_heli": for_heli},
	})


static func _heli_squad(
	at_sec: float, count: int, y: float, spacing_x: float, spacing_y: float, speed := -280.0
) -> Dictionary:
	return _ev(at_sec, "enemy_heli", {
		"count": count,
		"y": y,
		"spacing_x": spacing_x,
		"spacing_y": spacing_y,
		"props": {"speed": speed},
	})
