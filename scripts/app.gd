extends Node

enum State { BOOT_MENU, PLAYING, PAUSED, RESULTS }

const GAME_SCENE := preload("res://scenes/main.tscn")
const Config := preload("res://scripts/game_config.gd")

signal exit_requested

## Short grace period for the audio server to release stopped playbacks before
## the scene tree is torn down.
const AUDIO_SHUTDOWN_DELAY := 0.05

@onready var _game: Node = $Game
@onready var _menu = $Menu
@onready var _results: ResultsScreen = $Results

var _state := State.BOOT_MENU
var _pending_level_state := {}
var _results_return_page := "top"
var _quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	Settings.set_accessibility_locked(false)
	_menu.action_selected.connect(_on_menu_action)
	_menu.value_adjusted.connect(_on_menu_value_adjusted)
	_menu.closed.connect(_on_menu_closed)
	_results.menu_requested.connect(_on_results_menu_requested)
	_results.level_dismissed.connect(_on_level_dismissed)
	_hook_game()
	_open_menu(false)
	_handle_playtest_args(OS.get_cmdline_user_args())


func _handle_playtest_args(args: PackedStringArray) -> bool:
	var level_id := ""
	for i in args.size():
		if args[i] == "--playtest-level" and i + 1 < args.size():
			level_id = args[i + 1]
		elif args[i].begins_with("--playtest-level="):
			level_id = args[i].split("=", true, 1)[1]
	if level_id == "":
		return false
	LevelCatalog.reload()
	if not LevelCatalog.has(level_id):
		push_error("Playtest level not found: %s" % level_id)
		return false
	_start_new_game({
		"mode": "level_select",
		"level_id": level_id,
		"players": [
			{"vehicle": "heli", "pad_device": -1},
			{"vehicle": "jeep", "pad_device": -1},
		],
	})
	return true


func _hook_game() -> void:
	if _game.has_signal("game_over"):
		_game.game_over.connect(_on_game_over)
	if _game.has_signal("level_completed"):
		_game.level_completed.connect(_on_level_completed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("open_menu"):
		return
	if _state == State.PLAYING:
		_open_menu(true)
		get_viewport().set_input_as_handled()
	elif _state == State.PAUSED and _menu.is_at_top():
		# Deeper levels are handled by the menu itself as "go one level up".
		_resume()
		get_viewport().set_input_as_handled()


func _open_menu(in_game: bool, page := "top") -> void:
	_state = State.PAUSED if in_game else State.BOOT_MENU
	get_tree().paused = true
	_menu.open(in_game, page)


func _resume() -> void:
	_state = State.PLAYING
	_menu.close()
	_results.hide_results()
	get_tree().paused = false
	_game.reset_player_input()


func _on_menu_action(action_id: String) -> void:
	match action_id:
		"resume":
			_resume()
		"start_game":
			_start_new_game(_menu.get_game_setup())
		"quit_to_menu":
			_end_run()
		"exit_desktop":
			_quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


func _quit() -> void:
	if _quitting:
		return
	_quitting = true
	exit_requested.emit()
	# Let a sound started by the exit click actually enter the audio server first;
	# stopping it in the same frame as play() can still leak its playback at exit.
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(AUDIO_SHUTDOWN_DELAY, true).timeout
	get_tree().quit()


func _start_new_game(setup: Dictionary) -> void:
	Settings.set_accessibility_locked(true)
	_results.hide_results()
	_replace_game(_new_run(setup))
	_resume()


func _on_menu_value_adjusted(item_id: String, direction: int) -> void:
	match item_id:
		"sfx_volume":
			Settings.adjust_sfx_volume(direction)
		"player_fire_volume":
			Settings.adjust_player_fire_volume(direction)
		"fps_cap":
			Settings.adjust_fps_cap(direction)
		"accessibility_mode":
			Settings.adjust_accessibility_mode(direction)
		"player_damage_modifier":
			Settings.adjust_player_damage_modifier(direction)
		"player_start_lives":
			Settings.adjust_player_start_lives(direction)
	_menu.refresh()


func _is_level_select(state: Dictionary) -> bool:
	return str(state.get("mode", GameModes.DEFAULT_MODE)) == "level_select"


func _is_custom_campaign(state: Dictionary) -> bool:
	return bool(state.get("custom_campaign", false))


func _on_game_over() -> void:
	var state: Dictionary = _game.get_run_state()
	if not _is_level_select(state):
		_record_highscores(state)
	_show_results(state, false)


func _on_level_completed() -> void:
	var state: Dictionary = _game.get_run_state()
	var sequence: Array = state.get("level_sequence", [])
	var next_pos := int(state.get("level_pos", 0)) + 1
	if next_pos < sequence.size() or _is_level_select(state):
		_show_level_complete(state)
	else:
		_record_highscores(state)
		_show_results(state, true)


func _show_level_complete(state: Dictionary) -> void:
	var sequence: Array = state.get("level_sequence", [])
	var pos := int(state.get("level_pos", 0))
	var level_id := str(sequence[pos]) if pos < sequence.size() else ""
	var level := LevelCatalog.get_level(level_id)
	var next_name := ""
	if pos + 1 < sequence.size():
		var next_level := LevelCatalog.get_level(str(sequence[pos + 1]))
		if next_level != null:
			next_name = next_level.display_name
	var stats: Dictionary = _game.get_level_stats()
	var level_number := LevelCatalog.level_number(level_id)
	if not _is_level_select(state):
		level_number = pos + 1
	_pending_level_state = state
	_state = State.RESULTS
	Sfx.play("victory")
	get_tree().paused = true
	_results.show_level_complete({
		"level_number": level_number,
		"level_name": level.display_name if level != null else level_id,
		"next_level_name": next_name,
		"jeep": stats["jeep"],
		"heli": stats["heli"],
		"active_vehicles": _active_vehicles(state),
		"continues_used": int(stats["continues_used"]),
		"shared_label": "CONTINUES USED THIS LEVEL",
		"dismiss_hint": "PRESS ANY KEY TO RETURN TO LEVEL SELECT" if _is_level_select(state) else "PRESS ANY KEY TO CONTINUE",
	})


func _on_level_dismissed() -> void:
	if _pending_level_state.is_empty():
		return
	var state := _pending_level_state
	_pending_level_state = {}
	_results.hide_results()
	var sequence: Array = state.get("level_sequence", [])
	var pos := int(state.get("level_pos", 0))
	if pos + 1 < sequence.size():
		_advance_to_next_level(state)
	elif _is_level_select(state):
		_end_run("levels")
	else:
		_end_run()


func _advance_to_next_level(state: Dictionary) -> void:
	state["level_pos"] = int(state.get("level_pos", 0)) + 1
	_replace_game(state)
	_resume()


func _show_results(state: Dictionary, victory: bool) -> void:
	_state = State.RESULTS
	Sfx.play("victory" if victory else "game_over")
	get_tree().paused = true
	var level_select := _is_level_select(state)
	_results_return_page = "levels" if level_select else "top"
	_results.show_results({
		"victory": victory,
		"jeep": state["jeep"],
		"heli": state["heli"],
		"active_vehicles": _active_vehicles(state),
		"continues_used": int(state.get("continues_used", 0)),
		"hint": "PRESS ANY KEY TO RETURN TO LEVEL SELECT" if level_select else "PRESS ANY KEY TO RETURN TO MAIN MENU",
	})


func _record_highscores(state: Dictionary) -> void:
	if not Settings.scoring_enabled() or _is_custom_campaign(state):
		return
	for vehicle in _active_vehicles(state):
		Highscores.add_score(int(state[vehicle]["score"]), vehicle)


func _active_vehicles(state: Dictionary) -> Array:
	var setup: Dictionary = state.get("setup", {})
	var players: Array = setup.get("players", [])
	if players.is_empty():
		return ["jeep", "heli"]
	var active := []
	for entry in players:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var vehicle := str(entry.get("vehicle", ""))
		if (vehicle == "jeep" or vehicle == "heli") and not active.has(vehicle):
			active.append(vehicle)
	if active.is_empty():
		return ["jeep", "heli"]
	return active


func _on_results_menu_requested() -> void:
	_results.hide_results()
	_end_run(_results_return_page)
	_results_return_page = "top"


func _new_run(setup: Dictionary = {}, level_pos := 0) -> Dictionary:
	var mode := str(setup.get("mode", GameModes.DEFAULT_MODE))
	var sequence: Array = []
	var campaign_id := str(setup.get("campaign_id", CampaignCatalog.DEFAULT_CAMPAIGN_ID))
	var custom_campaign := false
	if mode == "level_select":
		var level_id := str(setup.get("level_id", ""))
		if LevelCatalog.has(level_id):
			sequence.append(level_id)
		else:
			mode = GameModes.DEFAULT_MODE
	if sequence.is_empty():
		if campaign_id != CampaignCatalog.DEFAULT_CAMPAIGN_ID and CustomCampaignCatalog.has_campaign(campaign_id):
			CustomCampaignCatalog.register_levels(campaign_id)
			sequence = CustomCampaignCatalog.level_sequence(campaign_id)
			custom_campaign = true
		else:
			campaign_id = CampaignCatalog.DEFAULT_CAMPAIGN_ID
			sequence = CampaignCatalog.level_sequence()
	return {
		"mode": mode,
		"campaign_id": campaign_id,
		"custom_campaign": custom_campaign,
		"level_sequence": sequence,
		"level_pos": clampi(level_pos, 0, sequence.size() - 1),
		"continues_left": Config.CONTINUES,
		"continues_used": 0,
		"jeep": _new_player_run(),
		"heli": _new_player_run(),
		"setup": setup.duplicate(true),
	}


func _new_player_run() -> Dictionary:
	return {
		"lives": Settings.get_start_lives(),
		"score": 0,
		"lives_lost": 0,
		"bonus_lives_collected": 0,
		"kills": {},
	}


## Discard the current run and go back to the boot menu with a fresh world.
func _end_run(page := "top") -> void:
	Settings.set_accessibility_locked(false)
	_replace_game(_new_run())
	_open_menu(false, page)


func _replace_game(run_state: Dictionary = {}) -> void:
	_pending_level_state = {}
	remove_child(_game)
	_game.queue_free()
	_game = GAME_SCENE.instantiate()
	_game.name = "Game"
	_game.run_state = run_state
	add_child(_game)
	move_child(_game, 0)
	_hook_game()


func _on_menu_closed() -> void:
	# At boot the top level has nowhere to go back to.
	if _state == State.PAUSED:
		_resume()
