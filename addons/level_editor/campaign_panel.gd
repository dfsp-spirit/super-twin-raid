@tool
extends Control

const CAMPAIGNS_DIR := "res://campaigns"

var _campaign := {"id": "", "display_name": "", "levels": []}
var _file_paths: Array[String] = []
var _current_path := ""
var _selected_level := -1
var _updating_ui := false
var _parse_errors: Array = []

var _campaign_select: OptionButton
var _status_label: Label
var _id_edit: LineEdit
var _name_edit: LineEdit
var _available_option: OptionButton
var _level_list: ItemList
var _errors_label: Label


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(700, 280)
	_build_ui()
	_ensure_campaigns_dir()
	_refresh_file_list()
	if _file_paths.is_empty():
		_new_campaign()
	else:
		_load_file(_file_paths[0])


func _ensure_campaigns_dir() -> void:
	var absolute := ProjectSettings.globalize_path(CAMPAIGNS_DIR)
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
	var label := Label.new()
	label.text = "Campaign file:"
	top.add_child(label)
	_campaign_select = OptionButton.new()
	_campaign_select.custom_minimum_size.x = 200.0
	_campaign_select.item_selected.connect(_on_campaign_selected)
	top.add_child(_campaign_select)
	_add_button(top, "Reload", _on_reload_pressed)
	_add_button(top, "New", _new_campaign)
	_add_button(top, "Save", _save_current)
	_add_button(top, "Export ZIP", _export_zip)
	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	top.add_child(_status_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	root.add_child(grid)
	_id_edit = LineEdit.new()
	_id_edit.text_changed.connect(_on_id_changed)
	_add_grid_row(grid, "ID", _id_edit)
	_name_edit = LineEdit.new()
	_name_edit.text_changed.connect(_on_name_changed)
	_add_grid_row(grid, "Display Name", _name_edit)

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	root.add_child(add_row)
	_available_option = OptionButton.new()
	_available_option.custom_minimum_size.x = 260.0
	add_row.add_child(_available_option)
	_add_button(add_row, "Add Level", _add_level)

	_level_list = ItemList.new()
	_level_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_level_list.custom_minimum_size.y = 90.0
	_level_list.item_selected.connect(_on_level_list_selected)
	root.add_child(_level_list)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	root.add_child(buttons)
	_add_button(buttons, "Remove", _remove_level)
	_add_button(buttons, "Up", _move_level_up)
	_add_button(buttons, "Down", _move_level_down)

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


func _refresh_file_list(select_path := "") -> void:
	var dir := DirAccess.open(CAMPAIGNS_DIR)
	_file_paths = []
	if dir != null:
		for file_name in dir.get_files():
			if file_name.ends_with(".json"):
				_file_paths.append("%s/%s" % [CAMPAIGNS_DIR, file_name])
	_file_paths.sort()
	_updating_ui = true
	_campaign_select.clear()
	for i in _file_paths.size():
		var path := _file_paths[i]
		_campaign_select.add_item(path.get_file().get_basename())
		_campaign_select.set_item_metadata(i, path)
	if not select_path.is_empty() and _file_paths.has(select_path):
		_campaign_select.select(_file_paths.find(select_path))
	elif _file_paths.has(_current_path):
		_campaign_select.select(_file_paths.find(_current_path))
	elif _campaign_select.item_count > 0:
		_campaign_select.select(0)
	_updating_ui = false


func _refresh_available_levels() -> void:
	if _available_option == null:
		return
	_available_option.clear()
	for level in LevelCatalog.list():
		var index := _available_option.item_count
		_available_option.add_item("%s (%s)" % [level.display_name, level.id])
		_available_option.set_item_metadata(index, level.id)


func _on_campaign_selected(index: int) -> void:
	if _updating_ui:
		return
	_load_file(str(_campaign_select.get_item_metadata(index)))


func _on_reload_pressed() -> void:
	if _current_path.is_empty():
		_status("No file to reload")
		return
	_load_file(_current_path)


func _load_file(path: String) -> void:
	var parsed := CampaignJson.parse_file(path)
	var campaign: Dictionary = parsed["campaign"]
	if campaign.is_empty() or not campaign.has("id"):
		_parse_errors = parsed["errors"]
		_update_validation()
		_status("Failed to load %s" % path)
		return
	_campaign = campaign
	_current_path = path
	_parse_errors = parsed["errors"]
	_selected_level = -1
	_populate_all()
	_status("Loaded %s" % path)


func _new_campaign() -> void:
	_campaign = {"id": "new_campaign", "display_name": "New Campaign", "levels": []}
	_current_path = ""
	_selected_level = -1
	_parse_errors = []
	_populate_all()
	_status("New campaign (not saved)")


func _save_current() -> bool:
	var known_ids := _known_level_ids()
	var errors := CampaignJson.validate_with_levels(_campaign, known_ids)
	if not errors.is_empty():
		_parse_errors = errors
		_update_validation()
		_status("Save failed — fix validation errors first")
		return false
	var campaign_id := str(_campaign.get("id", "")).strip_edges()
	var path := "%s/%s.json" % [CAMPAIGNS_DIR, campaign_id]
	var result := CampaignJson.save_file(path, _campaign)
	if not result["ok"]:
		_parse_errors = result["errors"]
		_update_validation()
		_status("Save failed")
		return false
	_current_path = path
	_parse_errors = []
	_refresh_file_list(path)
	_update_validation()
	_status("Saved %s" % path)
	return true


func _export_zip() -> void:
	if not _save_current():
		return
	var campaign_id := str(_campaign.get("id", "")).strip_edges()
	var custom_dir := ProjectSettings.globalize_path("user://custom_campaigns")
	DirAccess.make_dir_recursive_absolute(custom_dir)
	var zip_path := "%s/%s.zip" % [custom_dir, campaign_id]
	var packer := ZIPPacker.new()
	if packer.open(zip_path) != OK:
		_status("Export failed: cannot create %s" % zip_path)
		return
	packer.start_file("campaign.json")
	packer.write_file((JSON.stringify(CampaignJson.to_dict(_campaign), "  ") + "\n").to_utf8_buffer())
	packer.close_file()
	var skipped := 0
	for level_id_value in _campaign.get("levels", []):
		var level_id := str(level_id_value)
		if LevelCatalog.LEVEL_IDS.has(level_id):
			skipped += 1
			continue
		var level_path := "res://levels/%s.json" % level_id
		if not FileAccess.file_exists(level_path):
			_status("Export failed: missing %s" % level_path)
			packer.close()
			return
		packer.start_file("levels/%s.json" % level_id)
		packer.write_file(FileAccess.get_file_as_string(level_path).to_utf8_buffer())
		packer.close_file()
	packer.close()
	_status("Exported %s (built-in levels omitted: %d)" % [zip_path, skipped])


func _populate_all() -> void:
	_updating_ui = true
	_id_edit.text = str(_campaign.get("id", ""))
	_name_edit.text = str(_campaign.get("display_name", ""))
	_updating_ui = false
	_refresh_available_levels()
	_refresh_level_list()
	_update_validation()


func _refresh_level_list() -> void:
	_updating_ui = true
	_level_list.clear()
	var levels: Array = _campaign.get("levels", [])
	var selected_item := -1
	for i in levels.size():
		var level_id := str(levels[i])
		var level := LevelCatalog.get_level(level_id)
		var text := "%d. %s (%s)" % [i + 1, level.display_name if level != null else level_id, level_id]
		_level_list.add_item(text)
		_level_list.set_item_metadata(i, level_id)
		if i == _selected_level:
			selected_item = i
	if selected_item >= 0:
		_level_list.select(selected_item)
	_updating_ui = false


func _on_id_changed(text: String) -> void:
	if _updating_ui:
		return
	_campaign["id"] = text
	_update_validation()


func _on_name_changed(text: String) -> void:
	if _updating_ui:
		return
	_campaign["display_name"] = text
	_update_validation()


func _on_level_list_selected(index: int) -> void:
	if _updating_ui:
		return
	_selected_level = index


func _add_level() -> void:
	if _available_option.item_count == 0:
		return
	var level_id := str(_available_option.get_item_metadata(_available_option.selected))
	var levels: Array = _campaign.get("levels", [])
	levels.append(level_id)
	_campaign["levels"] = levels
	_selected_level = levels.size() - 1
	_refresh_level_list()
	_update_validation()


func _remove_level() -> void:
	var levels: Array = _campaign.get("levels", [])
	if _selected_level < 0 or _selected_level >= levels.size():
		return
	levels.remove_at(_selected_level)
	_selected_level = clampi(_selected_level - 1, 0, levels.size() - 1)
	if levels.is_empty():
		_selected_level = -1
	_campaign["levels"] = levels
	_refresh_level_list()
	_update_validation()


func _move_level(direction: int) -> void:
	var levels: Array = _campaign.get("levels", [])
	if _selected_level < 0:
		return
	var other := _selected_level + direction
	if other < 0 or other >= levels.size():
		return
	var temp = levels[_selected_level]
	levels[_selected_level] = levels[other]
	levels[other] = temp
	_campaign["levels"] = levels
	_selected_level = other
	_refresh_level_list()
	_update_validation()


func _move_level_up() -> void:
	_move_level(-1)


func _move_level_down() -> void:
	_move_level(1)


func _known_level_ids() -> Array:
	var ids: Array = []
	for level in LevelCatalog.list():
		ids.append(level.id)
	return ids


func _update_validation() -> void:
	if _errors_label == null:
		return
	var errors: Array = _parse_errors.duplicate()
	errors.append_array(CampaignJson.validate_with_levels(_campaign, _known_level_ids()))
	if errors.is_empty():
		_errors_label.text = "Validation: OK"
		_errors_label.add_theme_color_override("font_color", Color(0.6, 0.9, 0.65, 0.95))
	else:
		_errors_label.text = "Validation: " + "; ".join(PackedStringArray(errors))
		_errors_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.4, 0.95))


func _status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text
