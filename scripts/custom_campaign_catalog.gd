class_name CustomCampaignCatalog
extends RefCounted

const CUSTOM_DIRS := ["user://custom_campaigns", "res://custom_campaigns"]

static var _campaigns: Dictionary = {}
static var _errors: Array = []
static var _loaded := false


static func reload() -> void:
	_campaigns.clear()
	_errors.clear()
	_loaded = false
	LevelCatalog.reload()


static func has_campaign(campaign_id: String) -> bool:
	_ensure_loaded()
	return _campaigns.has(campaign_id)


static func get_campaign(campaign_id: String) -> Dictionary:
	_ensure_loaded()
	return _campaigns.get(campaign_id, {})


static func list_campaigns() -> Array:
	_ensure_loaded()
	var result: Array = []
	for campaign_id in _campaigns.keys():
		result.append(_campaigns[campaign_id])
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("display_name", "")).to_lower() < str(b.get("display_name", "")).to_lower()
	)
	return result


static func level_sequence(campaign_id: String) -> Array:
	var campaign := get_campaign(campaign_id)
	return (campaign.get("levels", []) as Array).duplicate()


static func errors() -> Array:
	_ensure_loaded()
	return _errors.duplicate()


static func register_levels(campaign_id: String) -> bool:
	_ensure_loaded()
	if not _campaigns.has(campaign_id):
		return false
	var campaign: Dictionary = _campaigns[campaign_id]
	var definitions: Dictionary = campaign.get("levels_by_id", {})
	for level_id in definitions.keys():
		LevelCatalog.register_level(definitions[level_id])
	return true


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://custom_campaigns"))
	for dir_path in CUSTOM_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for file_name in dir.get_files():
			if file_name.ends_with(".zip"):
				_load_zip("%s/%s" % [dir_path, file_name])


static func _load_zip(path: String) -> void:
	var reader := ZIPReader.new()
	if reader.open(path) != OK:
		_errors.append("Cannot open zip: %s" % path)
		return
	var files := reader.get_files()
	var campaign_entry := ""
	for file_name in files:
		if file_name.get_file() == "campaign.json":
			campaign_entry = file_name
			break
	if campaign_entry == "":
		_errors.append("%s: missing campaign.json" % path)
		reader.close()
		return
	var campaign_text := reader.read_file(campaign_entry).get_string_from_utf8()
	var campaign_result := CampaignJson.parse_string(campaign_text)
	if not campaign_result["ok"]:
		_errors.append("%s: %s" % [path, "; ".join(PackedStringArray(campaign_result["errors"]))])
		reader.close()
		return
	var campaign: Dictionary = campaign_result["campaign"]
	var campaign_id := str(campaign.get("id", ""))
	if campaign_id == CampaignCatalog.DEFAULT_CAMPAIGN_ID or _campaigns.has(campaign_id):
		_errors.append("%s: campaign id '%s' conflicts" % [path, campaign_id])
		reader.close()
		return
	var levels_by_id := {}
	var errors: Array = []
	for file_name in files:
		if file_name == campaign_entry:
			continue
		if not file_name.ends_with(".json"):
			continue
		var parsed := LevelJson.parse_string(reader.read_file(file_name).get_string_from_utf8())
		if not parsed["ok"]:
			errors.append("%s: %s" % [file_name, "; ".join(PackedStringArray(parsed["errors"]))])
			continue
		var definition: LevelDefinition = parsed["definition"]
		if definition == null:
			continue
		if LevelCatalog.LEVEL_IDS.has(definition.id) or _custom_level_exists(definition.id):
			errors.append("%s: level id '%s' conflicts" % [file_name, definition.id])
			continue
		if levels_by_id.has(definition.id):
			errors.append("%s: duplicate level id '%s'" % [file_name, definition.id])
			continue
		levels_by_id[definition.id] = definition
	var sequence: Array = []
	for level_id in campaign.get("levels", []):
		var id := str(level_id)
		if levels_by_id.has(id) or LevelCatalog.LEVEL_IDS.has(id):
			sequence.append(id)
		else:
			errors.append("campaign references missing level '%s'" % id)
	reader.close()
	if not errors.is_empty():
		_errors.append("%s: %s" % [path, "; ".join(PackedStringArray(errors))])
		return
	campaign["levels"] = sequence
	campaign["levels_by_id"] = levels_by_id
	campaign["custom"] = true
	campaign["source"] = path
	_campaigns[campaign_id] = campaign


static func _custom_level_exists(level_id: String) -> bool:
	for campaign in _campaigns.values():
		if (campaign.get("levels_by_id", {}) as Dictionary).has(level_id):
			return true
	return false
