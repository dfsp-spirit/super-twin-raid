extends "res://scripts/enemies/enemy_base.gd"

## Large Tank Boss: drives in from the right and holds position while
## alternating bursts of indestructible unguided and destructible homing
## missiles at both players. When its upper launcher is destroyed (phase 1)
## it turns into a fleeing wreck that speeds left along the ground — the jeep
## must jump over it. The wreck still takes damage but has so much health that
## killing it is rare.

enum Phase { ENTERING, ATTACKING, FLEEING }

@export var missile_scene: PackedScene
@export var homing_scene: PackedScene
@export var hold_x := 160.0
@export var idle_time := 1.2
@export var burst_interval := 0.18
@export var unguided_per_burst := 4
@export var guided_per_burst := 3
@export var unguided_speed := 170.0
@export var guided_speed := 130.0
@export var min_target_distance_x := 90.0
@export var phase1_score := 300
@export var phase2_hp := 40
@export var flee_speed := 320.0
@export var flee_accel := 240.0

@onready var _muzzle: Marker2D = $UpperPart/Muzzle
@onready var _upper_part: Node2D = $UpperPart
@onready var _wreck: Polygon2D = $Wreck

var _projectiles: Node2D
var _phase := Phase.ENTERING
var _attacking := false
var _guided_phase := false
var _burst_left := 0
var _burst_timer := 0.0
var _attack_timer := 1.0
var _target_toggle := true


func _ready() -> void:
	speed = -160.0
	super()
	add_to_group("boss")
	_projectiles = get_tree().get_first_node_in_group("projectile_container")
	if _projectiles == null:
		_projectiles = get_parent().get_parent().get_node("Projectiles")


func _physics_process(delta: float) -> void:
	super(delta)
	if _spent:
		return
	match _phase:
		Phase.ENTERING:
			if position.x <= hold_x:
				position.x = hold_x
				speed = 0.0
				_phase = Phase.ATTACKING
				_attack_timer = 1.0
		Phase.ATTACKING:
			_update_attack(delta)
		Phase.FLEEING:
			speed = move_toward(speed, -flee_speed, flee_accel * delta)


func _update_attack(delta: float) -> void:
	if not _attacking:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_attacking = true
			_guided_phase = not _guided_phase
			_burst_left = guided_per_burst if _guided_phase else unguided_per_burst
			_burst_timer = 0.0
		return
	_burst_timer -= delta
	if _burst_timer > 0.0:
		return
	_burst_timer = burst_interval
	_fire_one(_guided_phase)
	_burst_left -= 1
	if _burst_left <= 0:
		_attacking = false
		_attack_timer = idle_time


func _fire_one(guided: bool) -> void:
	var target := _pick_target()
	if target == null:
		return
	var muzzle_pos := _muzzle.global_position
	if absf(target.global_position.x - muzzle_pos.x) < min_target_distance_x:
		return
	var dir := muzzle_pos.direction_to(target.global_position)
	if guided:
		if homing_scene == null:
			return
		var homing := homing_scene.instantiate()
		_projectiles.add_child(homing)
		homing.global_position = muzzle_pos
		homing.rotation = dir.angle()
		homing.speed = guided_speed
		homing.target = target
		Sfx.play("homing_missile_launch")
	else:
		if missile_scene == null:
			return
		var missile := missile_scene.instantiate()
		_projectiles.add_child(missile)
		missile.global_position = muzzle_pos
		missile.rotation = dir.angle()
		missile.speed = unguided_speed
		Sfx.play("enemy_missile_launch")


func _pick_target() -> Node2D:
	var heli := _player_in_group("player_heli")
	var jeep := _player_in_group("player_jeep")
	_target_toggle = not _target_toggle
	if heli != null and jeep != null:
		return heli if _target_toggle else jeep
	if heli != null:
		return heli
	return jeep


func _player_in_group(group_name: String) -> Node2D:
	for player in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(player) and player.is_inside_tree() and not player.is_queued_for_deletion() and player.is_alive():
			return player
	return null


func take_hit(damage: float, source: Node = null) -> void:
	if _spent:
		return
	if _phase == Phase.FLEEING:
		super.take_hit(damage, source)
		return
	_hp -= damage
	_flash = 0.08
	if _hp <= 0:
		_enter_fleeing_phase(source)


func _enter_fleeing_phase(killer: Node) -> void:
	_phase = Phase.FLEEING
	_attacking = false
	_hp = phase2_hp
	_upper_part.visible = false
	_wreck.visible = true
	if phase1_score > 0:
		var game := get_tree().get_first_node_in_group("game")
		if game != null and game.has_method("award_score"):
			game.award_score(killer, phase1_score, true)
	Sfx.play("explosion_player")
	var explosion := EXPLOSION_SCENE.instantiate()
	explosion.position = position + Vector2(-20.0, -36.0)
	get_parent().add_child(explosion)
	speed = 0.0
