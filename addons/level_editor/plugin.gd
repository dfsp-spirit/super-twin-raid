@tool
extends EditorPlugin

const EditorPanel := preload("res://addons/level_editor/editor_panel.gd")

var _panel: Control


func _enter_tree() -> void:
	_panel = EditorPanel.new()
	_panel.name = "STR Level Editor"
	add_control_to_bottom_panel(_panel, "Level Editor")


func _exit_tree() -> void:
	if _panel != null:
		remove_control_from_bottom_panel(_panel)
		_panel.queue_free()
		_panel = null
