extends "res://scripts/enemies/enemy_base.gd"

const HALF_WIDTH := 56.0
const NOSE_OFFSET := 44.0
const HELI_TARGET_BIAS := 0.7

@export var missile_scene: PackedScene
@export var fire_chance := 0.2
@export var missile_speed := 150.0
@export var windup_time_min := 0.22
@export var windup_time_max := 0.32
@export var min_target_distance_x := 100.0
@export var max_active_missiles := 3
@export var launch_spacing_ms := 600

@onready var _glow: Polygon2D = $FireGlow

var _projectiles: Node2D
var _window1_x := 0.0
var _window2_x := 0.0
var _rolled1 := false
var _rolled2 := false
var _charging := false
var _charge_left := 0.0


func _ready() -> void:
	super()
	add_to_group("enemy_heli")
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")
	var screen_width := float(ProjectSettings.get_setting("display/window/size/viewport_width", 640))
	var half_screen := screen_width * 0.5
	var fully_visible_x := half_screen - HALF_WIDTH
	var speed_abs := absf(speed)
	_window1_x = fully_visible_x - speed_abs * randf_range(0.15, 0.45)
	_window2_x = -half_screen + (half_screen * 2.0) / 3.0 + randf_range(-30.0, 30.0)


func _physics_process(delta: float) -> void:
	var prev_x := position.x
	super(delta)
	if _spent:
		return
	if _charging:
		_charge_left -= delta
		if _charge_left <= 0.0:
			_charging = false
			_glow.visible = false
			_try_fire()
	_check_windows(prev_x)


func _check_windows(prev_x: float) -> void:
	if not _rolled1 and prev_x > _window1_x and position.x <= _window1_x:
		_rolled1 = true
		_attempt_fire()
	if not _rolled2 and prev_x > _window2_x and position.x <= _window2_x:
		_rolled2 = true
		_attempt_fire()


func _attempt_fire() -> void:
	if _charging or _spent:
		return
	if randf() >= fire_chance:
		return
	_charging = true
	_charge_left = randf_range(windup_time_min, windup_time_max)
	_glow.visible = true


func _try_fire() -> void:
	if _spent or missile_scene == null:
		return
	var target := _pick_target()
	if target == null:
		return
	# Skip point-blank shots; there is no fair way to dodge those.
	if absf(target.global_position.x - global_position.x) < min_target_distance_x:
		return
	if not _can_launch():
		return
	var dir := global_position.direction_to(target.global_position)
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = global_position + dir * NOSE_OFFSET
	missile.rotation = dir.angle()
	missile.speed = missile_speed
	Sfx.play("enemy_missile_launch")


func _pick_target() -> Node2D:
	var heli := _player_in_group("player_heli")
	var jeep := _player_in_group("player_jeep")
	if heli != null and jeep != null:
		return heli if randf() < HELI_TARGET_BIAS else jeep
	if heli != null:
		return heli
	return jeep


func _player_in_group(group_name: String) -> Node2D:
	for player in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.is_alive():
			return player
	return null


func _can_launch() -> bool:
	var missiles := get_tree().get_nodes_in_group("enemy_missiles")
	if missiles.size() >= max_active_missiles:
		return false
	var now := Time.get_ticks_msec()
	for missile in missiles:
		if now - missile.spawn_msec < launch_spacing_ms:
			return false
	return true
