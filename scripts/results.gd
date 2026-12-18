class_name ResultsScreen
extends CanvasLayer

signal continue_requested
signal menu_requested

const KILL_ROWS := [
	["crash_heli", "CRASH HELI"],
	["turret", "TURRET"],
	["missile_turret", "MISSILE TURRET"],
	["guided_missile", "GUIDED MISSILE"],
	["boss", "BOSS"],
]
const INPUT_BLOCK := 0.35

@onready var _title: Label = $Layout/Title
@onready var _body: VBoxContainer = $Layout/Body
@onready var _hint: Label = $Layout/Hint

var _active := false
var _allow_continue := false
var _input_block := 0.0


func _ready() -> void:
	visible = false


func show_results(data: Dictionary) -> void:
	_active = true
	visible = true
	_input_block = INPUT_BLOCK
	_allow_continue = bool(data.get("allow_continue", false))
	var victory := bool(data.get("victory", false))
	_title.text = "YOU BEAT THE GAME" if victory else "YOU ARE DEAD"
	_title.add_theme_color_override(
		"font_color", Color(1.0, 0.88, 0.4) if victory else Color(0.95, 0.35, 0.3)
	)
	_populate(data)
	if _allow_continue:
		_hint.text = "ENTER / A: CONTINUE (%d LEFT)      ANY OTHER KEY: MAIN MENU" % int(
			data.get("continues_left", 0)
		)
	else:
		_hint.text = "PRESS ANY KEY TO RETURN TO MAIN MENU"


func hide_results() -> void:
	_active = false
	visible = false


func _process(delta: float) -> void:
	if _input_block > 0.0:
		_input_block -= delta


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _input_block > 0.0:
		return
	if _allow_continue and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		continue_requested.emit()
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
		menu_requested.emit()


func _populate(data: Dictionary) -> void:
	for child in _body.get_children():
		child.free()
	var shared := Label.new()
	shared.text = "CONTINUES USED  %d" % int(data.get("continues_used", 0))
	shared.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shared.add_theme_font_size_override("font_size", 12)
	shared.add_theme_color_override("font_color", Color(0.75, 0.8, 0.86, 0.9))
	_body.add_child(shared)
	var columns := HBoxContainer.new()
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_theme_constant_override("separation", 44)
	columns.add_child(_make_column("JEEP", data.get("jeep", {}), Color(0.78, 0.9, 0.72)))
	columns.add_child(_make_column("HELI", data.get("heli", {}), Color(0.78, 0.88, 0.96)))
	_body.add_child(columns)


func _make_column(title: String, stats: Dictionary, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(220, 0)
	box.add_theme_constant_override("separation", 2)
	var header := Label.new()
	header.text = title
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", color)
	box.add_child(header)
	box.add_child(_row("SCORE", "%06d" % int(stats.get("score", 0))))
	box.add_child(_row("LIVES LOST", str(int(stats.get("lives_lost", 0)))))
	box.add_child(_row("BONUS LIVES COLLECTED", str(int(stats.get("bonus_lives_collected", 0)))))
	var kills: Dictionary = stats.get("kills", {})
	for kill_row in KILL_ROWS:
		box.add_child(_row(kill_row[1], str(int(kills.get(kill_row[0], 0)))))
	return box


func _row(label: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_color", Color(0.72, 0.77, 0.82, 0.9))
	var value_label := Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 11)
	value_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))
	row.add_child(name_label)
	row.add_child(value_label)
	return row
