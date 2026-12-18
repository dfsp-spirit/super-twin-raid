extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")
const HALF_WIDTH := 26.0

## Laser-guided FLAK: tracks the helicopter with a red targeting laser during
## its setup, then fires a fast burst of indestructible gatling bullets with
## spread at the helicopter. Priority target.

enum Phase { ENTERING, AIMING, FIRING, COOLDOWN }

@export var bullet_scene: PackedScene
@export var aim_time := 1.0
@export var cooldown_time := 1.8
@export var burst_count := 12
@export var fire_interval := 0.045
@export var bullet_speed := 520.0
@export var aim_spread := 0.10

@onready var _pivot: Node2D = $BarrelPivot
@onready var _muzzle: Marker2D = $BarrelPivot/Muzzle
@onready var _laser: Line2D = $Laser

var _projectiles: Node2D
var _screen_half_width := 320.0
var _phase := Phase.ENTERING
var _timer := 0.0
var _left := 0
var _fire_timer := 0.0


func _ready() -> void:
	speed = -Config.SCROLL_SPEED
	super()
	add_to_group("flak_turret")
	_screen_half_width = float(
		ProjectSettings.get_setting("display/window/size/viewport_width", 640)
	) * 0.5
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent or is_queued_for_deletion():
		return
	if _phase != Phase.ENTERING and position.x < -_screen_half_width:
		_laser.visible = false
		return
	match _phase:
		Phase.ENTERING:
			if position.x <= _screen_half_width - HALF_WIDTH:
				_start_aiming()
		Phase.AIMING:
			_update_aim()
			_timer -= delta
			if _timer <= 0.0:
				_laser.visible = false
				_phase = Phase.FIRING
				_left = burst_count
				_fire_timer = 0.0
		Phase.FIRING:
			_update_aim()
			_fire_timer -= delta
			if _fire_timer <= 0.0:
				_fire_timer = fire_interval
				_fire()
				_left -= 1
				if _left <= 0:
					_phase = Phase.COOLDOWN
					_timer = cooldown_time
		Phase.COOLDOWN:
			_timer -= delta
			if _timer <= 0.0:
				_start_aiming()


func _start_aiming() -> void:
	_phase = Phase.AIMING
	_timer = aim_time
	_laser.visible = true


func _update_aim() -> void:
	var target := _pick_target()
	if target == null:
		_laser.visible = false
		return
	var pivot_pos := _pivot.global_position
	var dir := pivot_pos.direction_to(target.global_position)
	# Barrel polygon points left, so left-side angle = direction angle - PI.
	_pivot.rotation = dir.angle() - PI
	_laser.points = PackedVector2Array([
		to_local(_muzzle.global_position),
		to_local(target.global_position),
	])


func _fire() -> void:
	if bullet_scene == null:
		return
	var target := _pick_target()
	if target == null:
		return
	var muzzle_pos := _muzzle.global_position
	var dir := muzzle_pos.direction_to(target.global_position)
	dir = dir.rotated(randf_range(-aim_spread, aim_spread))
	var bullet := bullet_scene.instantiate()
	_projectiles.add_child(bullet)
	bullet.global_position = muzzle_pos
	bullet.rotation = dir.angle()
	bullet.speed = bullet_speed
	Sfx.play("heli_gun45", -3.0, 0.15)


func _pick_target() -> Node2D:
	var heli := _player_in_group("player_heli")
	if heli != null:
		return heli
	return _player_in_group("player_jeep")


func _player_in_group(group_name: String) -> Node2D:
	for player in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.is_alive():
			return player
	return null
