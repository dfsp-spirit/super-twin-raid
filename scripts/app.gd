extends Node

enum State { BOOT_MENU, PLAYING, PAUSED, RESULTS }

const GAME_SCENE := preload("res://scenes/main.tscn")
const Config := preload("res://scripts/game_config.gd")
const LEVEL_COUNT := 2

signal exit_requested

@onready var _game: Node = $Game
@onready var _menu = $Menu
@onready var _results: ResultsScreen = $Results

var _state := State.BOOT_MENU
var _continues_left := Config.CONTINUES
var _continues_used := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu.action_selected.connect(_on_menu_action)
	_menu.closed.connect(_on_menu_closed)
	_results.continue_requested.connect(_on_continue_requested)
	_results.menu_requested.connect(_on_results_menu_requested)
	_hook_game()
	_open_menu(false)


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


func _open_menu(in_game: bool) -> void:
	_state = State.PAUSED if in_game else State.BOOT_MENU
	get_tree().paused = true
	_menu.open(in_game)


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
		"new_game":
			_continues_left = Config.CONTINUES
			_continues_used = 0
			_resume()
		"quit_to_menu":
			_end_run()
		"exit_desktop":
			exit_requested.emit()
			get_tree().quit()


func _on_game_over() -> void:
	var state: Dictionary = _game.get_run_state()
	_record_highscores(state)
	_show_results(state, false)


func _on_level_completed() -> void:
	var state: Dictionary = _game.get_run_state()
	if int(state["level_index"]) + 1 < LEVEL_COUNT:
		Sfx.play("victory")
		call_deferred("_advance_to_next_level", state)
	else:
		_record_highscores(state)
		_show_results(state, true)


func _advance_to_next_level(state: Dictionary) -> void:
	state["level_index"] = int(state["level_index"]) + 1
	for vehicle in ["jeep", "heli"]:
		state[vehicle]["lives"] = maxi(int(state[vehicle]["lives"]), 1)
	_replace_game(state)
	_resume()


func _show_results(state: Dictionary, victory: bool) -> void:
	_state = State.RESULTS
	Sfx.play("victory" if victory else "game_over")
	get_tree().paused = true
	_results.show_results({
		"victory": victory,
		"jeep": state["jeep"],
		"heli": state["heli"],
		"continues_used": _continues_used,
		"allow_continue": (not victory) and _continues_left > 0,
		"continues_left": _continues_left,
	})


func _record_highscores(state: Dictionary) -> void:
	for vehicle in ["jeep", "heli"]:
		Highscores.add_score(int(state[vehicle]["score"]), vehicle)


func _on_continue_requested() -> void:
	if _continues_left <= 0:
		return
	var level_index := int(_game.get_run_state()["level_index"])
	_continues_left -= 1
	_continues_used += 1
	Sfx.play("continue")
	_results.hide_results()
	_replace_game(_new_run(level_index))
	_resume()


func _on_results_menu_requested() -> void:
	_results.hide_results()
	_end_run()


func _new_run(level_index := 0) -> Dictionary:
	return {
		"level_index": level_index,
		"jeep": _new_player_run(),
		"heli": _new_player_run(),
	}


func _new_player_run() -> Dictionary:
	return {
		"lives": Config.START_LIVES,
		"score": 0,
		"lives_lost": 0,
		"bonus_lives_collected": 0,
		"kills": {},
	}


## Discard the current run and go back to the boot menu with a fresh world.
func _end_run() -> void:
	_replace_game(_new_run())
	_open_menu(false)


func _replace_game(run_state: Dictionary = {}) -> void:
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
