extends Node

const Config := preload("res://scripts/game_config.gd")
const SAVE_PATH := "user://settings.cfg"
const FPS_OPTIONS := [0, 60, 75, 90, 120, 144, 240]
const VOLUME_STEP := 10
const VOLUME_STEPS := 11
const ACCESSIBILITY_DAMAGE_MIN := 0.5
const ACCESSIBILITY_DAMAGE_MAX := 3.0
const ACCESSIBILITY_LIVES_MIN := 1
const ACCESSIBILITY_LIVES_MAX := 5

var sfx_volume := 80
## Relative to the rest of the SFX, in percent.
var player_fire_volume := 100
var fps_cap := 0
## Last crew setup from the Players setup screen; empty until a game was started once.
var crew := {}
var accessibility_mode := false
var accessibility_locked := false
var player_damage_modifier := 1.0
var player_start_lives := Config.START_LIVES


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_apply_audio()
	_apply_fps()
	Sfx.set_player_fire_volume(player_fire_volume)


func sfx_volume_label() -> String:
	return "%d%%" % sfx_volume


func player_fire_volume_label() -> String:
	return "%d%%" % player_fire_volume


func fps_cap_label() -> String:
	return "Unlimited" if fps_cap <= 0 else "%d" % fps_cap


func accessibility_mode_label() -> String:
	return "On" if accessibility_mode else "Off"


func player_damage_modifier_label() -> String:
	return "x%.1f" % player_damage_modifier


func player_start_lives_label() -> String:
	return str(player_start_lives)


func accessibility_status_text() -> String:
	if accessibility_mode:
		var enabled_text := "ACCESSIBILITY MODE: ON — SCORES DISABLED"
		if accessibility_locked:
			enabled_text += " · LOCKED FOR THIS RUN"
		return enabled_text
	var disabled_text := "ACCESSIBILITY MODE: OFF"
	if accessibility_locked:
		disabled_text += " · LOCKED FOR THIS RUN"
	return disabled_text


func set_accessibility_locked(locked: bool) -> void:
	accessibility_locked = locked


func set_accessibility_mode(enabled: bool) -> void:
	if accessibility_locked:
		return
	accessibility_mode = enabled
	if not accessibility_mode:
		_reset_accessibility_values()
	_save()


func adjust_accessibility_mode(_direction: int) -> void:
	if accessibility_locked:
		return
	set_accessibility_mode(not accessibility_mode)


func adjust_player_damage_modifier(direction: int) -> void:
	if accessibility_locked or not accessibility_mode:
		return
	var steps := int(round(player_damage_modifier * 10.0))
	steps = clampi(
		steps + direction,
		int(ACCESSIBILITY_DAMAGE_MIN * 10.0),
		int(ACCESSIBILITY_DAMAGE_MAX * 10.0)
	)
	player_damage_modifier = float(steps) / 10.0
	_save()


func adjust_player_start_lives(direction: int) -> void:
	if accessibility_locked or not accessibility_mode:
		return
	player_start_lives = clampi(
		player_start_lives + direction,
		ACCESSIBILITY_LIVES_MIN,
		ACCESSIBILITY_LIVES_MAX
	)
	_save()


func get_start_lives() -> int:
	return player_start_lives if accessibility_mode else Config.START_LIVES


func scale_player_damage(base_damage: float) -> float:
	if accessibility_mode:
		return base_damage * player_damage_modifier
	return base_damage


func scoring_enabled() -> bool:
	return not accessibility_mode


func _reset_accessibility_values() -> void:
	player_damage_modifier = 1.0
	player_start_lives = Config.START_LIVES


func adjust_sfx_volume(direction: int) -> void:
	var steps := int(round(float(sfx_volume) / float(VOLUME_STEP)))
	steps = wrapi(steps + direction, 0, VOLUME_STEPS)
	sfx_volume = steps * VOLUME_STEP
	_apply_audio()
	_save()


func adjust_player_fire_volume(direction: int) -> void:
	var steps := int(round(float(player_fire_volume) / float(VOLUME_STEP)))
	steps = wrapi(steps + direction, 0, VOLUME_STEPS)
	player_fire_volume = steps * VOLUME_STEP
	Sfx.set_player_fire_volume(player_fire_volume)
	_save()


func get_crew() -> Dictionary:
	return crew.duplicate(true)


func set_crew(data: Dictionary) -> void:
	crew = data.duplicate(true)
	_save()


func adjust_fps_cap(direction: int) -> void:
	var idx := FPS_OPTIONS.find(fps_cap)
	if idx == -1:
		idx = 0
	idx = wrapi(idx + direction, 0, FPS_OPTIONS.size())
	fps_cap = FPS_OPTIONS[idx]
	_apply_fps()
	_save()


func _apply_audio() -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, sfx_volume <= 0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(sfx_volume) / 100.0, 0.0001)))


func _apply_fps() -> void:
	Engine.max_fps = fps_cap


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	sfx_volume = clampi(int(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0, 100)
	player_fire_volume = clampi(int(cfg.get_value("audio", "player_fire_volume", player_fire_volume)), 0, 100)
	fps_cap = int(cfg.get_value("video", "fps_cap", fps_cap))
	if not FPS_OPTIONS.has(fps_cap):
		fps_cap = 0
	var loaded_crew = cfg.get_value("players", "crew", {})
	if typeof(loaded_crew) == TYPE_DICTIONARY:
		crew = loaded_crew
	accessibility_mode = bool(cfg.get_value("accessibility", "enabled", false))
	var loaded_damage := float(cfg.get_value("accessibility", "player_damage_modifier", 1.0))
	player_damage_modifier = clampf(round(loaded_damage * 10.0) / 10.0, ACCESSIBILITY_DAMAGE_MIN, ACCESSIBILITY_DAMAGE_MAX)
	player_start_lives = clampi(
		int(cfg.get_value("accessibility", "player_start_lives", Config.START_LIVES)),
		ACCESSIBILITY_LIVES_MIN,
		ACCESSIBILITY_LIVES_MAX
	)
	if not accessibility_mode:
		_reset_accessibility_values()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "player_fire_volume", player_fire_volume)
	cfg.set_value("video", "fps_cap", fps_cap)
	cfg.set_value("players", "crew", crew)
	cfg.set_value("accessibility", "enabled", accessibility_mode)
	cfg.set_value("accessibility", "player_damage_modifier", player_damage_modifier)
	cfg.set_value("accessibility", "player_start_lives", player_start_lives)
	cfg.save(SAVE_PATH)
