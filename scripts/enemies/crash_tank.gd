extends "res://scripts/enemies/enemy_base.gd"

const Config := preload("res://scripts/game_config.gd")

enum Phase { FALLING, LANDED }

@export var fall_speed := 70.0
@export var cut_fall_speed := 320.0
@export var land_y := 106.0
@export var drift_speed := Config.SCROLL_SPEED
@export var charge_speed := 320.0
@export var charge_accel := 240.0

@onready var _parachute: Area2D = $Parachute

var _phase := Phase.FALLING
var _fall := 70.0
var _ground_speed := 0.0


func _ready() -> void:
	super()
	add_to_group("crash_tank")
	_fall = fall_speed


func cut_parachute() -> void:
	if _spent or _phase != Phase.FALLING:
		return
	_parachute.collision_layer = 0
	_parachute.visible = false
	_fall = cut_fall_speed
	Sfx.play("shield_contact_tick", -4.0, 0.1)


func _physics_process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		modulate = Color(2.5, 2.5, 2.5) if _flash > 0.0 else Color.WHITE
	if _spent:
		return
	if _phase == Phase.FALLING:
		position.y += _fall * delta
		position.x -= drift_speed * delta
		if position.y >= land_y:
			position.y = land_y
			_phase = Phase.LANDED
			_parachute.visible = false
			_parachute.collision_layer = 0
			_ground_speed = 0.0
			Sfx.play("explosion_small", -10.0, 0.2)
	elif _phase == Phase.LANDED:
		_ground_speed = move_toward(_ground_speed, -charge_speed, charge_accel * delta)
		position.x += _ground_speed * delta
		if position.x < OFFSCREEN_X:
			queue_free()
			return
	for body in get_overlapping_bodies():
		if body.has_method("hit"):
			body.hit()
