class_name CampaignCatalog
extends RefCounted

## Campaigns only reference level ids; level content lives in LevelCatalog.

const CAMPAIGNS_DIR := "res://campaigns"
const DEFAULT_CAMPAIGN_ID := "classic"

static var _campaigns: Dictionary = {}


static func get_campaign(campaign_id: String = DEFAULT_CAMPAIGN_ID) -> Dictionary:
	_ensure_loaded()
	if _campaigns.has(campaign_id):
		return _campaigns[campaign_id]
	if _campaigns.has(DEFAULT_CAMPAIGN_ID):
		return _campaigns[DEFAULT_CAMPAIGN_ID]
	return {"id": DEFAULT_CAMPAIGN_ID, "display_name": "Classic", "levels": []}


static func level_sequence(campaign_id: String = DEFAULT_CAMPAIGN_ID) -> Array:
	return (get_campaign(campaign_id).get("levels", []) as Array).duplicate()


static func campaign_ids() -> Array:
	_ensure_loaded()
	return _campaigns.keys()


static func reload() -> void:
	_campaigns.clear()


static func _ensure_loaded() -> void:
	if not _campaigns.is_empty():
		return
	var dir := DirAccess.open(CAMPAIGNS_DIR)
	if dir == null:
		return
	for file_name in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var path := "%s/%s" % [CAMPAIGNS_DIR, file_name]
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("id"):
			push_error("Invalid campaign file: %s" % path)
			continue
		var campaign_id := str(parsed.get("id", ""))
		if campaign_id == "":
			push_error("Campaign file has empty id: %s" % path)
			continue
		_campaigns[campaign_id] = parsed
