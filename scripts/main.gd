extends Node2D

signal game_over
signal level_completed

const Config := preload("res://scripts/game_config.gd")
const SCROLL_SPEED := Config.SCROLL_SPEED
const CONTINUE_PROMPT_COLOR := Color(1.0, 0.22, 0.16)
const JEEP_HUD_COLOR := Color(0.78, 0.9, 0.72, 0.78)
const HELI_HUD_COLOR := Color(0.78, 0.88, 0.96, 0.78)

@onready var _camera: Camera2D = $Camera2D
@onready var _background: BackgroundController = $Background
@onready var _playfield: Node2D = $Playfield
@onready var _jeep = $Playfield/Jeep
@onready var _heli = $Playfield/Heli
@onready var _level: Node2D = $Playfield/Level
@onready var _jeep_hud: Label = $HUD/JeepHud
@onready var _heli_hud: Label = $HUD/HeliHud
@onready var _out_banner: Label = $HUD/OutBanner

## Run state carried across level transitions. Assigned by the app before
## the node enters the tree; an empty dict means a fresh run.
var run_state: Dictionary = {}

## Whether the first connected pad goes to the jeep (true) or the heli (false).
var _jeep_gets_first_pad := true
## Forced keyboard-only flags; cleared by the matching pad assignment key.
var _jeep_keyboard_only := false
var _heli_keyboard_only := false
## Active players and explicit controller assignments from the New Game setup.
var _active := {"jeep": true, "heli": true}
var _setup := {}
var _setup_devices := {"jeep": -1, "heli": -1}
var _use_setup_devices := false
var _game_over_sent := false
var _mode := GameModes.DEFAULT_MODE
var _campaign_id := CampaignCatalog.DEFAULT_CAMPAIGN_ID
var _custom_campaign := false
var _level_sequence: Array = []
var _level_pos := 0
var _level_id := ""
var _level_definition: LevelDefinition
var _continues_left := Config.CONTINUES
var _continues_used := 0
var _continue_armed := {"jeep": false, "heli": false}
var _continue_time := {"jeep": 0.0, "heli": 0.0}
var _was_out := {"jeep": false, "heli": false}
var _level_start := {}
var _out_banner_timer := 0.0
var _blink_time := 0.0


func _ready() -> void:
	add_to_group("game")
	$Playfield/Projectiles.add_to_group("projectile_container")
	_level.level_completed.connect(_on_level_completed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_apply_run_state()
	_init_out_state()
	_snapshot_level_start()
	_background.setup(_level_definition)
	_level.setup(_level_definition)
	_assign_pads()
	_update_hud()


func _snapshot_level_start() -> void:
	_level_start = {
		"jeep": _player_snapshot(_jeep),
		"heli": _player_snapshot(_heli),
		"continues_used": _continues_used,
	}


func _player_snapshot(player) -> Dictionary:
	return {
		"score": player.score,
		"lives_lost": player.lives_lost,
		"bonus_lives_collected": player.bonus_lives_collected,
		"kills": player.kills.duplicate(true),
	}


## Per-player stats earned during the current level (deltas from level start).
func get_level_stats() -> Dictionary:
	return {
		"continues_used": _continues_used - int(_level_start.get("continues_used", 0)),
		"jeep": _level_player_stats(_jeep, _level_start.get("jeep", {})),
		"heli": _level_player_stats(_heli, _level_start.get("heli", {})),
	}


func _level_player_stats(player, start: Dictionary) -> Dictionary:
	var start_kills: Dictionary = start.get("kills", {})
	var kill_diffs := {}
	for kind in player.kills:
		var diff := int(player.kills[kind]) - int(start_kills.get(kind, 0))
		if diff != 0:
			kill_diffs[kind] = diff
	return {
		"score": player.score - int(start.get("score", 0)),
		"lives_lost": player.lives_lost - int(start.get("lives_lost", 0)),
		"bonus_lives_collected": player.bonus_lives_collected - int(start.get("bonus_lives_collected", 0)),
		"kills": kill_diffs,
	}


func _apply_run_state() -> void:
	_mode = str(run_state.get("mode", GameModes.DEFAULT_MODE))
	_campaign_id = str(run_state.get("campaign_id", CampaignCatalog.DEFAULT_CAMPAIGN_ID))
	_custom_campaign = bool(run_state.get("custom_campaign", false))
	_level_sequence = []
	var sequence_value = run_state.get("level_sequence", [])
	if typeof(sequence_value) == TYPE_ARRAY:
		for level_id in sequence_value:
			if LevelCatalog.has(str(level_id)):
				_level_sequence.append(str(level_id))
	if _level_sequence.is_empty():
		_level_sequence = CampaignCatalog.level_sequence()
	_level_pos = clampi(
		int(run_state.get("level_pos", run_state.get("level_index", 0))),
		0,
		_level_sequence.size() - 1
	)
	_level_id = str(_level_sequence[_level_pos])
	_level_definition = LevelCatalog.get_level(_level_id)
	_continues_left = int(run_state.get("continues_left", Config.CONTINUES))
	_continues_used = int(run_state.get("continues_used", 0))
	var setup_value = run_state.get("setup", {})
	_setup = setup_value.duplicate(true) if typeof(setup_value) == TYPE_DICTIONARY else {}
	_apply_player_setup()
	_apply_player_state(_jeep, run_state.get("jeep", {}))
	_apply_player_state(_heli, run_state.get("heli", {}))


## Players carried over as out start the level already out, without replaying
## the death or restarting the continue countdown.
func _init_out_state() -> void:
	for vehicle in ["jeep", "heli"]:
		if not _active[vehicle]:
			continue
		_was_out[vehicle] = _player_for(vehicle).is_out()


func _apply_player_setup() -> void:
	var players_value = _setup.get("players", [])
	if typeof(players_value) != TYPE_ARRAY or players_value.is_empty():
		return
	_use_setup_devices = true
	_active = {"jeep": false, "heli": false}
	for entry in players_value:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var vehicle := str(entry.get("vehicle", ""))
		if vehicle != "jeep" and vehicle != "heli":
			continue
		_active[vehicle] = true
		_setup_devices[vehicle] = int(entry.get("pad_device", -1))
	if not _active["jeep"] and not _active["heli"]:
		_active = {"jeep": true, "heli": true}
		_use_setup_devices = false
		return
	if not _active["jeep"]:
		_jeep.deactivate()
	if not _active["heli"]:
		_heli.deactivate()


func _player_for(vehicle: String) -> Node:
	return _jeep if vehicle == "jeep" else _heli


func _apply_player_state(player, data: Dictionary) -> void:
	player.lives = int(data.get("lives", Settings.get_start_lives()))
	player.score = int(data.get("score", 0))
	player.lives_lost = int(data.get("lives_lost", 0))
	player.bonus_lives_collected = int(data.get("bonus_lives_collected", 0))
	player.kills = data.get("kills", {}).duplicate(true)
	if bool(data.get("out", false)):
		player.set_out()


func get_run_state() -> Dictionary:
	return {
		"mode": _mode,
		"campaign_id": _campaign_id,
		"custom_campaign": _custom_campaign,
		"level_sequence": _level_sequence.duplicate(),
		"level_pos": _level_pos,
		"level_id": _level_id,
		"continues_left": _continues_left,
		"continues_used": _continues_used,
		"jeep": _capture_player_state(_jeep),
		"heli": _capture_player_state(_heli),
		"setup": _setup.duplicate(true),
	}


func _capture_player_state(player) -> Dictionary:
	return {
		"lives": player.lives,
		"score": player.score,
		"lives_lost": player.lives_lost,
		"bonus_lives_collected": player.bonus_lives_collected,
		"kills": player.kills.duplicate(true),
		"out": player.is_out(),
	}


func _on_level_completed() -> void:
	level_completed.emit()


func _physics_process(delta: float) -> void:
	_camera.position.x += SCROLL_SPEED * delta
	_playfield.position = _camera.position
	_background.update_scroll(_camera.position.x)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("assign_pad_heli"):
		_jeep_gets_first_pad = false
		_heli_keyboard_only = false
		_use_setup_devices = false
		_assign_pads()
	elif Input.is_action_just_pressed("assign_pad_jeep"):
		_jeep_gets_first_pad = true
		_jeep_keyboard_only = false
		_use_setup_devices = false
		_assign_pads()
	elif Input.is_action_just_pressed("assign_keyboard_jeep"):
		_jeep_keyboard_only = true
		_assign_pads()
	elif Input.is_action_just_pressed("assign_keyboard_heli"):
		_heli_keyboard_only = true
		_assign_pads()

	_blink_time += delta
	_update_continue_windows(delta)
	_handle_continues()
	_check_out_transitions()
	_update_out_banner(delta)
	_update_hud()
	_check_game_over()


func _update_continue_windows(delta: float) -> void:
	for vehicle in ["jeep", "heli"]:
		if not _active[vehicle]:
			_continue_time[vehicle] = 0.0
			continue
		var player = _player_for(vehicle)
		if not player.is_out() or _continues_left <= 0:
			_continue_time[vehicle] = 0.0
			continue
		if _continue_time[vehicle] > 0.0:
			_continue_time[vehicle] = maxf(_continue_time[vehicle] - delta, 0.0)


func _check_out_transitions() -> void:
	for vehicle in ["jeep", "heli"]:
		if not _active[vehicle]:
			continue
		var out_now: bool = _player_for(vehicle).is_out()
		if out_now and not _was_out[vehicle]:
			_out_banner_timer = 2.5
			Sfx.play("player_out")
			if _continues_left > 0:
				_continue_time[vehicle] = Config.CONTINUE_WINDOW
		_was_out[vehicle] = out_now


func _update_out_banner(delta: float) -> void:
	if _out_banner_timer > 0.0:
		_out_banner_timer -= delta
	var text := _out_banner_text()
	if text == "":
		_out_banner_timer = 0.0
	if text == "" or (_out_banner_timer <= 0.0 and not _continue_prompt_active()):
		_out_banner.visible = false
		return
	_out_banner.text = text
	_out_banner.visible = true
	_out_banner.modulate.a = 1.0 if int(_blink_time * 5.0) % 2 == 0 else 0.4


func _out_banner_text() -> String:
	var names := PackedStringArray()
	for vehicle in ["jeep", "heli"]:
		if _active[vehicle] and _player_for(vehicle).is_out():
			names.append(vehicle.to_upper())
	if names.is_empty():
		return ""
	var who := " & ".join(names) + (" IS OUT" if names.size() == 1 else " ARE OUT")
	var time_left := _max_continue_time_left()
	if time_left > 0.0:
		return who + " — PRESS FIRE TO CONTINUE (%d)" % ceili(time_left)
	return who


func _continue_prompt_active() -> bool:
	return _max_continue_time_left() > 0.0


func _max_continue_time_left() -> float:
	var time_left := 0.0
	for vehicle in ["jeep", "heli"]:
		if _active[vehicle] and _continue_time[vehicle] > time_left:
			time_left = _continue_time[vehicle]
	return time_left


func _check_game_over() -> void:
	if _game_over_sent:
		return
	for vehicle in ["jeep", "heli"]:
		if not _active[vehicle]:
			continue
		if not _player_for(vehicle).is_out():
			return
	# All active players are out; the run ends once no continue window remains.
	if _continue_prompt_active():
		return
	_trigger_game_over()


func _trigger_game_over() -> void:
	_game_over_sent = true
	game_over.emit()


## Out players may press their fire button to spend a continue and rejoin in
## place. Auto-fire does not count; the button must be released once first.
func _handle_continues() -> void:
	for vehicle in ["jeep", "heli"]:
		if not _active[vehicle]:
			_continue_armed[vehicle] = false
			continue
		var player = _player_for(vehicle)
		if not player.is_out() or _continues_left <= 0 or _continue_time[vehicle] <= 0.0:
			_continue_armed[vehicle] = false
			continue
		var fire_held: bool = player.is_fire_held()
		if not _continue_armed[vehicle]:
			if not fire_held:
				_continue_armed[vehicle] = true
			continue
		if not fire_held:
			continue
		_continue_armed[vehicle] = false
		_continue_time[vehicle] = 0.0
		_continues_left -= 1
		if _continues_left <= 0:
			_continue_time = {"jeep": 0.0, "heli": 0.0}
		_continues_used += 1
		player.apply_continue()
		Sfx.play("continue")


## Last hit receives the score; bosses pass `shared` so both players get it.
func award_score(killer: Node, points: int, shared := false, kind := "") -> void:
	if shared:
		for player in get_tree().get_nodes_in_group("players"):
			player.add_score(points)
			if kind != "":
				player.record_kill(kind)
	elif is_instance_valid(killer) and killer.has_method("add_score"):
		killer.add_score(points)
		if kind != "" and killer.has_method("record_kill"):
			killer.record_kill(kind)


func reset_player_input() -> void:
	if _active["jeep"]:
		_jeep.reset_input()
	if _active["heli"]:
		_heli.reset_input()


func _update_hud() -> void:
	var blink_on := int(_blink_time * 3.0) % 2 == 0
	_jeep_hud.visible = _active["jeep"]
	_heli_hud.visible = _active["heli"]
	if _active["jeep"]:
		_jeep_hud.text = _hud_text("jeep", _jeep, "JEEP")
		_jeep_hud.add_theme_color_override(
			"font_color", CONTINUE_PROMPT_COLOR if _shows_continue_prompt("jeep", blink_on) else JEEP_HUD_COLOR
		)
	if _active["heli"]:
		_heli_hud.text = _hud_text("heli", _heli, "HELI")
		_heli_hud.add_theme_color_override(
			"font_color", CONTINUE_PROMPT_COLOR if _shows_continue_prompt("heli", blink_on) else HELI_HUD_COLOR
		)


func _shows_continue_prompt(vehicle: String, blink_on: bool) -> bool:
	return _continue_time[vehicle] > 0.0 and blink_on


func _hud_text(vehicle: String, player, display_name: String) -> String:
	var parts := PackedStringArray([
		display_name,
		"LIVES %d" % player.lives,
		"SCORE %06d" % player.score,
	])
	if player.is_out():
		if _continue_time[vehicle] > 0.0:
			parts.append("FIRE TO CONTINUE (%d)" % ceili(_continue_time[vehicle]))
		else:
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
	var devices := {"jeep": -1, "heli": -1}
	if _use_setup_devices:
		for vehicle in ["jeep", "heli"]:
			var device := int(_setup_devices[vehicle])
			if device >= 0 and pads.has(device):
				devices[vehicle] = device
	else:
		var first := pads[0] if pads.size() > 0 else -1
		var second := pads[1] if pads.size() > 1 else -1
		if _jeep_gets_first_pad:
			devices["jeep"] = first
			devices["heli"] = second
		else:
			devices["jeep"] = second
			devices["heli"] = first
	if _jeep_keyboard_only:
		devices["jeep"] = -1
	if _heli_keyboard_only:
		devices["heli"] = -1
	if _active["jeep"]:
		_jeep.pad_device = devices["jeep"]
	if _active["heli"]:
		_heli.pad_device = devices["heli"]
