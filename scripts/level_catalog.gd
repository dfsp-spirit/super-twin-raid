class_name LevelCatalog
extends RefCounted

const LEVELS_DIR := "res://levels"
const LEVEL_IDS := ["green_hills", "yellow_desert", "seascape"]

static var _levels: Dictionary = {}
static var _level_order: Array[String] = []
static var _loaded := false


static func has(level_id: String) -> bool:
	_ensure_loaded()
	return _levels.has(level_id)


static func get_level(level_id: String) -> LevelDefinition:
	_ensure_loaded()
	return _levels.get(level_id)


static func list() -> Array[LevelDefinition]:
	_ensure_loaded()
	var result: Array[LevelDefinition] = []
	for level_id in _level_order:
		result.append(_levels[level_id])
	return result


static func level_number(level_id: String) -> int:
	_ensure_loaded()
	var index := _level_order.find(level_id)
	return index + 1 if index >= 0 else 1


static func reload() -> void:
	_levels.clear()
	_level_order.clear()
	_loaded = false


static func register_level(definition: LevelDefinition) -> bool:
	_ensure_loaded()
	if definition == null or definition.id.strip_edges() == "":
		return false
	if _levels.has(definition.id):
		if LEVEL_IDS.has(definition.id):
			return false
		_levels[definition.id] = definition
		return true
	_levels[definition.id] = definition
	_level_order.append(definition.id)
	return true


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var paths_by_id := {}
	var dir := DirAccess.open(LEVELS_DIR)
	if dir != null:
		for file_name in dir.get_files():
			if file_name.ends_with(".json"):
				paths_by_id[file_name.get_basename()] = "%s/%s" % [LEVELS_DIR, file_name]
	for level_id in LEVEL_IDS:
		if paths_by_id.has(level_id):
			_load_level(level_id, str(paths_by_id[level_id]))
	var extra_ids: Array[String] = []
	for level_id in paths_by_id.keys():
		if not LEVEL_IDS.has(str(level_id)):
			extra_ids.append(str(level_id))
	extra_ids.sort()
	for level_id in extra_ids:
		_load_level(level_id, str(paths_by_id[level_id]))


static func _load_level(level_id: String, path: String) -> void:
	var parsed := LevelJson.parse_file(path)
	if parsed["ok"]:
		_levels[level_id] = parsed["definition"]
		_level_order.append(level_id)
	else:
		push_error("Failed to load level %s: %s" % [path, "; ".join(PackedStringArray(parsed["errors"]))])
