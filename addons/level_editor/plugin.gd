@tool
extends EditorPlugin

const EditorPanel := preload("res://addons/level_editor/editor_panel.gd")
const CampaignPanel := preload("res://addons/level_editor/campaign_panel.gd")

var _level_panel: Control
var _campaign_panel: Control


func _enter_tree() -> void:
	_level_panel = EditorPanel.new()
	_level_panel.name = "STR Level Editor"
	add_control_to_bottom_panel(_level_panel, "Level Editor")
	_campaign_panel = CampaignPanel.new()
	_campaign_panel.name = "STR Campaign Editor"
	add_control_to_bottom_panel(_campaign_panel, "Campaign Editor")
	if OS.get_environment("STR_LEVEL_EDITOR") == "1":
		call_deferred("_show_level_editor_panel")


func _show_level_editor_panel() -> void:
	if _level_panel != null:
		make_bottom_panel_item_visible(_level_panel)


func _exit_tree() -> void:
	if _level_panel != null:
		remove_control_from_bottom_panel(_level_panel)
		_level_panel.queue_free()
		_level_panel = null
	if _campaign_panel != null:
		remove_control_from_bottom_panel(_campaign_panel)
		_campaign_panel.queue_free()
		_campaign_panel = null
