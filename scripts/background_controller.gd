class_name BackgroundController
extends Node2D

## Streams ordered background segments as the camera advances and keeps
## ambient parallax layers (such as clouds) alive across segment changes.

var _segments: Array = []
var _ambient_layers: Array = []
var _active_background: Node2D
var _active_segment_index := -1


func setup(definition: LevelDefinition) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_active_background = null
	_active_segment_index = -1
	_segments = definition.background_segments
	_ambient_layers = definition.ambient_layers
	_build_ambient_layers()
	update_scroll(0.0)


func update_scroll(distance: float) -> void:
	var index := _segment_index_at(distance)
	if index == _active_segment_index:
		return
	_show_segment(index)


func _segment_index_at(distance: float) -> int:
	if _segments.is_empty():
		return -1
	var boundary := 0.0
	var last_index := 0
	for i in _segments.size():
		var segment: Dictionary = _segments[i]
		var background_id := _segment_background_id(segment)
		var length := BackgroundCatalog.tile_width(background_id) * maxf(float(segment.get("repeats", 1)), 0.0)
		if length <= 0.0:
			continue
		last_index = i
		boundary += length
		if distance < boundary:
			return i
	return last_index


func _segment_background_id(segment: Dictionary) -> String:
	return str(segment.get("id", segment.get("background_id", "")))


func _show_segment(index: int) -> void:
	if _active_background != null:
		remove_child(_active_background)
		_active_background.queue_free()
		_active_background = null
	_active_segment_index = index
	if index < 0 or index >= _segments.size():
		return
	var scene := BackgroundCatalog.background_scene(_segment_background_id(_segments[index]))
	if scene == null:
		return
	_active_background = scene.instantiate()
	add_child(_active_background)


func _build_ambient_layers() -> void:
	for i in _ambient_layers.size():
		var layer: Dictionary = _ambient_layers[i]
		var visual_scene := BackgroundCatalog.ambient_scene(str(layer.get("visual", "")))
		if visual_scene == null:
			continue
		var parallax := Parallax2D.new()
		parallax.name = "AmbientLayer%d" % i
		parallax.scroll_scale = Vector2(float(layer.get("scroll_scale", 0.3)), 1.0)
		parallax.repeat_size = Vector2(float(layer.get("tile_width", 640.0)), 0.0)
		parallax.repeat_times = int(layer.get("repeat_times", 3))
		var visual := visual_scene.instantiate()
		visual.position.y = float(layer.get("y", 0.0))
		var scale_value := float(layer.get("scale", 1.0))
		visual.scale = Vector2(scale_value, scale_value)
		var alpha := float(layer.get("alpha", 1.0))
		visual.modulate = Color(1.0, 1.0, 1.0, alpha)
		parallax.add_child(visual)
		add_child(parallax)
