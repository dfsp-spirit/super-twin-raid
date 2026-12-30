class_name GameModes
extends RefCounted

## Descriptors for playable game modes. The Players setup screen is driven by
## these so future modes (two helis, two jeeps, vehicle variants, Boss Rush)
## can reuse the same roster UI.

const DEFAULT_MODE := "classic"

const MODES := {
	"classic": {
		"id": "classic",
		"title": "Classic",
		"min_players": 1,
		"max_players": 2,
		"vehicles": ["heli", "jeep"],
		## In multiplayer every player must use a different vehicle class.
		"distinct_vehicles": true,
		## Both vehicles can be played on one keyboard at the same time.
		"shared_keyboard": true,
	},
	"level_select": {
		"id": "level_select",
		"title": "Level Select",
		"min_players": 1,
		"max_players": 2,
		"vehicles": ["heli", "jeep"],
		"distinct_vehicles": true,
		"shared_keyboard": true,
	},
}


static func get_mode(mode_id: String = DEFAULT_MODE) -> Dictionary:
	if MODES.has(mode_id):
		return MODES[mode_id]
	return MODES[DEFAULT_MODE]


static func vehicle_label(vehicle: String) -> String:
	return "HELICOPTER" if vehicle == "heli" else "JEEP"
