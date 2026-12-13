extends Node2D

const SCROLL_SPEED := 120.0

@onready var _camera: Camera2D = $Camera2D
@onready var _playfield: Node2D = $Playfield
@onready var _debug_label: Label = $HUD/Debug


func _physics_process(delta: float) -> void:
	_camera.position.x += SCROLL_SPEED * delta
	_playfield.position = _camera.position


func _process(_delta: float) -> void:
	_debug_label.text = "FPS %d   scroll %.0f px/s" % [
		Engine.get_frames_per_second(), SCROLL_SPEED
	]
