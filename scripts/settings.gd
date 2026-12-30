extends Node

const SAVE_PATH := "user://settings.cfg"
const FPS_OPTIONS := [0, 60, 75, 90, 120, 144, 240]
const VOLUME_STEP := 10
const VOLUME_STEPS := 11

var sfx_volume := 80
## Relative to the rest of the SFX, in percent.
var player_fire_volume := 100
var fps_cap := 0
## Last crew setup from the Players setup screen; empty until a game was started once.
var crew := {}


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


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "player_fire_volume", player_fire_volume)
	cfg.set_value("video", "fps_cap", fps_cap)
	cfg.set_value("players", "crew", crew)
	cfg.save(SAVE_PATH)
