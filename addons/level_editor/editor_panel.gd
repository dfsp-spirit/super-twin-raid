@tool
extends Control

const LEVELS_DIR := "res://levels"
const TimelineScript := preload("res://addons/level_editor/level_timeline.gd")

var _definition: LevelDefinition
var _current_path := ""
var _file_paths: Array[String] = []
var _selected_event := -1
var _selected_segment := -1
var _selected_ambient := -1
var _updating_ui := false
var _load_errors: Array = []

var _level_select: OptionButton
var _status_label: Label
var _errors_label: Label
var _level_id_edit: LineEdit
var _level_name_edit: LineEdit
var _length_spin: SpinBox
var _end_condition_option: OptionButton
var _random_waves_label: Label
var _timeline: Control
var _event_list: ItemList
var _event_count_label: Label
var _event_time_spin: SpinBox
var _event_entity_option: OptionButton
var _event_count_spin: SpinBox
var _event_x_spin: SpinBox
var _event_y_spin: SpinBox
var _event_spacing_x_spin: SpinBox
var _event_spacing_y_spin: SpinBox
var _props_container: VBoxContainer
var _segment_list: ItemList
var _segment_option: OptionButton
var _segment_repeats_spin: SpinBox
var _ambient_list: ItemList
var _ambient_visual_option: OptionButton
var _ambient_scroll_spin: SpinBox
var _ambient_scale_spin: SpinBox
var _ambient_alpha_spin: SpinBox
var _ambient_y_spin: SpinBox


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(900, 380)
	_build_ui()
	_ensure_levels_dir()
	_refresh_file_list()
	if _file_paths.is_empty():
		_new_level()
	else:
		_load_file(_file_paths[0])


func _ensure_levels_dir() -> void:
	var absolute := ProjectSettings.globalize_path(LEVELS_DIR)
	if not DirAccess.dir_exists_absolute(absolute):
		DirAccess.make_dir_recursive_absolute(absolute)


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	root.add_child(top)
	var level_label := Label.new()
	level_label.text = "Level file:"
	top.add_child(level_label)
	_level_select = OptionButton.new()
	_level_select.custom_minimum_size.x = 220.0
	_level_select.item_selected.connect(_on_level_selected)
	top.add_child(_level_select)
	_add_button(top, "Reload", _on_reload_pressed)
	_add_button(top, "New", _new_level)
	_add_button(top, "Save", _save_current)
	_add_button(top, "Playtest", _playtest_current)
	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	top.add_child(_status_label)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(left)

	var timeline_label := Label.new()
	timeline_label.text = "Timeline — click a marker to select, drag horizontally to change time"
	left.add_child(timeline_label)
	var timeline_scroll := ScrollContainer.new()
	timeline_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline_scroll.custom_minimum_size.y = 170.0
	timeline_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	timeline_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	left.add_child(timeline_scroll)
	_timeline = TimelineScript.new()
	_timeline.event_selected.connect(_on_timeline_event_selected)
	_timeline.event_time_changed.connect(_on_timeline_event_time_changed)
	timeline_scroll.add_child(_timeline)

	var event_bar := HBoxContainer.new()
	event_bar.add_theme_constant_override("separation", 6)
	left.add_child(event_bar)
	var events_label := Label.new()
	events_label.text = "Events:"
	event_bar.add_child(events_label)
	_add_button(event_bar, "Add", _add_event)
	_add_button(event_bar, "Duplicate", _duplicate_event)
	_add_button(event_bar, "Delete", _delete_event)
	_event_count_label = Label.new()
	_event_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_event_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	event_bar.add_child(_event_count_label)

	_event_list = ItemList.new()
	_event_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_event_list.custom_minimum_size.y = 80.0
	_event_list.item_selected.connect(_on_event_list_selected)
	left.add_child(_event_list)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 380.0
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right)

	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(tabs)
	tabs.add_child(_build_level_tab())
	tabs.set_tab_title(0, "Level")
	tabs.add_child(_build_event_tab())
	tabs.set_tab_title(1, "Event")
	tabs.add_child(_build_background_tab())
	tabs.set_tab_title(2, "Backgrounds")

	_errors_label = Label.new()
	_errors_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_errors_label.custom_minimum_size.y = 28.0
	root.add_child(_errors_label)


func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _add_grid_row(grid: GridContainer, label_text: String, control: Control) -> void:
	var label := Label.new()
	label.text = label_text
	grid.add_child(label)
	grid.add_child(control)


func _make_spin(min_value: float, max_value: float, step: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = step
	spin.custom_minimum_size.x = 140.0
	return spin


func _build_level_tab() -> Control:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	_level_id_edit = LineEdit.new()
	_level_id_edit.text_changed.connect(_on_level_id_changed)
	_add_grid_row(grid, "ID", _level_id_edit)
	_level_name_edit = LineEdit.new()
	_level_name_edit.text_changed.connect(_on_level_name_changed)
	_add_grid_row(grid, "Display Name", _level_name_edit)
	_length_spin = _make_spin(1.0, 10000.0, 1.0)
	_length_spin.value_changed.connect(_on_length_changed)
	_add_grid_row(grid, "Length (s)", _length_spin)
	_end_condition_option = OptionButton.new()
	_end_condition_option.add_item("Duration")
	_end_condition_option.set_item_metadata(0, "duration")
	_end_condition_option.add_item("Boss Defeated")
	_end_condition_option.set_item_metadata(1, "boss_defeated")
	_end_condition_option.item_selected.connect(_on_end_condition_selected)
	_add_grid_row(grid, "End Condition", _end_condition_option)
	_random_waves_label = Label.new()
	_random_waves_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_random_waves_label)
	return box


func _build_event_tab() -> Control:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	_event_time_spin = _make_spin(0.0, 10000.0, 0.1)
	_event_time_spin.value_changed.connect(_on_event_numeric_changed.bind("time"))
	_add_grid_row(grid, "Time (s)", _event_time_spin)
	_event_entity_option = OptionButton.new()
	for entity_id in LevelEntityCatalog.entity_ids():
		var index := _event_entity_option.item_count
		_event_entity_option.add_item(LevelEntityCatalog.display_name(str(entity_id)))
		_event_entity_option.set_item_metadata(index, str(entity_id))
	_event_entity_option.custom_minimum_size.x = 180.0
	_event_entity_option.item_selected.connect(_on_event_entity_selected)
	_add_grid_row(grid, "Entity", _event_entity_option)
	_event_count_spin = _make_spin(1.0, 99.0, 1.0)
	_event_count_spin.value_changed.connect(_on_event_numeric_changed.bind("count"))
	_add_grid_row(grid, "Count", _event_count_spin)
	_event_x_spin = _make_spin(-2000.0, 2000.0, 1.0)
	_event_x_spin.value_changed.connect(_on_event_numeric_changed.bind("x"))
	_add_grid_row(grid, "X (spawn)", _event_x_spin)
	_event_y_spin = _make_spin(-500.0, 500.0, 1.0)
	_event_y_spin.value_changed.connect(_on_event_numeric_changed.bind("y"))
	_add_grid_row(grid, "Y", _event_y_spin)
	_event_spacing_x_spin = _make_spin(0.0, 2000.0, 1.0)
	_event_spacing_x_spin.value_changed.connect(_on_event_numeric_changed.bind("spacing_x"))
	_add_grid_row(grid, "Spacing X", _event_spacing_x_spin)
	_event_spacing_y_spin = _make_spin(-1000.0, 1000.0, 1.0)
	_event_spacing_y_spin.value_changed.connect(_on_event_numeric_changed.bind("spacing_y"))
	_add_grid_row(grid, "Spacing Y", _event_spacing_y_spin)
	var props_label := Label.new()
	props_label.text = "Editable properties"
	box.add_child(props_label)
	_props_container = VBoxContainer.new()
	_props_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_props_container)
	return box


func _build_background_tab() -> Control:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var segments_label := Label.new()
	segments_label.text = "Background segments (ordered)"
	box.add_child(segments_label)
	_segment_list = ItemList.new()
	_segment_list.custom_minimum_size.y = 70.0
	_segment_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_segment_list.item_selected.connect(_on_segment_list_selected)
	box.add_child(_segment_list)
	var segment_fields := HBoxContainer.new()
	box.add_child(segment_fields)
	_segment_option = OptionButton.new()
	for background_id in BackgroundCatalog.background_ids():
		var index := _segment_option.item_count
		_segment_option.add_item(BackgroundCatalog.background_display_name(str(background_id)))
		_segment_option.set_item_metadata(index, str(background_id))
	_segment_option.item_selected.connect(_on_segment_background_selected)
	segment_fields.add_child(_segment_option)
	_segment_repeats_spin = _make_spin(1.0, 10000.0, 1.0)
	_segment_repeats_spin.value_changed.connect(_on_segment_repeats_changed)
	segment_fields.add_child(_segment_repeats_spin)
	var segment_buttons := HBoxContainer.new()
	box.add_child(segment_buttons)
	_add_button(segment_buttons, "Add Segment", _add_segment)
	_add_button(segment_buttons, "Remove", _remove_segment)
	_add_button(segment_buttons, "Up", _move_segment_up)
	_add_button(segment_buttons, "Down", _move_segment_down)

	var ambient_label := Label.new()
	ambient_label.text = "Persistent ambient layers"
	box.add_child(ambient_label)
	_ambient_list = ItemList.new()
	_ambient_list.custom_minimum_size.y = 70.0
	_ambient_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ambient_list.item_selected.connect(_on_ambient_list_selected)
	box.add_child(_ambient_list)
	var ambient_fields := HBoxContainer.new()
	box.add_child(ambient_fields)
	_ambient_visual_option = OptionButton.new()
	for visual_id in BackgroundCatalog.ambient_visual_ids():
		var index := _ambient_visual_option.item_count
		_ambient_visual_option.add_item(BackgroundCatalog.ambient_display_name(str(visual_id)))
		_ambient_visual_option.set_item_metadata(index, str(visual_id))
	_ambient_visual_option.item_selected.connect(_on_ambient_visual_selected)
	ambient_fields.add_child(_ambient_visual_option)
	_ambient_scroll_spin = _make_spin(0.0, 5.0, 0.05)
	_ambient_scroll_spin.value_changed.connect(_on_ambient_numeric_changed.bind("scroll_scale"))
	ambient_fields.add_child(_ambient_scroll_spin)
	_ambient_scale_spin = _make_spin(0.1, 5.0, 0.05)
	_ambient_scale_spin.value_changed.connect(_on_ambient_numeric_changed.bind("scale"))
	ambient_fields.add_child(_ambient_scale_spin)
	_ambient_alpha_spin = _make_spin(0.0, 1.0, 0.05)
	_ambient_alpha_spin.value_changed.connect(_on_ambient_numeric_changed.bind("alpha"))
	ambient_fields.add_child(_ambient_alpha_spin)
	_ambient_y_spin = _make_spin(-360.0, 360.0, 1.0)
	_ambient_y_spin.value_changed.connect(_on_ambient_numeric_changed.bind("y"))
	ambient_fields.add_child(_ambient_y_spin)
	var ambient_buttons := HBoxContainer.new()
	box.add_child(ambient_buttons)
	_add_button(ambient_buttons, "Add Ambient", _add_ambient)
	_add_button(ambient_buttons, "Remove", _remove_ambient)
	return box


func _refresh_file_list(select_path := "") -> void:
	var dir := DirAccess.open(LEVELS_DIR)
	_file_paths = []
	if dir != null:
		for file_name in dir.get_files():
			if file_name.ends_with(".json"):
				_file_paths.append("%s/%s" % [LEVELS_DIR, file_name])
	_file_paths.sort()
	_updating_ui = true
	_level_select.clear()
	for i in _file_paths.size():
		var path := _file_paths[i]
		_level_select.add_item(path.get_file().get_basename())
		_level_select.set_item_metadata(i, path)
	if not select_path.is_empty() and _file_paths.has(select_path):
		_level_select.select(_file_paths.find(select_path))
	elif _file_paths.has(_current_path):
		_level_select.select(_file_paths.find(_current_path))
	elif _level_select.item_count > 0:
		_level_select.select(0)
	_updating_ui = false


func _on_level_selected(index: int) -> void:
	if _updating_ui:
		return
	var path := str(_level_select.get_item_metadata(index))
	_load_file(path)


func _on_reload_pressed() -> void:
	if _current_path.is_empty():
		_status("No file to reload")
		return
	_load_file(_current_path)


func _load_file(path: String) -> void:
	var parsed := LevelJson.parse_file(path)
	if parsed["definition"] == null:
		_load_errors = parsed["errors"]
		_update_validation()
		_status("Failed to load %s" % path)
		return
	_definition = parsed["definition"]
	_current_path = path
	_load_errors = parsed["errors"]
	_selected_event = -1
	_selected_segment = -1
	_selected_ambient = -1
	_populate_all()
	_status("Loaded %s" % path)


func _new_level() -> void:
	_definition = LevelDefinition.new()
	_definition.id = "new_level"
	_definition.display_name = "New Level"
	_definition.length = 60.0
	_definition.end_condition = LevelDefinition.EndCondition.DURATION
	_definition.background_segments = [{"id": "green_hills", "repeats": 4}]
	_definition.ambient_layers = [
		{"visual": "clouds", "scroll_scale": 0.2, "scale": 1.0, "alpha": 0.7, "y": -80.0},
	]
	_definition.events = []
	_current_path = ""
	_load_errors = []
	_selected_event = -1
	_selected_segment = -1
	_selected_ambient = -1
	_populate_all()
	_status("New level (not saved)")


func _save_current() -> bool:
	if _definition == null:
		return false
	var level_id := _definition.id.strip_edges()
	var path := "%s/%s.json" % [LEVELS_DIR, level_id]
	var result := LevelJson.save_file(path, _definition)
	if not result["ok"]:
		_load_errors = result["errors"]
		_update_validation()
		_status("Save failed — fix validation errors first")
		return false
	_current_path = path
	_load_errors = []
	_refresh_file_list(path)
	_update_validation()
	_status("Saved %s" % path)
	return true


func _playtest_current() -> void:
	if not _save_current():
		return
	var level_id := _definition.id.strip_edges()
	var executable := OS.get_executable_path()
	var project_dir := ProjectSettings.globalize_path("res://")
	var args := ["--path", project_dir, "--", "--playtest-level", level_id]
	var pid := OS.create_process(executable, args)
	if pid <= 0:
		_status("Failed to launch playtest")
	else:
		_status("Launched playtest for %s" % level_id)


func _populate_all() -> void:
	if _definition == null:
		return
	_updating_ui = true
	_level_id_edit.text = _definition.id
	_level_name_edit.text = _definition.display_name
	_length_spin.value = _definition.length
	_select_option_by_metadata(_end_condition_option, LevelJson.end_condition_to_string(_definition.end_condition))
	_random_waves_label.text = "Random waves: %s (preserved as configured)" % ("enabled" if not _definition.random_waves.is_empty() else "none")
	_updating_ui = false
	_refresh_event_list()
	_refresh_timeline()
	_refresh_segment_list()
	_refresh_ambient_list()
	_populate_event_fields()
	_update_validation()


func _select_option_by_metadata(option: OptionButton, value: String) -> void:
	for i in option.item_count:
		if str(option.get_item_metadata(i)) == value:
			option.select(i)
			return
	if option.item_count > 0:
		option.select(0)


func _on_level_id_changed(text: String) -> void:
	if _updating_ui or _definition == null:
		return
	_definition.id = text
	_update_validation()


func _on_level_name_changed(text: String) -> void:
	if _updating_ui or _definition == null:
		return
	_definition.display_name = text
	_update_validation()


func _on_length_changed(value: float) -> void:
	if _updating_ui or _definition == null:
		return
	_definition.length = value
	_refresh_timeline()
	_update_validation()


func _on_end_condition_selected(index: int) -> void:
	if _updating_ui or _definition == null:
		return
	_definition.end_condition = LevelJson.string_to_end_condition(str(_end_condition_option.get_item_metadata(index)))
	_update_validation()


func _refresh_event_list() -> void:
	if _event_list == null:
		return
	_updating_ui = true
	_event_list.clear()
	if _definition != null:
		var order: Array = []
		for i in _definition.events.size():
			order.append(i)
		order.sort_custom(func(a: int, b: int) -> bool:
			return float(_definition.events[a].get("time", 0.0)) < float(_definition.events[b].get("time", 0.0))
		)
		var selected_item := -1
		for index in order:
			var event: Dictionary = _definition.events[index]
			var entity_id := str(event.get("entity", ""))
			var count := int(event.get("count", 1))
			var label := "%6.1fs  %s" % [float(event.get("time", 0.0)), LevelEntityCatalog.display_name(entity_id)]
			if count > 1:
				label += " x%d" % count
			_event_list.add_item(label)
			var item_index := _event_list.item_count - 1
			_event_list.set_item_metadata(item_index, index)
			if index == _selected_event:
				selected_item = item_index
		if selected_item >= 0:
			_event_list.select(selected_item)
		_event_count_label.text = "%d events" % _definition.events.size()
	else:
		_event_count_label.text = "0 events"
	_updating_ui = false


func _refresh_timeline() -> void:
	if _timeline != null and _definition != null:
		_timeline.set_data(_definition.events, _definition.length, _definition.background_segments, _selected_event)


func _on_event_list_selected(index: int) -> void:
	if _updating_ui:
		return
	var metadata = _event_list.get_item_metadata(index)
	if metadata == null:
		return
	_selected_event = int(metadata)
	_timeline.select_event(_selected_event)
	_populate_event_fields()


func _on_timeline_event_selected(index: int) -> void:
	if _updating_ui:
		return
	_selected_event = index
	_refresh_event_list()
	_populate_event_fields()


func _on_timeline_event_time_changed(index: int, time: float) -> void:
	if _updating_ui or _definition == null or index < 0 or index >= _definition.events.size():
		return
	_definition.events[index]["time"] = time
	_selected_event = index
	_updating_ui = true
	_event_time_spin.value = time
	_updating_ui = false
	_refresh_event_list()
	_refresh_timeline()
	_update_validation()


func _has_selected_event() -> bool:
	return _definition != null and _selected_event >= 0 and _selected_event < _definition.events.size()


func _set_event_controls_enabled(enabled: bool) -> void:
	_event_time_spin.editable = enabled
	_event_entity_option.disabled = not enabled
	_event_count_spin.editable = enabled
	_event_x_spin.editable = enabled
	_event_y_spin.editable = enabled
	_event_spacing_x_spin.editable = enabled
	_event_spacing_y_spin.editable = enabled


func _populate_event_fields() -> void:
	if _event_time_spin == null:
		return
	var has_event := _has_selected_event()
	_set_event_controls_enabled(has_event)
	if not has_event:
		_updating_ui = true
		_event_time_spin.value = 0.0
		_event_count_spin.value = 1
		_event_x_spin.value = 0.0
		_event_y_spin.value = 0.0
		_event_spacing_x_spin.value = 0.0
		_event_spacing_y_spin.value = 0.0
		_updating_ui = false
		_rebuild_props_editor({}, "")
		return
	var event: Dictionary = _definition.events[_selected_event]
	var entity_id := str(event.get("entity", ""))
	var info := LevelEntityCatalog.info(entity_id)
	_updating_ui = true
	_event_time_spin.value = float(event.get("time", 0.0))
	_select_option_by_metadata(_event_entity_option, entity_id)
	_event_count_spin.value = int(event.get("count", 1))
	_event_x_spin.value = float(event.get("x", info.get("x", 0.0)))
	_event_y_spin.value = float(event.get("y", info.get("y", 0.0)))
	_event_spacing_x_spin.value = float(event.get("spacing_x", info.get("spacing_x", 0.0)))
	_event_spacing_y_spin.value = float(event.get("spacing_y", info.get("spacing_y", 0.0)))
	_updating_ui = false
	_rebuild_props_editor(event, entity_id)


func _rebuild_props_editor(event: Dictionary, entity_id: String) -> void:
	if _props_container == null:
		return
	var was_updating := _updating_ui
	_updating_ui = true
	for child in _props_container.get_children():
		child.free()
	var schema := LevelEntityCatalog.prop_schema(entity_id)
	if schema.is_empty():
		var label := Label.new()
		label.text = "No editable per-event properties for this entity."
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_props_container.add_child(label)
		_updating_ui = was_updating
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	var props: Dictionary = event.get("props", {})
	for prop_def in schema:
		var key := str(prop_def.get("key", ""))
		var label := Label.new()
		label.text = str(prop_def.get("label", key))
		grid.add_child(label)
		if str(prop_def.get("type", "float")) == "bool":
			var check := CheckBox.new()
			check.button_pressed = bool(props.get(key, prop_def.get("default", false)))
			check.toggled.connect(_on_event_prop_changed.bind(key))
			grid.add_child(check)
		else:
			var spin := _make_spin(
				float(prop_def.get("min", -10000.0)),
				float(prop_def.get("max", 10000.0)),
				float(prop_def.get("step", 1.0))
			)
			spin.value = float(props.get(key, prop_def.get("default", 0.0)))
			spin.value_changed.connect(_on_event_prop_changed.bind(key))
			grid.add_child(spin)
	_props_container.add_child(grid)
	_updating_ui = was_updating


func _on_event_numeric_changed(value: float, key: String) -> void:
	if _updating_ui or not _has_selected_event():
		return
	var event: Dictionary = _definition.events[_selected_event]
	if key == "count":
		event[key] = int(value)
	else:
		event[key] = float(value)
	_refresh_event_list()
	_refresh_timeline()
	_update_validation()


func _on_event_entity_selected(index: int) -> void:
	if _updating_ui or not _has_selected_event():
		return
	_definition.events[_selected_event]["entity"] = str(_event_entity_option.get_item_metadata(index))
	_refresh_event_list()
	_refresh_timeline()
	_populate_event_fields()
	_update_validation()


func _on_event_prop_changed(value: Variant, key: String) -> void:
	if _updating_ui or not _has_selected_event():
		return
	var event: Dictionary = _definition.events[_selected_event]
	var props: Dictionary = event.get("props", {}).duplicate(true)
	props[key] = value
	event["props"] = props
	_update_validation()


func _add_event() -> void:
	if _definition == null:
		return
	var entity_ids := LevelEntityCatalog.entity_ids()
	var entity_id := "enemy_heli" if entity_ids.has("enemy_heli") else str(entity_ids[0])
	var time := 0.0
	if _has_selected_event():
		time = minf(float(_definition.events[_selected_event].get("time", 0.0)) + 1.0, _definition.length)
	var event := {"time": time, "entity": entity_id, "count": 1}
	_definition.events.append(event)
	_selected_event = _definition.events.size() - 1
	_refresh_event_list()
	_refresh_timeline()
	_populate_event_fields()
	_update_validation()


func _duplicate_event() -> void:
	if not _has_selected_event():
		return
	var copy: Dictionary = _definition.events[_selected_event].duplicate(true)
	copy["time"] = minf(float(copy.get("time", 0.0)) + 1.0, _definition.length)
	_definition.events.append(copy)
	_selected_event = _definition.events.size() - 1
	_refresh_event_list()
	_refresh_timeline()
	_populate_event_fields()
	_update_validation()


func _delete_event() -> void:
	if not _has_selected_event():
		return
	_definition.events.remove_at(_selected_event)
	_selected_event = clampi(_selected_event - 1, 0, _definition.events.size() - 1)
	if _definition.events.is_empty():
		_selected_event = -1
	_refresh_event_list()
	_refresh_timeline()
	_populate_event_fields()
	_update_validation()


func _refresh_segment_list() -> void:
	if _segment_list == null:
		return
	_updating_ui = true
	_segment_list.clear()
	if _definition != null:
		var selected_item := -1
		for i in _definition.background_segments.size():
			var segment: Dictionary = _definition.background_segments[i]
			var background_id := str(segment.get("id", segment.get("background_id", "")))
			_segment_list.add_item("%s x%d" % [BackgroundCatalog.background_display_name(background_id), int(segment.get("repeats", 1))])
			var item_index := _segment_list.item_count - 1
			_segment_list.set_item_metadata(item_index, i)
			if i == _selected_segment:
				selected_item = item_index
		if selected_item >= 0:
			_segment_list.select(selected_item)
	_updating_ui = false
	_populate_segment_fields()


func _populate_segment_fields() -> void:
	if _segment_list == null:
		return
	var has_segment := _definition != null and _selected_segment >= 0 and _selected_segment < _definition.background_segments.size()
	_segment_option.disabled = not has_segment
	_segment_repeats_spin.editable = has_segment
	if not has_segment:
		return
	var segment: Dictionary = _definition.background_segments[_selected_segment]
	var background_id := str(segment.get("id", segment.get("background_id", "")))
	_updating_ui = true
	_select_option_by_metadata(_segment_option, background_id)
	_segment_repeats_spin.value = int(segment.get("repeats", 1))
	_updating_ui = false


func _refresh_ambient_list() -> void:
	if _ambient_list == null:
		return
	_updating_ui = true
	_ambient_list.clear()
	if _definition != null:
		var selected_item := -1
		for i in _definition.ambient_layers.size():
			var layer: Dictionary = _definition.ambient_layers[i]
			var visual := str(layer.get("visual", ""))
			_ambient_list.add_item("%s  scroll=%s  alpha=%s  y=%s" % [
				BackgroundCatalog.ambient_display_name(visual),
				str(layer.get("scroll_scale", 0.3)),
				str(layer.get("alpha", 1.0)),
				str(layer.get("y", 0.0)),
			])
			var item_index := _ambient_list.item_count - 1
			_ambient_list.set_item_metadata(item_index, i)
			if i == _selected_ambient:
				selected_item = item_index
		if selected_item >= 0:
			_ambient_list.select(selected_item)
	_updating_ui = false
	_populate_ambient_fields()


func _populate_ambient_fields() -> void:
	if _ambient_list == null:
		return
	var has_layer := _definition != null and _selected_ambient >= 0 and _selected_ambient < _definition.ambient_layers.size()
	_ambient_visual_option.disabled = not has_layer
	_ambient_scroll_spin.editable = has_layer
	_ambient_scale_spin.editable = has_layer
	_ambient_alpha_spin.editable = has_layer
	_ambient_y_spin.editable = has_layer
	if not has_layer:
		return
	var layer: Dictionary = _definition.ambient_layers[_selected_ambient]
	_updating_ui = true
	_select_option_by_metadata(_ambient_visual_option, str(layer.get("visual", "")))
	_ambient_scroll_spin.value = float(layer.get("scroll_scale", 0.3))
	_ambient_scale_spin.value = float(layer.get("scale", 1.0))
	_ambient_alpha_spin.value = float(layer.get("alpha", 1.0))
	_ambient_y_spin.value = float(layer.get("y", 0.0))
	_updating_ui = false


func _on_segment_list_selected(index: int) -> void:
	if _updating_ui:
		return
	var metadata = _segment_list.get_item_metadata(index)
	if metadata == null:
		return
	_selected_segment = int(metadata)
	_populate_segment_fields()


func _on_segment_background_selected(index: int) -> void:
	if _updating_ui or _definition == null or _selected_segment < 0 or _selected_segment >= _definition.background_segments.size():
		return
	var segment: Dictionary = _definition.background_segments[_selected_segment]
	segment["id"] = str(_segment_option.get_item_metadata(index))
	segment.erase("background_id")
	_refresh_segment_list()
	_refresh_timeline()
	_update_validation()


func _on_segment_repeats_changed(value: float) -> void:
	if _updating_ui or _definition == null or _selected_segment < 0 or _selected_segment >= _definition.background_segments.size():
		return
	_definition.background_segments[_selected_segment]["repeats"] = int(value)
	_refresh_segment_list()
	_refresh_timeline()
	_update_validation()


func _add_segment() -> void:
	if _definition == null:
		return
	var background_ids := BackgroundCatalog.background_ids()
	var background_id := str(background_ids[0]) if not background_ids.is_empty() else "green_hills"
	_definition.background_segments.append({"id": background_id, "repeats": 1})
	_selected_segment = _definition.background_segments.size() - 1
	_refresh_segment_list()
	_refresh_timeline()
	_update_validation()


func _remove_segment() -> void:
	if _definition == null or _selected_segment < 0 or _selected_segment >= _definition.background_segments.size():
		return
	_definition.background_segments.remove_at(_selected_segment)
	_selected_segment = clampi(_selected_segment - 1, 0, _definition.background_segments.size() - 1)
	if _definition.background_segments.is_empty():
		_selected_segment = -1
	_refresh_segment_list()
	_refresh_timeline()
	_update_validation()


func _move_segment(direction: int) -> void:
	if _definition == null or _selected_segment < 0:
		return
	var other := _selected_segment + direction
	if other < 0 or other >= _definition.background_segments.size():
		return
	var segment: Dictionary = _definition.background_segments[_selected_segment]
	_definition.background_segments[_selected_segment] = _definition.background_segments[other]
	_definition.background_segments[other] = segment
	_selected_segment = other
	_refresh_segment_list()
	_refresh_timeline()
	_update_validation()


func _move_segment_up() -> void:
	_move_segment(-1)


func _move_segment_down() -> void:
	_move_segment(1)


func _on_ambient_list_selected(index: int) -> void:
	if _updating_ui:
		return
	var metadata = _ambient_list.get_item_metadata(index)
	if metadata == null:
		return
	_selected_ambient = int(metadata)
	_populate_ambient_fields()


func _on_ambient_visual_selected(index: int) -> void:
	if _updating_ui or _definition == null or _selected_ambient < 0 or _selected_ambient >= _definition.ambient_layers.size():
		return
	_definition.ambient_layers[_selected_ambient]["visual"] = str(_ambient_visual_option.get_item_metadata(index))
	_refresh_ambient_list()
	_update_validation()


func _on_ambient_numeric_changed(value: float, key: String) -> void:
	if _updating_ui or _definition == null or _selected_ambient < 0 or _selected_ambient >= _definition.ambient_layers.size():
		return
	_definition.ambient_layers[_selected_ambient][key] = float(value)
	_refresh_ambient_list()
	_update_validation()


func _add_ambient() -> void:
	if _definition == null:
		return
	var visual_ids := BackgroundCatalog.ambient_visual_ids()
	var visual_id := str(visual_ids[0]) if not visual_ids.is_empty() else "clouds"
	_definition.ambient_layers.append({
		"visual": visual_id,
		"scroll_scale": 0.2,
		"scale": 1.0,
		"alpha": 0.7,
		"y": -80.0,
	})
	_selected_ambient = _definition.ambient_layers.size() - 1
	_refresh_ambient_list()
	_update_validation()


func _remove_ambient() -> void:
	if _definition == null or _selected_ambient < 0 or _selected_ambient >= _definition.ambient_layers.size():
		return
	_definition.ambient_layers.remove_at(_selected_ambient)
	_selected_ambient = clampi(_selected_ambient - 1, 0, _definition.ambient_layers.size() - 1)
	if _definition.ambient_layers.is_empty():
		_selected_ambient = -1
	_refresh_ambient_list()
	_update_validation()


func _update_validation() -> void:
	if _errors_label == null:
		return
	var errors: Array = _load_errors.duplicate()
	if _definition != null:
		errors.append_array(LevelJson.validate_definition(_definition))
	if errors.is_empty():
		_errors_label.text = "Validation: OK"
		_errors_label.add_theme_color_override("font_color", Color(0.6, 0.9, 0.65, 0.95))
	else:
		_errors_label.text = "Validation: " + "; ".join(PackedStringArray(errors))
		_errors_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.4, 0.95))


func _status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text
