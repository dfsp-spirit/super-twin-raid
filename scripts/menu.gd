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
const COLOR_DISABLED := Color(0.42, 0.45, 0.5, 0.8)
const VEHICLE_COLORS := {
	"heli": Color(0.78, 0.88, 0.96),
	"jeep": Color(0.78, 0.9, 0.72),
}
const ROSTER_ROW_WIDTH := 440
const PLAYERS_HINT := "UP/DOWN SELECT   LEFT/RIGHT CHANGE   ENTER/A CONFIRM   ESC/B BACK"

const PAGE_TITLES := {
	"players": "PLAYERS",
	"new_game": "NEW GAME",
	"custom_campaigns": "CUSTOM CAMPAIGNS",
	"levels": "LEVEL SELECT",
	"settings": "Settings",
	"controls": "Controls",
	"accessibility": "Accessibility",
	"game_options": "Game Options",
	"audio": "Audio",
	"highscores": "HIGHSCORES",
}

@onready var _title: Label = $Layout/Title
@onready var _highscores_box: HBoxContainer = $Layout/Highscores
@onready var _items_box: VBoxContainer = $Layout/Items
@onready var _notice: Label = $Layout/Notice
@onready var _accessibility_note: Label = $Layout/AccessibilityNote
@onready var _legend: Label = $Layout/Legend
@onready var _hint: Label = $Layout/Hint

var _stack: Array[String] = []
var _selection := {}
var _index := 0
var _in_game := false
var _active := false
var _input_block := 0.0
var _repeat_dir := 0
var _repeat_timer := 0.0
var _default_hint := ""

var _mode_id := GameModes.DEFAULT_MODE
var _mode: Dictionary = GameModes.get_mode()
var _pending_mode_id := ""
var _pending_campaign_id := ""
var _selected_level_id := ""
var _selected_campaign_id := ""
var _player_count := 1
var _vehicles: Array[String] = ["heli", "jeep"]
var _controllers: Array[Dictionary] = [{"kind": "keyboard"}, {"kind": "keyboard"}]
var _roster_notice := ""

var _active_style: StyleBoxFlat
var _inactive_style: StyleBoxEmpty
var _roster_active_style: StyleBoxFlat
var _roster_inactive_style: StyleBoxEmpty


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

	_roster_active_style = StyleBoxFlat.new()
	_roster_active_style.bg_color = Color(0.1, 0.14, 0.22, 0.85)
	_roster_active_style.border_color = COLOR_ACTIVE
	_roster_active_style.set_border_width_all(2)
	_roster_active_style.set_corner_radius_all(2)
	_roster_active_style.content_margin_left = 8
	_roster_active_style.content_margin_right = 8
	_roster_active_style.content_margin_top = 0
	_roster_active_style.content_margin_bottom = 0

	_roster_inactive_style = StyleBoxEmpty.new()
	_roster_inactive_style.content_margin_left = 10
	_roster_inactive_style.content_margin_right = 10
	_roster_inactive_style.content_margin_top = 2
	_roster_inactive_style.content_margin_bottom = 2

	_default_hint = _hint.text
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	visible = false


func open(in_game: bool, page := "top") -> void:
	if not in_game:
		CustomCampaignCatalog.reload()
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
		if item["type"] == "roster_value":
			labels.append("%s %s" % [item["field"], item["value"]])
		else:
			labels.append(item["label"])
	return labels


func _process(delta: float) -> void:
	if not _active:
		return
	if _input_block > 0.0:
		_input_block -= delta
		return

	_handle_direction(delta)

	if _current_item_type() == "value" or _current_item_type() == "roster_value":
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
	if item["type"] != "value" and item["type"] != "roster_value":
		return
	if bool(item.get("disabled", false)):
		return
	Sfx.play("menu_move")
	if _page() == "players":
		_adjust_players_value(item["id"], direction)
		_selection[_page()] = _index
		_refresh()
	else:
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
	if bool(item.get("disabled", false)):
		return
	match item["type"]:
		"action":
			if item["id"] == "start_game":
				Settings.set_crew(_crew_to_save())
			Sfx.play("menu_accept")
			action_selected.emit(item["id"])
		"level":
			Sfx.play("menu_accept")
			_pending_mode_id = "level_select"
			_selected_level_id = str(item["id"])
			_push("players")
		"campaign":
			Sfx.play("menu_accept")
			_pending_mode_id = GameModes.DEFAULT_MODE
			_pending_campaign_id = str(item["id"])
			_push("players")
		"submenu":
			Sfx.play("menu_accept")
			_push(item["id"])
		"value", "roster_value":
			Sfx.play("menu_move")
			if _page() == "players":
				_adjust_players_value(item["id"], 1)
				_selection[_page()] = _index
				_refresh()
			else:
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
	if page == "players":
		var mode_id := _pending_mode_id if _pending_mode_id != "" else GameModes.DEFAULT_MODE
		var level_id := _selected_level_id if mode_id == "level_select" else ""
		var campaign_id := _pending_campaign_id
		_pending_mode_id = ""
		_pending_campaign_id = ""
		_enter_players(mode_id, level_id, campaign_id)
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
				items.append({"type": "submenu", "id": "new_game", "label": "New Game"})
				items.append({"type": "submenu", "id": "levels", "label": "Level Select"})
			items.append({"type": "submenu", "id": "settings", "label": "Settings"})
			if _in_game:
				items.append({"type": "action", "id": "quit_to_menu", "label": "Quit to Main Menu"})
			else:
				items.append({"type": "submenu", "id": "highscores", "label": "Highscores"})
			items.append({"type": "action", "id": "exit_desktop", "label": "Exit to Desktop"})
			return items
		"new_game":
			var items := []
			items.append({"type": "campaign", "id": CampaignCatalog.DEFAULT_CAMPAIGN_ID, "label": "Classic Campaign"})
			if not CustomCampaignCatalog.list_campaigns().is_empty():
				items.append({"type": "submenu", "id": "custom_campaigns", "label": "Custom Campaigns"})
			items.append({"type": "back", "label": "Back"})
			return items
		"custom_campaigns":
			var items := []
			for campaign in CustomCampaignCatalog.list_campaigns():
				items.append({"type": "campaign", "id": str(campaign.get("id", "")), "label": str(campaign.get("display_name", "Unknown"))})
			items.append({"type": "back", "label": "Back"})
			return items
		"levels":
			var items := []
			for level in LevelCatalog.list():
				items.append({"type": "level", "id": level.id, "label": "%d. %s" % [LevelCatalog.level_number(level.id), level.display_name]})
			items.append({"type": "back", "label": "Back"})
			return items
		"players":
			return _players_items()
		"settings":
			return [
				{"type": "submenu", "id": "controls", "label": "Controls"},
				{"type": "submenu", "id": "accessibility", "label": "Accessibility"},
				{"type": "submenu", "id": "game_options", "label": "Game Options"},
				{"type": "submenu", "id": "audio", "label": "Audio"},
				{"type": "back", "label": "Back"},
			]
		"accessibility":
			return _accessibility_items()
		"controls":
			return [
				{"type": "info", "label": "JEEP KEYBOARD: A/D DRIVE · W OR SPACE JUMP · SHIFT/CTRL (R/F) AIM"},
				{"type": "info", "label": "<, M OR T FIRE · S AUTO-FIRE"},
				{"type": "info", "label": "HELI KEYBOARD: ARROWS FLY · RIGHT CTRL FIRE · RIGHT SHIFT AUTO-FIRE"},
				{"type": "info", "label": "JEEP PAD: STICK/DPAD MOVE · A/LT/DPAD-UP JUMP · LB/RB OR R-STICK AIM"},
				{"type": "info", "label": "JEEP PAD: RT/X FIRE · Y AUTO-FIRE"},
				{"type": "info", "label": "HELI PAD: STICK/DPAD FLY · RT/X FIRE · Y AUTO-FIRE"},
				{"type": "info", "label": "NEW GAME > PLAYERS: CHOOSE 1/2 PLAYERS, VEHICLES AND CONTROLLERS"},
				{"type": "info", "label": "F1/F2 ASSIGN PAD · F3/F4 FORCE KEYBOARD · ESC/START MENU"},
				{"type": "info", "label": "OUT PLAYER: RELEASE THEN PRESS FIRE TO CONTINUE WITHIN 10S"},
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
				{"type": "value", "id": "player_fire_volume", "label": "Player Fire Volume: %s" % Settings.player_fire_volume_label()},
				{"type": "info", "label": "Player fire volume is relative to SFX Volume and covers Jeep cannon and Heli weapons."},
				{"type": "back", "label": "Back"},
			]
		"highscores":
			return [
				{"type": "back", "label": "Back"},
			]
	return []


func _accessibility_items() -> Array:
	var locked := Settings.accessibility_locked
	var enabled := Settings.accessibility_mode
	var items := []
	items.append({
		"type": "value",
		"id": "accessibility_mode",
		"label": "Use Accessibility Mode: %s" % Settings.accessibility_mode_label(),
		"disabled": locked,
	})
	items.append({"type": "info", "label": "ENABLING ACCESSIBILITY MODE DISABLES ALL SCORES AND HIGHSCORES."})
	items.append({
		"type": "value",
		"id": "player_damage_modifier",
		"label": "Player Damage Modifier: %s" % Settings.player_damage_modifier_label(),
		"disabled": locked or not enabled,
	})
	items.append({
		"type": "value",
		"id": "player_start_lives",
		"label": "Player Start Lives: %s" % Settings.player_start_lives_label(),
		"disabled": locked or not enabled,
	})
	items.append({"type": "info", "label": "Disabling Accessibility Mode resets these values to x1.0 and 3 lives."})
	if locked:
		items.append({"type": "info", "label": "LOCKED: accessibility settings cannot be changed during a run."})
	items.append({"type": "back", "label": "Back"})
	return items


func get_game_setup() -> Dictionary:
	var players := []
	for i in _player_count:
		var controller: Dictionary = _controllers[i]
		players.append({
			"vehicle": _vehicles[i],
			"pad_device": int(controller.get("device", -1)) if controller.get("kind", "keyboard") == "joy" else -1,
		})
	var setup := {"mode": _mode_id, "players": players}
	if _mode_id == "level_select":
		setup["level_id"] = _selected_level_id
	else:
		setup["campaign_id"] = _selected_campaign_id
	return setup


func _players_items() -> Array:
	var items := []
	items.append({
		"type": "roster_value",
		"id": "players",
		"badge": "",
		"field": "PLAYERS",
		"value": str(_player_count),
		"value_color": COLOR_INACTIVE,
	})
	if _mode_id == "level_select":
		var level := LevelCatalog.get_level(_selected_level_id)
		var level_name := level.display_name if level != null else _selected_level_id
		items.append({"type": "info", "label": "LEVEL: %s" % level_name.to_upper()})
	elif _selected_campaign_id != "":
		var campaign := CustomCampaignCatalog.get_campaign(_selected_campaign_id) if _selected_campaign_id != CampaignCatalog.DEFAULT_CAMPAIGN_ID else CampaignCatalog.get_campaign(_selected_campaign_id)
		var campaign_name := str(campaign.get("display_name", _selected_campaign_id))
		items.append({"type": "info", "label": "CAMPAIGN: %s" % campaign_name.to_upper()})
	for i in _player_count:
		var prefix := "p%d_" % (i + 1)
		var vehicle: String = _vehicles[i]
		var vehicle_color: Color = VEHICLE_COLORS.get(vehicle, COLOR_INACTIVE)
		items.append({
			"type": "roster_value",
			"id": prefix + "vehicle",
			"badge": "P%d" % (i + 1),
			"badge_color": vehicle_color,
			"field": "VEHICLE",
			"value": GameModes.vehicle_label(vehicle),
			"value_color": vehicle_color,
		})
		items.append({
			"type": "roster_value",
			"id": prefix + "controller",
			"badge": "",
			"field": "CONTROLLER",
			"value": _controller_label(i),
			"value_color": COLOR_INACTIVE,
		})
	items.append({"type": "action", "id": "start_game", "label": "START GAME"})
	items.append({"type": "back", "label": "Back"})
	return items


func _enter_players(mode_id := GameModes.DEFAULT_MODE, level_id := "", campaign_id := "") -> void:
	_mode_id = mode_id
	_mode = GameModes.get_mode(_mode_id)
	_selected_level_id = level_id if _mode_id == "level_select" else ""
	_selected_campaign_id = ""
	if _mode_id != "level_select":
		_selected_campaign_id = campaign_id if campaign_id != "" else CampaignCatalog.DEFAULT_CAMPAIGN_ID
	_roster_notice = ""
	_load_crew()
	var saved := not Settings.get_crew().is_empty()
	_selection["players"] = _item_index("start_game") if saved else _item_index("p1_vehicle")


func _item_index(item_id: String) -> int:
	var items := _items_for("players")
	for i in items.size():
		if str(items[i].get("id", "")) == item_id:
			return i
	return 0


func _load_crew() -> void:
	var pads := Input.get_connected_joypads()
	var saved := Settings.get_crew()
	if saved.is_empty():
		_player_count = 1
		_vehicles = ["heli", "jeep"]
		_controllers = [
			_joy_entry(int(pads[0]), pads) if pads.size() > 0 else {"kind": "keyboard"},
			_joy_entry(int(pads[1]), pads) if pads.size() > 1 else {"kind": "keyboard"},
		]
		return

	_player_count = clampi(
		int(saved.get("player_count", 1)),
		int(_mode["min_players"]),
		int(_mode["max_players"])
	)
	_vehicles = ["heli", "jeep"]
	var saved_vehicles = saved.get("vehicles", [])
	if typeof(saved_vehicles) == TYPE_ARRAY:
		for i in mini(2, saved_vehicles.size()):
			var vehicle := str(saved_vehicles[i])
			if _is_vehicle_allowed(vehicle):
				_vehicles[i] = vehicle
	_apply_vehicle_constraints()

	_controllers = [{"kind": "keyboard"}, {"kind": "keyboard"}]
	var saved_controllers = saved.get("controllers", [])
	var used: Array = []
	var missing := PackedStringArray()
	for i in 2:
		var spec: Dictionary = {"kind": "keyboard"}
		if typeof(saved_controllers) == TYPE_ARRAY and i < saved_controllers.size() and typeof(saved_controllers[i]) == TYPE_DICTIONARY:
			spec = saved_controllers[i]
		var resolved := _resolve_controller(spec, pads, used)
		var controller: Dictionary = resolved["controller"]
		_controllers[i] = controller
		if controller.get("kind") == "joy":
			used.append(int(controller["device"]))
		if i < _player_count and bool(resolved.get("fallback", false)):
			missing.append("P%d" % (i + 1))
	if not missing.is_empty():
		_roster_notice = "%s CONTROLLER NOT CONNECTED — USING KEYBOARD" % " & ".join(missing)


func _is_vehicle_allowed(vehicle: String) -> bool:
	return (_mode.get("vehicles", []) as Array).has(vehicle)


func _apply_vehicle_constraints() -> void:
	var allowed: Array = _mode.get("vehicles", [])
	if allowed.is_empty():
		return
	for i in 2:
		if not _is_vehicle_allowed(_vehicles[i]):
			_vehicles[i] = str(allowed[0])
	if _player_count <= 1 or not bool(_mode.get("distinct_vehicles", false)):
		return
	if _vehicles[0] == _vehicles[1]:
		for option in allowed:
			if str(option) != _vehicles[1]:
				_vehicles[1] = str(option)
				break


func _resolve_controller(spec: Dictionary, pads: Array, used: Array) -> Dictionary:
	if str(spec.get("kind", "keyboard")) != "joy":
		return {"controller": {"kind": "keyboard"}, "fallback": false}
	var prefer_order := int(spec.get("order", -1))
	var saved_guid := str(spec.get("guid", ""))
	var saved_name := str(spec.get("name", ""))
	if prefer_order >= 0 and prefer_order < pads.size():
		var preferred := int(pads[prefer_order])
		if not used.has(preferred) and _pad_matches(preferred, saved_guid, saved_name):
			return {"controller": _joy_entry(preferred, pads), "fallback": false}
	for device in pads:
		var candidate := int(device)
		if used.has(candidate):
			continue
		if _pad_matches(candidate, saved_guid, saved_name):
			return {"controller": _joy_entry(candidate, pads), "fallback": false}
	return {"controller": {"kind": "keyboard"}, "fallback": true}


func _pad_matches(device: int, saved_guid: String, saved_name: String) -> bool:
	if saved_guid != "":
		return Input.get_joy_guid(device) == saved_guid
	return saved_name != "" and Input.get_joy_name(device) == saved_name


func _joy_entry(device: int, pads: Array) -> Dictionary:
	return {
		"kind": "joy",
		"device": device,
		"guid": Input.get_joy_guid(device),
		"name": Input.get_joy_name(device),
		"order": pads.find(device),
	}


func _controller_label(index: int) -> String:
	var controller: Dictionary = _controllers[index]
	if str(controller.get("kind", "keyboard")) != "joy":
		var keys := "WASD" if _vehicles[index] == "jeep" else "ARROWS"
		return "KEYBOARD (%s)" % keys
	var pads := Input.get_connected_joypads()
	var device := int(controller.get("device", -1))
	var order := pads.find(device)
	if order < 0:
		return "DISCONNECTED"
	var pad_name := _short_pad_name(Input.get_joy_name(device))
	if pad_name == "":
		return "PAD %d" % (order + 1)
	return "PAD %d · %s" % [order + 1, pad_name]


func _short_pad_name(raw: String) -> String:
	var cleaned := raw.strip_edges().to_upper()
	if cleaned.length() > 22:
		cleaned = cleaned.substr(0, 21).strip_edges() + "..."
	return cleaned


func _adjust_players_value(item_id: String, direction: int) -> void:
	match item_id:
		"players":
			_change_player_count(direction)
		"p1_vehicle":
			_change_vehicle(0, direction)
		"p1_controller":
			_change_controller(0, direction)
		"p2_vehicle":
			_change_vehicle(1, direction)
		"p2_controller":
			_change_controller(1, direction)


func _change_player_count(direction: int) -> void:
	var min_players := int(_mode["min_players"])
	var max_players := int(_mode["max_players"])
	if max_players <= min_players:
		return
	var next := min_players + wrapi(_player_count + direction - min_players, 0, max_players - min_players + 1)
	if next == _player_count:
		return
	var adding_player := next > _player_count
	_player_count = next
	_apply_vehicle_constraints()
	if adding_player:
		_ensure_second_controller()
	_roster_notice = ""


func _ensure_second_controller() -> void:
	var pads := Input.get_connected_joypads()
	var used := _used_devices(1)
	var current: Dictionary = _controllers[1]
	if current.get("kind", "keyboard") == "joy":
		var current_device := int(current.get("device", -1))
		if pads.has(current_device) and not used.has(current_device):
			return
	for device in pads:
		var candidate := int(device)
		if not used.has(candidate):
			_controllers[1] = _joy_entry(candidate, pads)
			return
	_controllers[1] = {"kind": "keyboard"}


func _used_devices(exclude_index: int) -> Array:
	var used := []
	for i in _player_count:
		if i == exclude_index or i >= _controllers.size():
			continue
		var controller: Dictionary = _controllers[i]
		if controller.get("kind", "keyboard") == "joy":
			used.append(int(controller.get("device", -1)))
	return used


func _change_vehicle(index: int, direction: int) -> void:
	var options: Array = _mode.get("vehicles", [])
	if options.is_empty():
		return
	var current: String = _vehicles[index]
	var pos := options.find(current)
	if pos < 0:
		pos = 0
	var next_vehicle := str(options[wrapi(pos + direction, 0, options.size())])
	if next_vehicle == current:
		return
	var old_vehicle := current
	_vehicles[index] = next_vehicle
	if _player_count > 1 and bool(_mode.get("distinct_vehicles", false)):
		for other in _player_count:
			if other != index and _vehicles[other] == next_vehicle:
				_vehicles[other] = old_vehicle


func _controller_options(index: int) -> Array:
	var pads := Input.get_connected_joypads()
	var options := []
	var shared_keyboard := bool(_mode.get("shared_keyboard", true))
	var other_uses_keyboard := false
	for other in _player_count:
		if other != index and _controllers[other].get("kind", "keyboard") == "keyboard":
			other_uses_keyboard = true
			break
	if shared_keyboard or not other_uses_keyboard:
		options.append({"kind": "keyboard"})
	for device in pads:
		options.append(_joy_entry(int(device), pads))
	return options


func _change_controller(index: int, direction: int) -> void:
	var options := _controller_options(index)
	if options.is_empty():
		return
	var current_index := _controller_option_index(options, index)
	var next_index := wrapi(current_index + direction, 0, options.size())
	if next_index == current_index:
		return
	var chosen: Dictionary = options[next_index].duplicate(true)
	var old: Dictionary = _controllers[index].duplicate(true)
	if chosen.get("kind") == "joy":
		for other in _player_count:
			if other == index:
				continue
			var other_controller: Dictionary = _controllers[other]
			if other_controller.get("kind") == "joy" and int(other_controller.get("device", -2)) == int(chosen.get("device", -1)):
				_controllers[other] = old
				break
		_controllers[index] = chosen
		_rumble(int(chosen["device"]))
	else:
		_controllers[index] = {"kind": "keyboard"}


func _controller_option_index(options: Array, index: int) -> int:
	var current: Dictionary = _controllers[index]
	for i in options.size():
		var option: Dictionary = options[i]
		if option.get("kind") != current.get("kind", "keyboard"):
			continue
		if option.get("kind") == "keyboard":
			return i
		if int(option.get("device", -1)) == int(current.get("device", -2)):
			return i
	return 0


func _rumble(device: int) -> void:
	if device >= 0:
		Input.start_joy_vibration(device, 0.4, 0.4, 0.15)


func _crew_to_save() -> Dictionary:
	var controllers := []
	var pads := Input.get_connected_joypads()
	for i in 2:
		var controller: Dictionary = _controllers[i]
		if controller.get("kind", "keyboard") == "joy":
			var device := int(controller.get("device", -1))
			controllers.append({
				"kind": "joy",
				"guid": Input.get_joy_guid(device),
				"name": Input.get_joy_name(device),
				"order": pads.find(device),
			})
		else:
			controllers.append({"kind": "keyboard"})
	return {
		"mode": _mode_id,
		"player_count": _player_count,
		"vehicles": _vehicles.duplicate(),
		"controllers": controllers,
	}


func _legend_text() -> String:
	var lines := PackedStringArray()
	var has_jeep := false
	var has_heli := false
	for i in _player_count:
		if _vehicles[i] == "jeep":
			has_jeep = true
		elif _vehicles[i] == "heli":
			has_heli = true
	if has_jeep:
		lines.append("JEEP: A/D DRIVE · W OR SPACE JUMP · SHIFT/CTRL AIM · <, M OR T FIRE · S AUTO-FIRE")
	if has_heli:
		lines.append("HELI: ARROWS FLY · RIGHT CTRL FIRE · RIGHT SHIFT AUTO-FIRE")
	return "\n".join(lines)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	if not _active:
		return
	if _page() != "players":
		return
	var pads := Input.get_connected_joypads()
	var disconnected := PackedStringArray()
	for i in 2:
		var controller: Dictionary = _controllers[i]
		if controller.get("kind", "keyboard") != "joy":
			continue
		if not pads.has(int(controller.get("device", -1))):
			_controllers[i] = {"kind": "keyboard"}
			if i < _player_count:
				disconnected.append("P%d" % (i + 1))
	_roster_notice = ""
	if not disconnected.is_empty():
		_roster_notice = "%s CONTROLLER DISCONNECTED — USING KEYBOARD" % " & ".join(disconnected)
	_refresh()


func _refresh() -> void:
	for child in _items_box.get_children():
		child.free()

	var page := _page()
	var is_players := page == "players"
	var items := _items_for(page)
	_index = clampi(_index, 0, maxi(items.size() - 1, 0))
	if is_players:
		_title.text = "PLAYERS  ·  %s" % str(_mode.get("title", "Classic")).to_upper()
	else:
		_title.text = PAGE_TITLES.get(page, "SUPER TWIN RAID")
	_items_box.add_theme_constant_override("separation", 2 if is_players else 4)

	_highscores_box.visible = page == "highscores"
	for child in _highscores_box.get_children():
		child.free()
	if _highscores_box.visible:
		_build_highscores()

	_notice.visible = is_players and _roster_notice != ""
	_notice.text = _roster_notice if _notice.visible else ""
	_accessibility_note.text = Settings.accessibility_status_text()
	_accessibility_note.visible = _accessibility_note.text != ""
	_accessibility_note.add_theme_color_override(
		"font_color", Color(1.0, 0.55, 0.35, 1.0) if Settings.accessibility_mode else COLOR_INFO
	)
	_legend.visible = is_players
	_legend.text = _legend_text() if is_players else ""
	_hint.text = PLAYERS_HINT if is_players else _default_hint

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
	if item["type"] == "roster_value":
		return _make_roster_row(item, active, page, row_index)
	if page == "players" and (item["type"] == "action" or item["type"] == "back"):
		return _make_compact_row(item, active, page, row_index)
	var disabled := bool(item.get("disabled", false))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(240, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _active_style if active and not disabled else _inactive_style)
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
		if disabled:
			label.add_theme_color_override("font_color", COLOR_DISABLED)
		else:
			label.add_theme_color_override("font_color", COLOR_ACTIVE if active else COLOR_INACTIVE)
	else:
		label.text = ("> " if active else "   ") + text
		label.add_theme_font_size_override("font_size", 20)
		if disabled:
			label.add_theme_color_override("font_color", COLOR_DISABLED)
		else:
			label.add_theme_color_override("font_color", COLOR_ACTIVE if active else COLOR_INACTIVE)
	panel.add_child(label)
	return panel


func _make_compact_row(item: Dictionary, active: bool, page: String, row_index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(ROSTER_ROW_WIDTH, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _roster_active_style if active else _roster_inactive_style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_entered.connect(_on_row_hover.bind(row_index, page))
	panel.gui_input.connect(_on_row_gui_input.bind(row_index, page))

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = ("> " if active else "   ") + str(item["label"])
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", COLOR_ACTIVE if active else COLOR_INACTIVE)
	panel.add_child(label)
	return panel


func _make_roster_row(item: Dictionary, active: bool, page: String, row_index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(ROSTER_ROW_WIDTH, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _roster_active_style if active else _roster_inactive_style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_entered.connect(_on_row_hover.bind(row_index, page))
	panel.gui_input.connect(_on_row_gui_input.bind(row_index, page))

	var columns := HBoxContainer.new()
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override("separation", 10)
	panel.add_child(columns)

	var badge := Label.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.text = str(item.get("badge", ""))
	badge.custom_minimum_size = Vector2(28, 0)
	badge.add_theme_font_size_override("font_size", 16)
	badge.add_theme_color_override("font_color", item.get("badge_color", COLOR_INFO))
	columns.add_child(badge)

	var field := Label.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.text = str(item.get("field", ""))
	field.custom_minimum_size = Vector2(104, 0)
	field.add_theme_font_size_override("font_size", 14)
	field.add_theme_color_override("font_color", COLOR_ACTIVE if active else COLOR_INFO)
	columns.add_child(field)

	var value := Label.new()
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.text = "< %s >" % str(item.get("value", ""))
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.clip_text = true
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.add_theme_font_size_override("font_size", 16)
	value.add_theme_color_override("font_color", COLOR_ACTIVE if active else item.get("value_color", COLOR_INACTIVE))
	columns.add_child(value)
	return panel


func _on_row_gui_input(event: InputEvent, row_index: int, page: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_on_row_clicked(row_index, page)
