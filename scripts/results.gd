class_name ResultsScreen
extends CanvasLayer

signal menu_requested
signal level_dismissed

const KILL_ROWS := [
	["crash_heli", "CRASH HELI"],
	["turret", "TURRET"],
	["missile_turret", "MISSILE TURRET"],
	["guided_missile", "GUIDED MISSILE"],
	["strafer", "STRAFER"],
	["strafer_missile", "STRAFER MISSILE"],
	["crash_tank", "CRASH TANK"],
	["ground_mine", "GROUND MINE"],
	["air_mine", "AIR MINE"],
	["silo_missile", "SILO MISSILE"],
	["charged_battery", "CHARGED BATTERY"],
	["flak_turret", "FLAK TURRET"],
	["attack_heli_unguided", "ATTACK HELI (U)"],
	["attack_heli_guided", "ATTACK HELI (G)"],
	["tank_unguided", "TANK (U)"],
	["tank_guided", "TANK (G)"],
	["spinner", "SPINNER"],
	["attack_jet", "ATTACK JET"],
	["snake_heli", "SNAKE HELI"],
	["boss", "BOSS"],
]
const INPUT_BLOCK := 0.35

@onready var _title: Label = $Layout/Title
@onready var _subtitle: Label = $Layout/Subtitle
@onready var _body: VBoxContainer = $Layout/Body
@onready var _hint: Label = $Layout/Hint

var _active := false
var _is_level_screen := false
var _input_block := 0.0


func _ready() -> void:
	visible = false


func show_results(data: Dictionary) -> void:
	_active = true
	_is_level_screen = false
	visible = true
	_input_block = INPUT_BLOCK
	var victory := bool(data.get("victory", false))
	_title.text = "YOU BEAT THE GAME" if victory else "YOU ARE DEAD"
	_title.add_theme_color_override(
		"font_color", Color(1.0, 0.88, 0.4) if victory else Color(0.95, 0.35, 0.3)
	)
	_subtitle.visible = false
	_populate(data)
	_hint.text = str(data.get("hint", "PRESS ANY KEY TO RETURN TO MAIN MENU"))


func show_level_complete(data: Dictionary) -> void:
	_active = true
	_is_level_screen = true
	visible = true
	_input_block = INPUT_BLOCK
	var level_number := int(data.get("level_number", int(data.get("level_index", 0)) + 1))
	_title.text = "LEVEL %d COMPLETE" % level_number
	_title.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	_subtitle.text = str(data.get("level_name", "")).to_upper()
	_subtitle.visible = true
	_populate(data)
	var next_name := str(data.get("next_level_name", ""))
	if next_name != "":
		_hint.text = "Now approaching: %s\nPRESS ANY KEY TO CONTINUE" % next_name
	else:
		_hint.text = str(data.get("dismiss_hint", "PRESS ANY KEY TO CONTINUE"))


func hide_results() -> void:
	_active = false
	visible = false


func _process(delta: float) -> void:
	if _input_block > 0.0:
		_input_block -= delta


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _input_block > 0.0:
		return
	var pressed := false
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = true
	elif event is InputEventJoypadButton and event.pressed:
		pressed = true
	elif event is InputEventMouseButton and event.pressed:
		pressed = true
	if pressed:
		get_viewport().set_input_as_handled()
		if _is_level_screen:
			level_dismissed.emit()
		else:
			menu_requested.emit()


func _populate(data: Dictionary) -> void:
	for child in _body.get_children():
		child.free()
	var shared := Label.new()
	shared.text = "%s  %d" % [
		str(data.get("shared_label", "CONTINUES USED")),
		int(data.get("continues_used", 0)),
	]
	shared.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shared.add_theme_font_size_override("font_size", 11)
	shared.add_theme_color_override("font_color", Color(0.75, 0.8, 0.86, 0.9))
	_body.add_child(shared)
	var active: Array = data.get("active_vehicles", ["jeep", "heli"])
	if active.is_empty():
		active = ["jeep", "heli"]
	var columns := HBoxContainer.new()
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_theme_constant_override("separation", 44)
	if active.has("jeep"):
		columns.add_child(_make_column("JEEP", data.get("jeep", {}), Color(0.78, 0.9, 0.72)))
	if active.has("heli"):
		columns.add_child(_make_column("HELI", data.get("heli", {}), Color(0.78, 0.88, 0.96)))
	_body.add_child(columns)


func _make_column(title: String, stats: Dictionary, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(220, 0)
	box.add_theme_constant_override("separation", 1)
	var header := Label.new()
	header.text = title
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", color)
	box.add_child(header)
	box.add_child(_row("SCORE", "%06d" % int(stats.get("score", 0))))
	box.add_child(_row("LIVES LOST", str(int(stats.get("lives_lost", 0)))))
	box.add_child(_row("BONUS LIVES COLLECTED", str(int(stats.get("bonus_lives_collected", 0)))))
	var kills: Dictionary = stats.get("kills", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 1)
	for kill_row in KILL_ROWS:
		grid.add_child(_kill_cell(kill_row[1], str(int(kills.get(kill_row[0], 0)))))
	box.add_child(grid)
	return box


func _kill_cell(label: String, value: String) -> HBoxContainer:
	var cell := _row(label, value)
	cell.custom_minimum_size = Vector2(112, 0)
	for child in cell.get_children():
		if child is Label:
			child.add_theme_font_size_override("font_size", 9)
	return cell


func _row(label: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.add_theme_color_override("font_color", Color(0.72, 0.77, 0.82, 0.9))
	var value_label := Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 10)
	value_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))
	row.add_child(name_label)
	row.add_child(value_label)
	return row
