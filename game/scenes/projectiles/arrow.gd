class_name Arrow
extends Area2D

@export var speed: float = 1350.0
@export var damage: int = 12
@export var knockback: float = 18.0

var _velocity: Vector2 = Vector2.ZERO
var _has_hit: bool = false
var _is_crit: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func setup(start_pos: Vector2, angle_rad: float, arrow_damage: int, arrow_speed: float = 1350.0, arrow_knockback: float = 18.0, is_crit: bool = false) -> void:
	global_position = start_pos
	rotation = angle_rad
	damage = arrow_damage
	speed = arrow_speed
	knockback = arrow_knockback
	_is_crit = is_crit
	_velocity = Vector2.RIGHT.rotated(angle_rad) * speed


func _physics_process(delta: float) -> void:
	position += _velocity * delta
	if position.x > 2500.0 or position.x < -300.0 or position.y < -250.0 or position.y > 1350.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	if area.has_method("take_hit"):
		var accepted: bool = area.call("take_hit", damage, knockback, "none", _is_crit)
		if accepted:
			_has_hit = true
			queue_free()
