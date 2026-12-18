class_name Highscores
extends RefCounted

## Persistent per-vehicle highscore tables. No names, just score and timestamp.

const SAVE_PATH := "user://highscores.json"
const MAX_ENTRIES := 10
const VEHICLES := ["heli", "jeep"]


static func load_all() -> Dictionary:
	var result := {"heli": [], "jeep": []}
	if not FileAccess.file_exists(SAVE_PATH):
		return result
	var handle := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if handle == null:
		return result
	var parsed = JSON.parse_string(handle.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return result
	for vehicle in VEHICLES:
		if not parsed.has(vehicle) or typeof(parsed[vehicle]) != TYPE_ARRAY:
			continue
		for entry in parsed[vehicle]:
			if typeof(entry) == TYPE_DICTIONARY and entry.has("score") and entry.has("date"):
				result[vehicle].append({"score": int(entry["score"]), "date": str(entry["date"])})
		_sort(result[vehicle])
	return result


static func add_score(score: int, vehicle: String) -> void:
	if score <= 0 or not VEHICLES.has(vehicle):
		return
	var all := load_all()
	var stamp := Time.get_datetime_string_from_system(false, true)
	if stamp.length() > 16:
		stamp = stamp.substr(0, 16)
	all[vehicle].append({"score": score, "date": stamp})
	_sort(all[vehicle])
	if all[vehicle].size() > MAX_ENTRIES:
		all[vehicle] = all[vehicle].slice(0, MAX_ENTRIES)
	_save(all)


static func _sort(entries: Array) -> void:
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return str(a["date"]) > str(b["date"])
	)


static func _save(all: Dictionary) -> void:
	var handle := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if handle == null:
		return
	handle.store_string(JSON.stringify(all, "  "))
