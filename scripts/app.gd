extends Node

enum State { BOOT_MENU, PLAYING, PAUSED, GAME_OVER, LEVEL_COMPLETE }

const GAME_SCENE := preload("res://scenes/main.tscn")
const Config := preload("res://scripts/game_config.gd")

signal exit_requested

@onready var _game: Node = $Game
@onready var _menu = $Menu

var _state := State.BOOT_MENU
var _continues_left := Config.CONTINUES


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu.action_selected.connect(_on_menu_action)
	_menu.closed.connect(_on_menu_closed)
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
	get_tree().paused = false
	_game.reset_player_input()


func _on_menu_action(action_id: String) -> void:
	match action_id:
		"resume":
			_resume()
		"new_game":
			_continues_left = Config.CONTINUES
			_resume()
		"continue":
			_continues_left -= 1
			Sfx.play("continue")
			_replace_game()
			_resume()
		"play_again":
			_continues_left = Config.CONTINUES
			_replace_game()
			_resume()
		"quit_to_menu":
			_end_run()
		"exit_desktop":
			exit_requested.emit()
			get_tree().quit()


func _on_game_over() -> void:
	_state = State.GAME_OVER
	Sfx.play("game_over")
	get_tree().paused = true
	_menu.open_game_over(_continues_left)


func _on_level_completed() -> void:
	_state = State.LEVEL_COMPLETE
	Sfx.play("victory")
	get_tree().paused = true
	var scores: Dictionary = _game.get_scores()
	_menu.open_level_complete(scores["jeep"], scores["heli"])


## Discard the current run and go back to the boot menu with a fresh world.
func _end_run() -> void:
	_replace_game()
	_open_menu(false)


func _replace_game() -> void:
	remove_child(_game)
	_game.queue_free()
	_game = GAME_SCENE.instantiate()
	_game.name = "Game"
	add_child(_game)
	move_child(_game, 0)
	_hook_game()


func _on_menu_closed() -> void:
	# At boot the top level has nowhere to go back to.
	if _state == State.PAUSED:
		_resume()
