class_name Heli
extends CharacterBody2D

const PadInput := preload("res://scripts/pad_input.gd")
const Config := preload("res://scripts/game_config.gd")
const EXPLOSION_SCENE := preload("res://scenes/effects/explosion.tscn")

const SPEED := 280.0
const ACCELERATION := 2400.0
const FRICTION := 3000.0
const FIRE_COOLDOWN := 0.09
const BULLET_SPEED := 900.0
const POWER_SHOT_OFFSET := Vector2(40, 6)
const SHIELD_TIME := 8.0
const ROTOR_SPEED := 26.0
const MIN_X := -290.0
const MAX_X := 290.0
const MIN_Y := -160.0
const MAX_Y := 50.0

@export var bullet_scene: PackedScene

## Gamepad device id, or -1 for keyboard only.
var pad_device := -1
var lives := 0
var score := 0
var has_power_shot := false
var lives_lost := 0
var bonus_lives_collected := 0
var kills := {}

@onready var _rotor: Polygon2D = $Rotor
@onready var _shield_bubble: Polygon2D = $ShieldBubble
@onready var _shield_aura: Area2D = $ShieldAura
@onready var _projectiles: Node2D = get_parent().get_node("Projectiles")

var _alive := true
var _out := false
var _base_collision_layer := 0
var _fire_timer := 0.0
var _autofire := false
var _autofire_was_down := false
var _rotor_phase := 0.0
var _invulnerable := 0.0
var _shield_time := 0.0
var _shield_tick := 0.0
var _respawn_left := 0.0


func _ready() -> void:
	_base_collision_layer = collision_layer
	lives = Settings.get_start_lives()
	add_to_group("player_heli")
	add_to_group("players")


## Disable this vehicle entirely when it is not part of the run (solo play).
func deactivate() -> void:
	_alive = false
	visible = false
	collision_layer = 0
	collision_mask = 0
	remove_from_group("player_heli")
	remove_from_group("players")
	set_physics_process(false)
	set_process(false)


func _physics_process(delta: float) -> void:
	if not _alive:
		if not _out:
			_respawn_left -= delta
			if _respawn_left <= 0.0:
				_respawn()
		return
	var direction := PadInput.move(pad_device, "heli_left", "heli_right", "heli_up", "heli_down")
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction.normalized() * SPEED, ACCELERATION * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)

	position += velocity * delta
	position.x = clampf(position.x, MIN_X, MAX_X)
	position.y = clampf(position.y, MIN_Y, MAX_Y)

	var autofire_down := PadInput.down(pad_device, "heli_autofire", [JOY_BUTTON_Y])
	if autofire_down and not _autofire_was_down:
		_autofire = not _autofire
	_autofire_was_down = autofire_down

	_fire_timer -= delta
	var fire_down := PadInput.down(pad_device, "heli_fire", [JOY_BUTTON_X], JOY_AXIS_TRIGGER_RIGHT)
	if (fire_down or _autofire) and _fire_timer <= 0.0:
		_fire_timer = FIRE_COOLDOWN
		_shoot()

	if has_shield():
		_shield_tick -= delta
		if _shield_tick <= 0.0:
			_shield_tick = Config.SHIELD_CONTACT_INTERVAL
			_damage_touching_enemies()


func _process(delta: float) -> void:
	if not _alive:
		return
	# Fake a spinning rotor by squashing the rotor bar horizontally.
	_rotor_phase += delta * ROTOR_SPEED
	_rotor.scale.x = maxf(absf(cos(_rotor_phase)), 0.15)

	if _shield_time > 0.0:
		_shield_time = maxf(_shield_time - delta, 0.0)
		_shield_bubble.visible = _shield_time > 0.0
	if _invulnerable > 0.0:
		_invulnerable -= delta
		modulate.a = 0.35 if int(_invulnerable * 20.0) % 2 == 0 else 1.0
		if _invulnerable <= 0.0:
			modulate.a = 1.0


## Called by enemies and enemy projectiles on contact.
func hit() -> void:
	if not _alive or is_invulnerable():
		return
	_die()


func _die() -> void:
	_alive = false
	has_power_shot = false
	_shield_time = 0.0
	_shield_bubble.visible = false
	_invulnerable = 0.0
	modulate.a = 1.0
	lives -= 1
	lives_lost += 1
	Sfx.play("explosion_player")
	var explosion := EXPLOSION_SCENE.instantiate()
	get_parent().add_child(explosion)
	explosion.position = position
	collision_layer = 0
	visible = false
	velocity = Vector2.ZERO
	_autofire = false
	if lives <= 0:
		_out = true
	else:
		_respawn_left = Config.RESPAWN_DELAY


func _respawn() -> void:
	_alive = true
	visible = true
	collision_layer = _base_collision_layer
	_invulnerable = Config.RESPAWN_INVULNERABLE
	velocity = Vector2.ZERO
	reset_input()
	_clear_enemies_around()


func _clear_enemies_around() -> void:
	var radius_sq := Config.RESPAWN_BLAST_RADIUS * Config.RESPAWN_BLAST_RADIUS
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if enemy.global_position.distance_squared_to(global_position) <= radius_sq and enemy.has_method("take_hit"):
			enemy.take_hit(Settings.scale_player_damage(Config.RESPAWN_BLAST_DAMAGE), self)


func _damage_touching_enemies() -> void:
	var hit_any := false
	for enemy in _shield_aura.get_overlapping_areas():
		if enemy.has_method("take_hit"):
			enemy.take_hit(Settings.scale_player_damage(Config.SHIELD_CONTACT_DAMAGE), self)
			hit_any = true
	if hit_any:
		Sfx.play("shield_contact_tick")


func grant_power_shot() -> void:
	has_power_shot = true
	Sfx.play("power_shot_pickup")


func grant_shield() -> void:
	_shield_time = SHIELD_TIME
	_shield_bubble.visible = true
	_shield_tick = 0.0
	Sfx.play("shield_pickup")


func is_invulnerable() -> bool:
	return _invulnerable > 0.0 or _shield_time > 0.0


func has_shield() -> bool:
	return _shield_time > 0.0


func is_alive() -> bool:
	return _alive


func is_out() -> bool:
	return _out


func add_score(points: int) -> void:
	if not Settings.scoring_enabled():
		return
	score += points


func add_life() -> void:
	lives += 1
	bonus_lives_collected += 1
	Sfx.play("extra_life")


func record_kill(kind: String) -> void:
	kills[kind] = int(kills.get(kind, 0)) + 1


## Physical fire input only; never true because of auto-fire.
func is_fire_held() -> bool:
	return PadInput.down(pad_device, "heli_fire", [JOY_BUTTON_X], JOY_AXIS_TRIGGER_RIGHT)


## Restore a carried-over out state at level start without playing a death.
func set_out() -> void:
	_out = true
	_alive = false
	visible = false
	collision_layer = 0
	velocity = Vector2.ZERO


## Spend a continue: revives in place with full lives and a reset score.
func apply_continue() -> void:
	_out = false
	lives = Settings.get_start_lives()
	score = 0
	_respawn_left = 0.0
	_respawn()


## Forget held-button edges so nothing queued while paused fires on resume.
func reset_input() -> void:
	_autofire_was_down = PadInput.down(pad_device, "heli_autofire", [JOY_BUTTON_Y])


func _shoot() -> void:
	Sfx.play("heli_missile")
	Sfx.play("heli_gun45")
	_spawn_bullet(Vector2(40, -1), 0.0)
	if has_power_shot:
		_spawn_bullet(POWER_SHOT_OFFSET, 0.0)
	_spawn_bullet(Vector2(26, 10), deg_to_rad(45.0))


func _spawn_bullet(offset: Vector2, angle: float) -> void:
	var bullet := bullet_scene.instantiate()
	_projectiles.add_child(bullet)
	bullet.global_position = global_position + offset
	bullet.rotation = angle
	bullet.speed = BULLET_SPEED
	bullet.source = self
