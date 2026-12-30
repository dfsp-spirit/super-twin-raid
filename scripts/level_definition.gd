class_name LevelDefinition
extends Resource

enum EndCondition {
	DURATION,
	BOSS_DEFEATED,
}

@export var id: String = ""
@export var display_name: String = ""
## Ordered background segments: {"id": String, "repeats": int}.
@export var background_segments: Array[Dictionary] = []
## Persistent parallax layers shared across all background segments, e.g.
## {"visual": "clouds", "scroll_scale": 0.15, "alpha": 0.5, "y": -80.0}.
@export var ambient_layers: Array[Dictionary] = []
## Level length in seconds. Used as the completion time for DURATION levels.
@export var length: float = 60.0
@export var end_condition: EndCondition = EndCondition.DURATION
## Fixed spawn events. See LevelEntityCatalog for valid entity ids and defaults.
@export var events: Array[Dictionary] = []
## Optional procedural wave configuration. Empty for fixed levels.
@export var random_waves: Dictionary = {}
