class_name GameMenu
extends CanvasLayer

signal action_selected(action_id: String)
signal value_adjusted(item_id: String, direction: int)
signal closed

const REPEAT_DELAY := 0.25
const REPEAT_RATE := 0.08
const INPUT_BLOCK := 0.15
const PAGE_INPUT_BLOCK := 0.1

const COLOR_ACTIVE := Color(1.0, 0.85, 0.3)
const COLOR_INACTIVE := Color(0.68, 0.72, 0.78)
const COLOR_INFO := Color(0.55, 0.6, 0.66)

const PAGE_TITLES := {
	"settings": "Settings",
	"controls": "Controls",
	"game_options": "Game Options",
	"audio": "Audio",
	"highscores": "HIGHSCORES",
}

@onready var _title: Label = $Layout/Title
@onready var _highscores_box: HBoxContainer = $Layout/Highscores
@onready var _items_box: VBoxContainer = $Layout/Items

var _stack: Array[String] = []
var _selection := {}
var _index := 0
var _in_game := false
var _active := false
var _input_block := 0.0
var _repeat_dir := 0
var _repeat_timer := 0.0

var _active_style: StyleBoxFlat
var _inactive_style: StyleBoxEmpty


func _ready() -> void:
	_active_style = StyleBoxFlat.new()
	_active_style.bg_color = Color(0.1, 0.14, 0.22, 0.85)
	_active_style.border_color = COLOR_ACTIVE
	_active_style.set_border_width_all(2)
	_active_style.set_corner_radius_all(2)
	_active_style.content_margin_left = 8
	_active_style.content_margin_right = 8
	_active_style.content_margin_top = 2
	_active_style.content_margin_bottom = 2

	# Border is drawn inside the box, so equal outer size needs smaller margins.
	_inactive_style = StyleBoxEmpty.new()
	_inactive_style.content_margin_left = 10
	_inactive_style.content_margin_right = 10
	_inactive_style.content_margin_top = 4
	_inactive_style.content_margin_bottom = 4

	visible = false


func open(in_game: bool, page := "top") -> void:
	_in_game = in_game
	_stack = [page]
	_selection = {page: 0}
	_index = 0
	_active = true
	_input_block = INPUT_BLOCK
	_repeat_dir = 0
	visible = true
	_refresh()


func close() -> void:
	_active = false
	visible = false


func current_page() -> String:
	return _page()


func refresh() -> void:
	_refresh()


func is_at_top() -> bool:
	return _stack.size() == 1


func current_index() -> int:
	return _index


func current_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	for item in _items_for(_page()):
		labels.append(item["label"])
	return labels


func _process(delta: float) -> void:
	if not _active:
		return
	if _input_block > 0.0:
		_input_block -= delta
		return

	_handle_direction(delta)

	if _current_item_type() == "value":
		if Input.is_action_just_pressed("ui_left"):
			_adjust_current(-1)
			return
		if Input.is_action_just_pressed("ui_right"):
			_adjust_current(1)
			return

	if Input.is_action_just_pressed("ui_accept"):
		_activate(_items_for(_page())[_index])
	elif Input.is_action_just_pressed("ui_cancel"):
		_back_or_close()


func _current_item_type() -> String:
	var items := _items_for(_page())
	if _index < 0 or _index >= items.size():
		return ""
	return items[_index]["type"]


func _adjust_current(direction: int) -> void:
	var items := _items_for(_page())
	if _index < 0 or _index >= items.size():
		return
	var item: Dictionary = items[_index]
	if item["type"] != "value":
		return
	Sfx.play("menu_move")
	value_adjusted.emit(item["id"], direction)


func _handle_direction(delta: float) -> void:
	var dir := 0
	if Input.is_action_pressed("ui_up"):
		dir = -1
	elif Input.is_action_pressed("ui_down"):
		dir = 1

	if dir == 0:
		_repeat_dir = 0
		return

	if dir != _repeat_dir:
		_repeat_dir = dir
		_repeat_timer = REPEAT_DELAY
		_move(dir)
		return

	_repeat_timer -= delta
	if _repeat_timer <= 0.0:
		_repeat_timer = REPEAT_RATE
		_move(dir)


func _move(dir: int) -> void:
	var items := _items_for(_page())
	if items.is_empty():
		return
	_index = wrapi(_index + dir, 0, items.size())
	_selection[_page()] = _index
	Sfx.play("menu_move")
	_refresh()


func _on_row_hover(row_index: int, page: String) -> void:
	if not _active or page != _page() or row_index == _index:
		return
	_select_row.call_deferred(row_index, page)


func _on_row_clicked(row_index: int, page: String) -> void:
	if not _active or page != _page():
		return
	_activate_row.call_deferred(row_index, page)


func _select_row(row_index: int, page: String) -> void:
	if not _active or page != _page():
		return
	var items := _items_for(_page())
	if row_index < 0 or row_index >= items.size():
		return
	_index = row_index
	_selection[_page()] = _index
	_refresh()


func _activate_row(row_index: int, page: String) -> void:
	if not _active or page != _page():
		return
	var items := _items_for(_page())
	if row_index < 0 or row_index >= items.size():
		return
	_index = row_index
	_selection[_page()] = _index
	_activate(items[_index])


func _activate(item: Dictionary) -> void:
	match item["type"]:
		"action":
			Sfx.play("menu_accept")
			action_selected.emit(item["id"])
		"submenu":
			Sfx.play("menu_accept")
			_push(item["id"])
		"value":
			Sfx.play("menu_move")
			value_adjusted.emit(item["id"], 1)
		"back":
			Sfx.play("menu_back")
			_pop()


func _back_or_close() -> void:
	Sfx.play("menu_back")
	if _stack.size() > 1:
		_pop()
	else:
		closed.emit()


func _push(page: String) -> void:
	_selection[_page()] = _index
	_stack.append(page)
	_index = _selection.get(page, 0)
	_input_block = PAGE_INPUT_BLOCK
	_refresh()


func _pop() -> void:
	_stack.pop_back()
	_index = _selection.get(_page(), 0)
	_input_block = PAGE_INPUT_BLOCK
	_refresh()


func _page() -> String:
	return _stack.back()


func _items_for(page: String) -> Array:
	match page:
		"top":
			var items := []
			if _in_game:
				items.append({"type": "action", "id": "resume", "label": "Resume"})
			else:
				items.append({"type": "action", "id": "new_game", "label": "New Game"})
			items.append({"type": "submenu", "id": "settings", "label": "Settings"})
			if _in_game:
				items.append({"type": "action", "id": "quit_to_menu", "label": "Quit to Main Menu"})
			else:
				items.append({"type": "submenu", "id": "highscores", "label": "Highscores"})
			items.append({"type": "action", "id": "exit_desktop", "label": "Exit to Desktop"})
			return items
		"settings":
			return [
				{"type": "submenu", "id": "controls", "label": "Controls"},
				{"type": "submenu", "id": "game_options", "label": "Game Options"},
				{"type": "submenu", "id": "audio", "label": "Audio"},
				{"type": "back", "label": "Back"},
			]
		"controls":
			return [
				{"type": "info", "label": "JEEP KEYBOARD: A/D DRIVE · W OR SPACE JUMP · SHIFT/CTRL (R/F) AIM"},
				{"type": "info", "label": "<, M OR T FIRE · S AUTO-FIRE"},
				{"type": "info", "label": "HELI KEYBOARD: ARROWS FLY · RIGHT CTRL FIRE · RIGHT SHIFT AUTO-FIRE"},
				{"type": "info", "label": "JEEP PAD: STICK/DPAD MOVE · A/LT/DPAD-UP JUMP · LB/RB OR R-STICK AIM"},
				{"type": "info", "label": "JEEP PAD: RT/X FIRE · Y AUTO-FIRE"},
				{"type": "info", "label": "HELI PAD: STICK/DPAD FLY · RT/X FIRE · Y AUTO-FIRE"},
				{"type": "info", "label": "F1/F2 ASSIGN PAD · F3/F4 FORCE KEYBOARD · ESC/START MENU"},
				{"type": "info", "label": "OUT PLAYER: RELEASE THEN PRESS FIRE TO CONTINUE"},
				{"type": "back", "label": "Back"},
			]
		"game_options":
			return [
				{"type": "value", "id": "fps_cap", "label": "FPS Cap: %s" % Settings.fps_cap_label()},
				{"type": "info", "label": "Continue count is fixed so highscores stay comparable."},
				{"type": "back", "label": "Back"},
			]
		"audio":
			return [
				{"type": "value", "id": "sfx_volume", "label": "SFX Volume: %s" % Settings.sfx_volume_label()},
				{"type": "back", "label": "Back"},
			]
		"highscores":
			return [
				{"type": "back", "label": "Back"},
			]
	return []


func _refresh() -> void:
	for child in _items_box.get_children():
		child.free()

	var items := _items_for(_page())
	_index = clampi(_index, 0, maxi(items.size() - 1, 0))
	_title.text = PAGE_TITLES.get(_page(), "SUPER TWIN RAID")

	_highscores_box.visible = _page() == "highscores"
	for child in _highscores_box.get_children():
		child.free()
	if _highscores_box.visible:
		_build_highscores()

	for i in items.size():
		_items_box.add_child(_make_row(items[i], i == _index))


func _build_highscores() -> void:
	var data := Highscores.load_all()
	_highscores_box.add_child(
		_make_scores_column("HELICOPTER", data.get("heli", []), Color(0.78, 0.88, 0.96))
	)
	_highscores_box.add_child(
		_make_scores_column("JEEP", data.get("jeep", []), Color(0.78, 0.9, 0.72))
	)


func _make_scores_column(title: String, entries: Array, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	var header := Label.new()
	header.text = title
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", color)
	box.add_child(header)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "No scores yet"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 11)
		empty.add_theme_color_override("font_color", COLOR_INFO)
		box.add_child(empty)
		return box
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var row := Label.new()
		row.text = "%2d.  %06d    %s" % [i + 1, int(entry["score"]), str(entry["date"])]
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_theme_font_size_override("font_size", 11)
		row.add_theme_color_override("font_color", COLOR_INACTIVE)
		box.add_child(row)
	return box


func _make_row(item: Dictionary, active: bool) -> PanelContainer:
	var page := _page()
	var row_index := _items_box.get_child_count()
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(240, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _active_style if active else _inactive_style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_entered.connect(_on_row_hover.bind(row_index, page))
	panel.gui_input.connect(_on_row_gui_input.bind(row_index, page))

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text: String = item["label"]
	if item["type"] == "info":
		label.text = text
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", COLOR_INFO)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel.custom_minimum_size = Vector2(440, 0)
	elif item["type"] == "value":
		label.text = ("> " if active else "   ") + "< " + text + " >"
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", COLOR_ACTIVE if active else COLOR_INACTIVE)
	else:
		label.text = ("> " if active else "   ") + text
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", COLOR_ACTIVE if active else COLOR_INACTIVE)
	panel.add_child(label)
	return panel


func _on_row_gui_input(event: InputEvent, row_index: int, page: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_on_row_clicked(row_index, page)
