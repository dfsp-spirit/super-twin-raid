extends Area2D

const EXPLOSION_SCENE := preload("res://scenes/effects/explosion.tscn")
const OFFSCREEN_X := -360.0

@export var max_hp := 2
## Screen-space velocity. Stays in playfield/screen coordinates: 0 hangs still
## on screen, negative approaches, positive drifts back.
@export var speed := -280.0

var _hp := 0
var _spent := false
var _flash := 0.0


func _ready() -> void:
	_hp = max_hp
	add_to_group("enemies")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position.x += speed * delta
	if _flash > 0.0:
		_flash -= delta
		modulate = Color(2.5, 2.5, 2.5) if _flash > 0.0 else Color.WHITE
	if position.x < OFFSCREEN_X:
		queue_free()


func get_hp() -> int:
	return _hp


func take_hit(damage: int) -> void:
	if _spent:
		return
	_hp -= damage
	_flash = 0.08
	if _hp <= 0:
		_die()


func _on_body_entered(body: Node) -> void:
	if body.has_method("hit"):
		body.hit()
	_die()


func _die() -> void:
	if _spent:
		return
	_spent = true
	var explosion := EXPLOSION_SCENE.instantiate()
	# Same parent as the enemy, so the local position carries over directly.
	explosion.position = position
	get_parent().add_child(explosion)
	queue_free()
