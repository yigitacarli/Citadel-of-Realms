class_name Castle
extends Node2D

signal damaged(current_hp: int, max_hp: int, is_heavy: bool)
signal destroyed

@export var max_hp: int = 200
@export var wall_front_x: float = 300.0

var current_hp: int = 200
var _flash_timer: float = 0.0

@onready var _wall_sprite: Sprite2D = $WallSprite


func _ready() -> void:
	reset_hp()


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var t: float = _flash_timer / 0.18
		_wall_sprite.modulate = Color(1.0 + 0.35 * t, 1.0 - 0.45 * t, 1.0 - 0.45 * t, 1.0)


func reset_hp() -> void:
	current_hp = max_hp
	_flash_timer = 0.0
	if _wall_sprite != null:
		_wall_sprite.modulate = Color.WHITE


func take_damage(amount: int, is_heavy: bool = false) -> void:
	if current_hp <= 0 or amount <= 0:
		return
	current_hp = maxi(0, current_hp - amount)
	_flash_timer = 0.18
	damaged.emit(current_hp, max_hp, is_heavy)
	if current_hp <= 0:
		destroyed.emit()


func get_hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return float(current_hp) / float(max_hp)
