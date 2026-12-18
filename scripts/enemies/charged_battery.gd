extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")
const HALF_WIDTH := 28.0

## Ground turret whose barrel swivels up from horizontal to 45 degrees during
## a visible charge-up, then fires a fast volley of indestructible unguided
## missiles at the helicopter. Priority target.

enum Phase { ENTERING, CHARGING, FIRING, COOLDOWN }

@export var missile_scene: PackedScene
@export var charge_time := 1.2
@export var cooldown_time := 2.2
@export var volley_count := 3
@export var fire_interval := 0.12
@export var missile_speed := 320.0

@onready var _pivot: Node2D = $BarrelPivot
@onready var _muzzle: Marker2D = $BarrelPivot/Muzzle
@onready var _glow: Polygon2D = $ChargeGlow

var _projectiles: Node2D
var _screen_half_width := 320.0
var _phase := Phase.ENTERING
var _timer := 0.0
var _left := 0
var _fire_timer := 0.0


func _ready() -> void:
	speed = -Config.SCROLL_SPEED
	super()
	add_to_group("charged_battery")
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
		_glow.visible = false
		return
	match _phase:
		Phase.ENTERING:
			if position.x <= _screen_half_width - HALF_WIDTH:
				_phase = Phase.CHARGING
				_timer = charge_time
				_pivot.rotation = 0.0
				_glow.visible = true
		Phase.CHARGING:
			_timer -= delta
			var progress := 1.0 - clampf(_timer / charge_time, 0.0, 1.0)
			_pivot.rotation = progress * PI / 4.0
			if _timer <= 0.0:
				_pivot.rotation = PI / 4.0
				_glow.visible = false
				_phase = Phase.FIRING
				_left = volley_count
				_fire_timer = 0.0
		Phase.FIRING:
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
				_phase = Phase.CHARGING
				_timer = charge_time
				_pivot.rotation = 0.0
				_glow.visible = true


func _fire() -> void:
	if missile_scene == null:
		return
	var target := _pick_target()
	if target == null:
		return
	var muzzle_pos := _muzzle.global_position
	var dir := muzzle_pos.direction_to(target.global_position)
	var missile := missile_scene.instantiate()
	_projectiles.add_child(missile)
	missile.global_position = muzzle_pos
	missile.rotation = dir.angle()
	missile.speed = missile_speed
	Sfx.play("enemy_missile_launch", -2.0, 0.08)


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
