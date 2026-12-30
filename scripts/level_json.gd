class_name LevelJson
extends RefCounted

const FORMAT_VERSION := 1


static func definition_to_dict(definition: LevelDefinition) -> Dictionary:
	var data := {
		"format_version": FORMAT_VERSION,
		"id": definition.id,
		"display_name": definition.display_name,
		"length": definition.length,
		"end_condition": end_condition_to_string(definition.end_condition),
		"background_segments": definition.background_segments.duplicate(true),
		"ambient_layers": definition.ambient_layers.duplicate(true),
		"events": definition.events.duplicate(true),
	}
	if not definition.random_waves.is_empty():
		data["random_waves"] = definition.random_waves.duplicate(true)
	return data


static func end_condition_to_string(value: int) -> String:
	if value == LevelDefinition.EndCondition.BOSS_DEFEATED:
		return "boss_defeated"
	return "duration"


static func string_to_end_condition(value: String) -> int:
	if value == "boss_defeated":
		return LevelDefinition.EndCondition.BOSS_DEFEATED
	return LevelDefinition.EndCondition.DURATION


static func parse_file(path: String) -> Dictionary:
	var errors: Array = []
	if not FileAccess.file_exists(path):
		errors.append("File not found: %s" % path)
		return {"ok": false, "errors": errors, "definition": null}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("Cannot open file: %s" % path)
		return {"ok": false, "errors": errors, "definition": null}
	return parse_string(file.get_as_text())


static func parse_string(text: String) -> Dictionary:
	var errors: Array = []
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("Invalid JSON object")
		return {"ok": false, "errors": errors, "definition": null}
	var result := definition_from_dict(parsed)
	errors.append_array(result["errors"])
	var definition: LevelDefinition = result["definition"]
	if definition != null:
		errors.append_array(validate_definition(definition))
	return {"ok": errors.is_empty(), "errors": errors, "definition": definition}


static func save_file(path: String, definition: LevelDefinition) -> Dictionary:
	var errors := validate_definition(definition)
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
	file.store_string(JSON.stringify(definition_to_dict(definition), "  ") + "\n")
	return {"ok": true, "errors": []}


static func definition_from_dict(data: Dictionary) -> Dictionary:
	var errors: Array = []
	var definition := LevelDefinition.new()
	var version = data.get("format_version", null)
	if typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT:
		errors.append("Missing or invalid format_version")
	elif int(version) != FORMAT_VERSION:
		errors.append("Unsupported format_version: %s" % str(version))
	definition.id = str(data.get("id", ""))
	definition.display_name = str(data.get("display_name", ""))
	definition.length = _as_float(data.get("length", 60.0), "length", errors, 60.0)
	definition.end_condition = string_to_end_condition(str(data.get("end_condition", "duration")))
	var segments: Array[Dictionary] = []
	var raw_segments = data.get("background_segments", [])
	if typeof(raw_segments) == TYPE_ARRAY:
		for item in raw_segments:
			if typeof(item) == TYPE_DICTIONARY:
				segments.append(item.duplicate(true))
			else:
				errors.append("background_segments entries must be objects")
	else:
		errors.append("background_segments must be an array")
	definition.background_segments = segments
	var ambient: Array[Dictionary] = []
	var raw_ambient = data.get("ambient_layers", [])
	if typeof(raw_ambient) == TYPE_ARRAY:
		for item in raw_ambient:
			if typeof(item) == TYPE_DICTIONARY:
				ambient.append(item.duplicate(true))
			else:
				errors.append("ambient_layers entries must be objects")
	else:
		errors.append("ambient_layers must be an array")
	definition.ambient_layers = ambient
	var events: Array[Dictionary] = []
	var raw_events = data.get("events", [])
	if typeof(raw_events) == TYPE_ARRAY:
		for item in raw_events:
			if typeof(item) == TYPE_DICTIONARY:
				events.append(item.duplicate(true))
			else:
				errors.append("events entries must be objects")
	else:
		errors.append("events must be an array")
	definition.events = events
	var random_value = data.get("random_waves", {})
	if typeof(random_value) == TYPE_DICTIONARY:
		definition.random_waves = random_value.duplicate(true)
	elif random_value != null:
		errors.append("random_waves must be an object")
	return {"errors": errors, "definition": definition}


static func validate_definition(definition: LevelDefinition) -> Array:
	var errors: Array = []
	if definition == null:
		errors.append("No level definition")
		return errors
	var level_id := definition.id.strip_edges()
	if level_id == "":
		errors.append("id must not be empty")
	elif level_id.find("/") >= 0 or level_id.find("\\") >= 0 or level_id.find("..") >= 0:
		errors.append("id must not contain path separators")
	if definition.display_name.strip_edges() == "":
		errors.append("display_name must not be empty")
	if definition.length <= 0.0:
		errors.append("length must be greater than 0")
	if definition.background_segments.is_empty():
		errors.append("at least one background segment is required")
	for i in definition.background_segments.size():
		var segment: Dictionary = definition.background_segments[i]
		var background_id := str(segment.get("id", segment.get("background_id", "")))
		if not BackgroundCatalog.has_background(background_id):
			errors.append("background_segments[%d]: unknown background '%s'" % [i, background_id])
		var repeats = segment.get("repeats", 1)
		if typeof(repeats) != TYPE_INT and typeof(repeats) != TYPE_FLOAT:
			errors.append("background_segments[%d]: repeats must be a number" % i)
		elif float(repeats) <= 0.0:
			errors.append("background_segments[%d]: repeats must be greater than 0" % i)
	for i in definition.ambient_layers.size():
		var layer: Dictionary = definition.ambient_layers[i]
		var visual := str(layer.get("visual", ""))
		if not BackgroundCatalog.has_ambient(visual):
			errors.append("ambient_layers[%d]: unknown visual '%s'" % [i, visual])
		for numeric_key in ["scroll_scale", "scale", "alpha", "y"]:
			if layer.has(numeric_key) and typeof(layer[numeric_key]) != TYPE_INT and typeof(layer[numeric_key]) != TYPE_FLOAT:
				errors.append("ambient_layers[%d]: %s must be a number" % [i, numeric_key])
	var has_boss_event := false
	for i in definition.events.size():
		var event: Dictionary = definition.events[i]
		var time_value = event.get("time", null)
		if typeof(time_value) != TYPE_INT and typeof(time_value) != TYPE_FLOAT:
			errors.append("events[%d]: missing numeric time" % i)
		elif float(time_value) < 0.0:
			errors.append("events[%d]: time must not be negative" % i)
		var entity_id := str(event.get("entity", ""))
		if not LevelEntityCatalog.has(entity_id):
			errors.append("events[%d]: unknown entity '%s'" % [i, entity_id])
		elif LevelEntityCatalog.is_boss(entity_id):
			has_boss_event = true
		var count_value = event.get("count", 1)
		if typeof(count_value) != TYPE_INT and typeof(count_value) != TYPE_FLOAT:
			errors.append("events[%d]: count must be a number" % i)
		elif int(count_value) < 1:
			errors.append("events[%d]: count must be at least 1" % i)
		for numeric_key in ["x", "y", "spacing_x", "spacing_y"]:
			if event.has(numeric_key) and typeof(event[numeric_key]) != TYPE_INT and typeof(event[numeric_key]) != TYPE_FLOAT:
				errors.append("events[%d]: %s must be a number" % [i, numeric_key])
		if event.has("props") and typeof(event["props"]) != TYPE_DICTIONARY:
			errors.append("events[%d]: props must be an object" % i)
	if definition.end_condition == LevelDefinition.EndCondition.BOSS_DEFEATED and not has_boss_event:
		errors.append("end_condition 'boss_defeated' requires a boss entity event")
	if not definition.random_waves.is_empty():
		var min_interval = definition.random_waves.get("interval_min", 3.0)
		var max_interval = definition.random_waves.get("interval_max", 5.0)
		if typeof(min_interval) != TYPE_INT and typeof(min_interval) != TYPE_FLOAT:
			errors.append("random_waves.interval_min must be a number")
		if typeof(max_interval) != TYPE_INT and typeof(max_interval) != TYPE_FLOAT:
			errors.append("random_waves.interval_max must be a number")
		if typeof(min_interval) in [TYPE_INT, TYPE_FLOAT] and typeof(max_interval) in [TYPE_INT, TYPE_FLOAT] and float(max_interval) < float(min_interval):
			errors.append("random_waves.interval_max must be >= interval_min")
	return errors


static func _as_float(value, field_name: String, errors: Array, fallback: float) -> float:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return float(value)
	errors.append("%s must be a number" % field_name)
	return fallback
