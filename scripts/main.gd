extends Node2D

signal game_over
signal level_completed

const Config := preload("res://scripts/game_config.gd")
const SCROLL_SPEED := Config.SCROLL_SPEED

@onready var _camera: Camera2D = $Camera2D
@onready var _playfield: Node2D = $Playfield
@onready var _jeep = $Playfield/Jeep
@onready var _heli = $Playfield/Heli
@onready var _level: Node2D = $Playfield/Level
@onready var _jeep_hud: Label = $HUD/JeepHud
@onready var _heli_hud: Label = $HUD/HeliHud

## Whether the first connected pad goes to the jeep (true) or the heli (false).
var _jeep_gets_first_pad := true
## Forced keyboard-only flags; cleared by the matching pad assignment key.
var _jeep_keyboard_only := false
var _heli_keyboard_only := false
var _game_over_sent := false


func _ready() -> void:
	add_to_group("game")
	$Playfield/Projectiles.add_to_group("projectile_container")
	_level.level_completed.connect(_on_level_completed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_assign_pads()
	_update_hud()


func _on_level_completed() -> void:
	level_completed.emit()


func get_scores() -> Dictionary:
	return {"jeep": _jeep.score, "heli": _heli.score}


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

	_update_hud()
	if not _game_over_sent and _jeep.is_out() and _heli.is_out():
		_game_over_sent = true
		game_over.emit()


## Last hit receives the score; bosses pass `shared` so both players get it.
func award_score(killer: Node, points: int, shared := false) -> void:
	if shared:
		for player in get_tree().get_nodes_in_group("players"):
			player.add_score(points)
	elif is_instance_valid(killer) and killer.has_method("add_score"):
		killer.add_score(points)


func reset_player_input() -> void:
	_jeep.reset_input()
	_heli.reset_input()


func _update_hud() -> void:
	_jeep_hud.text = _hud_text(_jeep, "JEEP")
	_heli_hud.text = _hud_text(_heli, "HELI")


func _hud_text(player, display_name: String) -> String:
	var parts := PackedStringArray([
		display_name,
		"LIVES %d" % player.lives,
		"SCORE %06d" % player.score,
	])
	if player.is_out():
		parts.append("OUT")
	elif not player.is_alive():
		parts.append("RESPAWN")
	else:
		if player.has_power_shot:
			parts.append("POWER")
		if player.has_shield():
			parts.append("SHIELD")
		elif player.is_invulnerable():
			parts.append("INVULN")
	return "  ·  ".join(parts)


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
