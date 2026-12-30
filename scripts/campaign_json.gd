class_name CampaignJson
extends RefCounted

const FORMAT_VERSION := 1


static func to_dict(campaign: Dictionary) -> Dictionary:
	return {
		"format_version": FORMAT_VERSION,
		"id": str(campaign.get("id", "")),
		"display_name": str(campaign.get("display_name", "")),
		"levels": (campaign.get("levels", []) as Array).duplicate(true),
	}


static func parse_file(path: String) -> Dictionary:
	var errors: Array = []
	if not FileAccess.file_exists(path):
		errors.append("File not found: %s" % path)
		return {"ok": false, "errors": errors, "campaign": {}}
	var text := FileAccess.get_file_as_string(path)
	var result := parse_string(text)
	if not result["ok"]:
		result["errors"].push_front("Invalid campaign %s" % path)
	return result


static func parse_string(text: String) -> Dictionary:
	var errors: Array = []
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("campaign JSON must be an object")
		return {"ok": false, "errors": errors, "campaign": {}}
	var result := from_dict(parsed)
	var campaign: Dictionary = result["campaign"]
	errors.append_array(result["errors"])
	errors.append_array(validate_basic(campaign))
	return {"ok": errors.is_empty(), "errors": errors, "campaign": campaign}


static func from_dict(data: Dictionary) -> Dictionary:
	var errors: Array = []
	var campaign := {"id": "", "display_name": "", "levels": []}
	var version = data.get("format_version", null)
	if typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT:
		errors.append("Missing or invalid format_version")
	elif int(version) != FORMAT_VERSION:
		errors.append("Unsupported format_version: %s" % str(version))
	campaign["id"] = str(data.get("id", ""))
	campaign["display_name"] = str(data.get("display_name", ""))
	var raw_levels = data.get("levels", [])
	if typeof(raw_levels) == TYPE_ARRAY:
		var levels: Array = []
		for item in raw_levels:
			levels.append(str(item))
		campaign["levels"] = levels
	else:
		errors.append("levels must be an array")
	return {"errors": errors, "campaign": campaign}


static func validate_basic(campaign: Dictionary) -> Array:
	var errors: Array = []
	var campaign_id := str(campaign.get("id", "")).strip_edges()
	if campaign_id == "":
		errors.append("id must not be empty")
	elif campaign_id.find("/") >= 0 or campaign_id.find("\\") >= 0 or campaign_id.find("..") >= 0:
		errors.append("id must not contain path separators")
	if str(campaign.get("display_name", "")).strip_edges() == "":
		errors.append("display_name must not be empty")
	var levels = campaign.get("levels", [])
	if typeof(levels) != TYPE_ARRAY or (levels as Array).is_empty():
		errors.append("campaign must contain at least one level")
	elif typeof(levels) == TYPE_ARRAY:
		for i in (levels as Array).size():
			var level_id := str(levels[i])
			if level_id.strip_edges() == "":
				errors.append("levels[%d] must not be empty" % i)
	return errors


static func validate_with_levels(campaign: Dictionary, known_level_ids: Array) -> Array:
	var errors := validate_basic(campaign)
	var levels = campaign.get("levels", [])
	if typeof(levels) == TYPE_ARRAY:
		for level_id in levels:
			if not known_level_ids.has(str(level_id)):
				errors.append("unknown level '%s'" % str(level_id))
	return errors


static func save_file(path: String, campaign: Dictionary) -> Dictionary:
	var errors := validate_basic(campaign)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var absolute_dir := ProjectSettings.globalize_path(path.get_base_dir())
	if not DirAccess.dir_exists_absolute(absolute_dir):
		var dir_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
		if dir_error != OK:
			return {"ok": false, "errors": ["Cannot create directory: %s" % path.get_base_dir()]}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "errors": ["Cannot write file: %s" % path]}
	file.store_string(JSON.stringify(to_dict(campaign), "  ") + "\n")
	return {"ok": true, "errors": []}
