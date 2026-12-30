class_name LevelDefinition
extends Resource

enum EndCondition {
	DURATION,
	BOSS_DEFEATED,
}

@export var id: String = ""
@export var display_name: String = ""
@export var background_scene: PackedScene
## Level length in seconds. Used as the completion time for DURATION levels.
@export var length: float = 60.0
@export var end_condition: EndCondition = EndCondition.DURATION
## Fixed spawn events. See LevelEntityCatalog for valid entity ids and defaults.
@export var events: Array[Dictionary] = []
## Optional procedural wave configuration. Empty for fixed levels.
@export var random_waves: Dictionary = {}
