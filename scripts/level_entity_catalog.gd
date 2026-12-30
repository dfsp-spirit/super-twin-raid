class_name LevelEntityCatalog
extends RefCounted

## Maps stable entity ids used by level definitions to spawn scenes and defaults.

const ENTITIES := {
	"enemy_heli": {
		"scene": preload("res://scenes/enemies/enemy_heli.tscn"),
		"x": 350.0,
		"y": 0.0,
		"spacing_x": 55.0,
		"spacing_y": 0.0,
	},
	"turret": {
		"scene": preload("res://scenes/enemies/enemy_turret.tscn"),
		"x": 350.0,
		"y": 108.0,
		"spacing_x": 90.0,
	},
	"missile_turret": {
		"scene": preload("res://scenes/enemies/enemy_missile_turret.tscn"),
		"x": 350.0,
		"y": 108.0,
		"spacing_x": 100.0,
	},
	"power_shot": {
		"scene": preload("res://scenes/pickups/power_shot.tscn"),
		"x": 350.0,
		"y": 100.0,
	},
	"shield": {
		"scene": preload("res://scenes/pickups/shield.tscn"),
		"x": 350.0,
		"y": 100.0,
	},
	"extra_life": {
		"scene": preload("res://scenes/pickups/extra_life.tscn"),
		"x": 350.0,
		"y": 100.0,
	},
	"boss_large_heli": {
		"scene": preload("res://scenes/enemies/boss_large_heli.tscn"),
		"x": 470.0,
		"y": -40.0,
		"boss": true,
	},
	"boss_large_tank": {
		"scene": preload("res://scenes/enemies/boss_large_tank.tscn"),
		"x": 470.0,
		"y": 99.0,
		"boss": true,
	},
	"strafer": {
		"scene": preload("res://scenes/enemies/enemy_strafer.tscn"),
		"x": 350.0,
		"y": 36.0,
	},
	"ground_mine": {
		"scene": preload("res://scenes/enemies/ground_mine.tscn"),
		"x": 350.0,
		"y": 112.0,
		"spacing_x": 80.0,
	},
	"ground_mine_indestructible": {
		"scene": preload("res://scenes/enemies/ground_mine_indestructible.tscn"),
		"x": 350.0,
		"y": 112.0,
		"spacing_x": 80.0,
	},
	"air_mine": {
		"scene": preload("res://scenes/enemies/air_mine.tscn"),
		"x": 350.0,
		"y": -60.0,
		"spacing_x": 70.0,
	},
	"air_mine_indestructible": {
		"scene": preload("res://scenes/enemies/air_mine_indestructible.tscn"),
		"x": 350.0,
		"y": -60.0,
		"spacing_x": 70.0,
	},
	"crash_tank": {
		"scene": preload("res://scenes/enemies/crash_tank.tscn"),
		"x": 660.0,
		"y": -170.0,
		"spacing_x": 70.0,
	},
	"missile_silo": {
		"scene": preload("res://scenes/enemies/missile_silo.tscn"),
		"x": 350.0,
		"y": 112.0,
	},
	"charged_battery": {
		"scene": preload("res://scenes/enemies/charged_battery.tscn"),
		"x": 350.0,
		"y": 108.0,
	},
	"flak_turret": {
		"scene": preload("res://scenes/enemies/flak_turret.tscn"),
		"x": 350.0,
		"y": 108.0,
	},
	"attack_heli_unguided": {
		"scene": preload("res://scenes/enemies/attack_heli_unguided.tscn"),
		"x": 350.0,
		"y": 0.0,
		"spacing_x": 90.0,
	},
	"attack_heli_guided": {
		"scene": preload("res://scenes/enemies/attack_heli_guided.tscn"),
		"x": 350.0,
		"y": 0.0,
		"spacing_x": 90.0,
	},
	"tank_unguided": {
		"scene": preload("res://scenes/enemies/tank_unguided.tscn"),
		"x": 350.0,
		"y": 108.0,
		"spacing_x": 120.0,
	},
	"tank_guided": {
		"scene": preload("res://scenes/enemies/tank_guided.tscn"),
		"x": 350.0,
		"y": 108.0,
		"spacing_x": 120.0,
	},
	"spinner": {
		"scene": preload("res://scenes/enemies/enemy_spinner.tscn"),
		"x": 350.0,
		"y": -60.0,
	},
	"attack_jet": {
		"scene": preload("res://scenes/enemies/attack_jet.tscn"),
		"x": 350.0,
		"y": 0.0,
		"spacing_x": 58.0,
	},
	"snake_heli": {
		"scene": preload("res://scenes/enemies/snake_heli.tscn"),
		"x": 390.0,
		"y": -60.0,
	},
}


static func has(entity_id: String) -> bool:
	return ENTITIES.has(entity_id)


static func info(entity_id: String) -> Dictionary:
	return ENTITIES.get(entity_id, {})


static func scene(entity_id: String) -> PackedScene:
	return ENTITIES.get(entity_id, {}).get("scene")
