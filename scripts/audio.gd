extends Node

const SOUND_DIR := "res://assets/audio/sfx/"
const POOL_SIZE := 24

## Player weapon sounds controlled by the dedicated Player Fire Volume setting.
const PLAYER_FIRE_SOUNDS := ["jeep_cannon", "heli_missile", "heli_gun45"]

## Per-sound base volume in dB. Frequent sounds sit lower in the mix.
const VOLUMES := {
	"jeep_cannon": -7.0,
	"heli_missile": -9.0,
	"heli_gun45": -14.0,
	"enemy_missile_launch": -8.0,
	"homing_missile_launch": -8.0,
	"explosion_small": -6.0,
	"explosion_player": -2.0,
	"shield_pickup": -4.0,
	"shield_break": -3.0,
	"power_shot_pickup": -4.0,
	"shield_contact_tick": -12.0,
	"menu_move": -12.0,
	"menu_accept": -8.0,
	"menu_back": -8.0,
	"game_over": -4.0,
	"player_out": -2.0,
	"extra_life": -3.0,
	"victory": -4.0,
	"continue": -5.0,
}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
## Player fire volume relative to the rest of the SFX, in percent.
var player_fire_volume := 100


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	for sound_name in VOLUMES:
		var path: String = SOUND_DIR + str(sound_name) + ".wav"
		if ResourceLoader.exists(path):
			_streams[sound_name] = load(path)
		else:
			push_warning("Missing SFX: " + path)
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)


func set_player_fire_volume(percent: int) -> void:
	player_fire_volume = clampi(percent, 0, 100)


func play(sound: String, volume_offset_db := 0.0, pitch_jitter := 0.06) -> void:
	if not _streams.has(sound):
		return
	var extra_db := volume_offset_db
	if PLAYER_FIRE_SOUNDS.has(sound):
		if player_fire_volume <= 0:
			return
		extra_db += linear_to_db(float(player_fire_volume) / 100.0)
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound]
	player.volume_db = float(VOLUMES.get(sound, 0.0)) + extra_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


## Stop all pooled players and drop their streams before quitting so the audio
## server does not keep a playback alive through engine teardown.
func shutdown() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	_streams.clear()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
