class_name BackgroundCatalog
extends RefCounted

## Built-in background tiles for ordered level backgrounds and persistent
## ambient parallax visuals.

const BACKGROUNDS := {
	"green_hills": {
		"scene": preload("res://scenes/backgrounds/level1_green.tscn"),
		"tile_width": 640.0,
	},
	"green_hills_dusk": {
		"scene": preload("res://scenes/backgrounds/level1_green_dusk.tscn"),
		"tile_width": 640.0,
	},
	"yellow_desert": {
		"scene": preload("res://scenes/backgrounds/level2_desert.tscn"),
		"tile_width": 640.0,
	},
	"seascape": {
		"scene": preload("res://scenes/backgrounds/level3_sea.tscn"),
		"tile_width": 640.0,
	},
}

const AMBIENT_VISUALS := {
	"clouds": preload("res://scenes/backgrounds/clouds.tscn"),
}


static func background_scene(background_id: String) -> PackedScene:
	return BACKGROUNDS.get(background_id, {}).get("scene")


static func tile_width(background_id: String) -> float:
	return float(BACKGROUNDS.get(background_id, {}).get("tile_width", 640.0))


static func ambient_scene(visual_id: String) -> PackedScene:
	return AMBIENT_VISUALS.get(visual_id)
