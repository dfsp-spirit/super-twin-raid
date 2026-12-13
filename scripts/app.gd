extends Node

enum State { BOOT_MENU, PLAYING, PAUSED }

@onready var _game: Node = $Game
@onready var _menu = $Menu

var _state := State.BOOT_MENU


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu.action_selected.connect(_on_menu_action)
	_menu.closed.connect(_on_menu_closed)
	_open_menu(false)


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
	if action_id == "resume" or action_id == "new_game":
		_resume()


func _on_menu_closed() -> void:
	# At boot the top level has nowhere to go back to.
	if _state == State.PAUSED:
		_resume()
