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

const DISPLAY_NAMES := {
	"green_hills": "Green Hills",
	"green_hills_dusk": "Green Hills Dusk",
	"yellow_desert": "Yellow Desert",
	"seascape": "Seascape",
}

const AMBIENT_DISPLAY_NAMES := {
	"clouds": "Clouds",
}


static func background_scene(background_id: String) -> PackedScene:
	return BACKGROUNDS.get(background_id, {}).get("scene")


static func tile_width(background_id: String) -> float:
	return float(BACKGROUNDS.get(background_id, {}).get("tile_width", 640.0))


static func ambient_scene(visual_id: String) -> PackedScene:
	return AMBIENT_VISUALS.get(visual_id)


static func background_ids() -> Array:
	return BACKGROUNDS.keys()


static func ambient_visual_ids() -> Array:
	return AMBIENT_VISUALS.keys()


static func has_background(background_id: String) -> bool:
	return BACKGROUNDS.has(background_id)


static func has_ambient(visual_id: String) -> bool:
	return AMBIENT_VISUALS.has(visual_id)


static func background_display_name(background_id: String) -> String:
	return str(DISPLAY_NAMES.get(background_id, background_id))


static func ambient_display_name(visual_id: String) -> String:
	return str(AMBIENT_DISPLAY_NAMES.get(visual_id, visual_id))
