extends Node2D

const Config := preload("res://scripts/game_config.gd")
const SCROLL_SPEED := Config.SCROLL_SPEED

@onready var _camera: Camera2D = $Camera2D
@onready var _playfield: Node2D = $Playfield
@onready var _jeep = $Playfield/Jeep
@onready var _heli = $Playfield/Heli
@onready var _debug_label: Label = $HUD/Debug
@onready var _upgrades_label: Label = $HUD/Upgrades

## Whether the first connected pad goes to the jeep (true) or the heli (false).
var _jeep_gets_first_pad := true
## Forced keyboard-only flags; cleared by the matching pad assignment key.
var _jeep_keyboard_only := false
var _heli_keyboard_only := false


func _ready() -> void:
	$Playfield/Projectiles.add_to_group("projectile_container")
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_assign_pads()


func _physics_process(delta: float) -> void:
	_camera.position.x += SCROLL_SPEED * delta
	_playfield.position = _camera.position


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("assign_pad_heli"):
		_jeep_gets_first_pad = false
		_heli_keyboard_only = false
		_assign_pads()
	elif Input.is_action_just_pressed("assign_pad_jeep"):
		_jeep_gets_first_pad = true
		_jeep_keyboard_only = false
		_assign_pads()
	elif Input.is_action_just_pressed("assign_keyboard_jeep"):
		_jeep_keyboard_only = true
		_assign_pads()
	elif Input.is_action_just_pressed("assign_keyboard_heli"):
		_heli_keyboard_only = true
		_assign_pads()

	_debug_label.text = "FPS %d  scroll %.0f  pads %s  jeep %d  heli %d" % [
		Engine.get_frames_per_second(), SCROLL_SPEED,
		Input.get_connected_joypads(), _jeep.pad_device, _heli.pad_device
	]
	_upgrades_label.text = "JEEP  PS:%s SH:%s   HELI  PS:%s SH:%s" % [
		"ON" if _jeep.has_power_shot else "-",
		"ON" if _jeep.has_shield() else "-",
		"ON" if _heli.has_power_shot else "-",
		"ON" if _heli.has_shield() else "-",
	]


func reset_player_input() -> void:
	_jeep.reset_input()
	_heli.reset_input()


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_assign_pads()


func _assign_pads() -> void:
	var pads := Input.get_connected_joypads()
	var first := pads[0] if pads.size() > 0 else -1
	var second := pads[1] if pads.size() > 1 else -1
	if _jeep_gets_first_pad:
		_jeep.pad_device = -1 if _jeep_keyboard_only else first
		_heli.pad_device = -1 if _heli_keyboard_only else second
	else:
		_jeep.pad_device = -1 if _jeep_keyboard_only else second
		_heli.pad_device = -1 if _heli_keyboard_only else first
