class_name EnemyProjectile
extends Node2D

signal hit_wall(damage: int, is_heavy: bool)

var speed: float = 420.0
var damage: int = 8
var is_heavy: bool = false
var target_x: float = 260.0


func setup(start_pos: Vector2, wall_x: float, dmg: int, heavy: bool = false, proj_speed: float = 420.0) -> void:
	global_position = start_pos
	target_x = wall_x
	damage = dmg
	is_heavy = heavy
	speed = proj_speed


func _physics_process(delta: float) -> void:
	position.x -= speed * delta
	if position.x <= target_x:
		hit_wall.emit(damage, is_heavy)
		queue_free()
