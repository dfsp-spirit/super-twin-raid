@tool
extends Control

signal event_selected(index: int)
signal event_time_changed(index: int, time: float)

const Config := preload("res://scripts/game_config.gd")
const PIXELS_PER_SECOND := 12.0
const MARGIN_LEFT := 34.0
const MARGIN_RIGHT := 16.0
const SEGMENT_BAR_HEIGHT := 20.0
const AXIS_HEIGHT := 20.0
const LANE_HEIGHT := 22.0
const MARKER_HEIGHT := 18.0
const TOP_PADDING := 4.0

var _events: Array = []
var _level_length := 60.0
var _background_segments: Array = []
var _selected_index := -1
var _marker_rects: Dictionary = {}
var _lane_count := 1
var _max_time := 60.0
var _drag_index := -1
var _drag_time_offset := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_layout()


func set_data(events: Array, level_length: float, background_segments: Array, selected_index: int) -> void:
	_events = events
	_level_length = maxf(level_length, 1.0)
	_background_segments = background_segments
	_selected_index = selected_index
	_update_layout()


func select_event(index: int) -> void:
	_selected_index = index
	queue_redraw()


func _compute_max_time() -> float:
	var max_time := maxf(_level_length, 1.0)
	for event in _events:
		max_time = maxf(max_time, float(event.get("time", 0.0)) + 1.0)
	var background_time := 0.0
	for segment in _background_segments:
		var background_id := _segment_background_id(segment)
		background_time += BackgroundCatalog.tile_width(background_id) * maxf(float(segment.get("repeats", 1)), 0.0) / Config.SCROLL_SPEED
	return maxf(max_time, background_time)


func _segment_background_id(segment: Dictionary) -> String:
	return str(segment.get("id", segment.get("background_id", "")))


func _event_time(index: int) -> float:
	if index < 0 or index >= _events.size():
		return 0.0
	return float(_events[index].get("time", 0.0))


func _x_for_time(time: float) -> float:
	return MARGIN_LEFT + clampf(time, 0.0, _max_time) * PIXELS_PER_SECOND


func _time_for_x(x: float) -> float:
	return clampf((x - MARGIN_LEFT) / PIXELS_PER_SECOND, 0.0, _max_time)


func _marker_text(index: int) -> String:
	if index < 0 or index >= _events.size():
		return ""
	var event: Dictionary = _events[index]
	var entity_id := str(event.get("entity", ""))
	var text := LevelEntityCatalog.display_name(entity_id)
	var count := int(event.get("count", 1))
	if count > 1:
		text += " x%d" % count
	return text


func _compute_markers() -> Dictionary:
	var result := {}
	var lane_ends: Array[float] = []
	var order: Array = []
	for i in _events.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return _event_time(a) < _event_time(b)
	)
	for index in order:
		var x := _x_for_time(_event_time(index))
		var text := _marker_text(index)
		var width := clampf(float(text.length()) * 6.2 + 12.0, 46.0, 150.0)
		var chosen_lane := lane_ends.size()
		for lane in lane_ends.size():
			if x >= lane_ends[lane] + 4.0:
				chosen_lane = lane
				break
		if chosen_lane == lane_ends.size():
			lane_ends.append(0.0)
		lane_ends[chosen_lane] = x + width
		var y := TOP_PADDING + SEGMENT_BAR_HEIGHT + AXIS_HEIGHT + 8.0 + chosen_lane * LANE_HEIGHT
		result[index] = Rect2(Vector2(x, y), Vector2(width, MARKER_HEIGHT))
	_lane_count = maxi(1, lane_ends.size())
	return result


func _update_layout() -> void:
	_max_time = _compute_max_time()
	_marker_rects = _compute_markers()
	var needed_width := MARGIN_LEFT + MARGIN_RIGHT + _max_time * PIXELS_PER_SECOND
	var needed_height := TOP_PADDING + SEGMENT_BAR_HEIGHT + AXIS_HEIGHT + 16.0 + _lane_count * LANE_HEIGHT
	custom_minimum_size = Vector2(maxf(420.0, needed_width), maxf(150.0, needed_height))
	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.13, 0.95))
	var segment_y := TOP_PADDING
	var segment_x := MARGIN_LEFT
	for i in _background_segments.size():
		var segment: Dictionary = _background_segments[i]
		var background_id := _segment_background_id(segment)
		var repeats := maxf(float(segment.get("repeats", 1)), 0.0)
		var duration := BackgroundCatalog.tile_width(background_id) * repeats / Config.SCROLL_SPEED
		var width := duration * PIXELS_PER_SECOND
		if width <= 0.0:
			continue
		var color := _color_for_index(i)
		draw_rect(Rect2(segment_x, segment_y, maxf(width - 2.0, 1.0), SEGMENT_BAR_HEIGHT - 2.0), color)
		var label := "%s x%d" % [BackgroundCatalog.background_display_name(background_id), int(repeats)]
		draw_string(font, Vector2(segment_x + 4.0, segment_y + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, maxf(width - 8.0, 1.0), 10, Color(0.08, 0.1, 0.13, 0.95))
		segment_x += width
	if _background_segments.is_empty():
		draw_string(font, Vector2(MARGIN_LEFT + 4.0, segment_y + 14.0), "No background segments", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.65, 0.68, 0.72, 0.8))

	var axis_y := TOP_PADDING + SEGMENT_BAR_HEIGHT + AXIS_HEIGHT - 6.0
	draw_line(Vector2(MARGIN_LEFT, axis_y), Vector2(size.x - MARGIN_RIGHT, axis_y), Color(0.45, 0.5, 0.58, 0.8), 1.0)
	var tick_step := 10.0 if _max_time > 45.0 else 5.0
	var tick := 0.0
	while tick <= _max_time + 0.001:
		var x := _x_for_time(tick)
		draw_line(Vector2(x, axis_y - 3.0), Vector2(x, axis_y + 3.0), Color(0.55, 0.6, 0.68, 0.9), 1.0)
		draw_string(font, Vector2(x + 2.0, axis_y - 7.0), "%.0fs" % tick, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.65, 0.7, 0.76, 0.9))
		tick += tick_step

	for key in _marker_rects.keys():
		var index := int(key)
		var rect: Rect2 = _marker_rects[key]
		var entity_id := ""
		if index >= 0 and index < _events.size():
			var event: Dictionary = _events[index]
			entity_id = str(event.get("entity", ""))
		var selected := index == _selected_index
		var color := _entity_color(entity_id)
		if selected:
			draw_rect(rect.grow(2.0), Color(1.0, 0.85, 0.3, 1.0), false, 2.0)
			color = color.lightened(0.25)
		draw_rect(rect, color)
		draw_string(font, rect.position + Vector2(4.0, rect.size.y - 5.0), _marker_text(index), HORIZONTAL_ALIGNMENT_LEFT, maxf(rect.size.x - 6.0, 1.0), 10, Color(1.0, 1.0, 1.0, 0.95))


func _color_for_index(index: int) -> Color:
	var palette := [
		Color(0.28, 0.42, 0.36, 1.0),
		Color(0.24, 0.34, 0.5, 1.0),
		Color(0.36, 0.3, 0.5, 1.0),
		Color(0.48, 0.36, 0.24, 1.0),
	]
	return palette[index % palette.size()]


func _entity_color(entity_id: String) -> Color:
	var hue := float(absi(entity_id.hash()) % 360) / 360.0
	return Color.from_hsv(hue, 0.55, 0.82, 1.0)


func _find_event_at(position: Vector2) -> int:
	for key in _marker_rects.keys():
		var rect: Rect2 = _marker_rects[key]
		if rect.grow(2.0).has_point(position):
			return int(key)
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var index := _find_event_at(event.position)
			_selected_index = index
			if index >= 0:
				_drag_index = index
				_drag_time_offset = _event_time(index) - _time_for_x(event.position.x)
			else:
				_drag_index = -1
			event_selected.emit(index)
			queue_redraw()
			accept_event()
		else:
			_drag_index = -1
			accept_event()
	elif event is InputEventMouseMotion and _drag_index >= 0:
		if _drag_index < _events.size():
			var new_time := snappedf(_time_for_x(event.position.x) + _drag_time_offset, 0.1)
			_events[_drag_index]["time"] = new_time
			event_time_changed.emit(_drag_index, new_time)
			_update_layout()
		accept_event()
