extends Area2D

const EXPLOSION_SCENE := preload("res://scenes/effects/explosion.tscn")
const OFFSCREEN_X := -360.0

@export var max_hp := 2
## Screen-space velocity. Stays in playfield/screen coordinates: 0 hangs still
## on screen, negative approaches, positive drifts back.
@export var speed := -280.0
@export var score_value := 10
## Bosses set this so both players receive the score for the kill.
@export var shared_score := false
## Stat tracking key shown on the results screen.
@export var kind := "enemy"

var _hp := 0.0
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
		return
	if _spent:
		return
	# body_entered only fires once, so keep checking while overlapping.
	for body in get_overlapping_bodies():
		if body.has_method("hit"):
			body.hit()


func get_hp() -> float:
	return _hp


func take_hit(damage: float, source: Node = null) -> void:
	if _spent:
		return
	_hp -= damage
	_flash = 0.08
	if _hp <= 0:
		_die(source)


func _on_body_entered(body: Node) -> void:
	if body.has_method("hit"):
		body.hit()


func _die(killer: Node = null) -> void:
	if _spent:
		return
	_spent = true
	if score_value > 0:
		var game := get_tree().get_first_node_in_group("game")
		if game != null and game.has_method("award_score"):
			game.award_score(killer, score_value, shared_score, kind)
	Sfx.play("explosion_small", 0.0, 0.12)
	var explosion := EXPLOSION_SCENE.instantiate()
	# Same parent as the enemy, so the local position carries over directly.
	explosion.position = position
	get_parent().add_child(explosion)
	queue_free()
