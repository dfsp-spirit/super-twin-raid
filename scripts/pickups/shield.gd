extends Area2D

const Config := preload("res://scripts/game_config.gd")
const OFFSCREEN_X := -360.0
const DAMAGE := 5
const COLOR_FULL := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_EMPTY := Color(0.95, 0.15, 0.12, 1.0)

## True for the airborne shield meant for the helicopter, false for ground shield for jeep.
@export var for_heli := false
@export var max_hp := 14

@onready var _visual: Polygon2D = $Visual

var _hp := 0.0
var _spent := false
var _last_shooter: Node = null


func _ready() -> void:
	_hp = max_hp
	collision_mask = 4 if for_heli else 2
	add_to_group("shield_pickups")
	body_entered.connect(_on_body_entered)
	_update_color()


func _physics_process(delta: float) -> void:
	position.x -= Config.SCROLL_SPEED * delta
	if position.x < OFFSCREEN_X:
		queue_free()


func take_hit(damage: float, source: Node = null) -> void:
	if _spent:
		return
	if source != null and is_instance_valid(source):
		_last_shooter = source
	_hp -= damage
	if _hp <= 0:
		_detonate()
	else:
		_update_color()


func _update_color() -> void:
	var t := 1.0 - float(_hp) / float(max_hp)
	_visual.color = COLOR_FULL.lerp(COLOR_EMPTY, clampf(t, 0.0, 1.0))


func _on_body_entered(body: Node) -> void:
	if _spent:
		return
	if body.has_method("grant_shield"):
		_spent = true
		body.grant_shield()
		queue_free()


func _detonate() -> void:
	if _spent:
		return
	_spent = true
	Sfx.play("shield_break")
	_spawn_flash()
	var screen_rect := get_viewport().get_visible_rect().grow(24.0)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_inside_tree():
			continue
		var screen_pos: Vector2 = enemy.get_global_transform_with_canvas().origin
		if screen_rect.has_point(screen_pos) and enemy.has_method("take_hit"):
			enemy.take_hit(Settings.scale_player_damage(float(DAMAGE)), _last_shooter)
	queue_free()


func _spawn_flash() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	var flash := ColorRect.new()
	flash.color = Color(1.0, 1.0, 1.0, 0.7)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().root.add_child(layer)
	layer.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := flash.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.25)
	tween.tween_callback(layer.queue_free)
