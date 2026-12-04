class_name EnemyProjectile
extends Node2D

signal hit_wall(damage: int, is_heavy: bool)

var speed: float = 420.0
var damage: int = 8
var is_heavy: bool = false
var target_x: float = 260.0
var frozen: bool = false

var _time: float = 0.0
var _trail: Array[Vector2] = []


func setup(start_pos: Vector2, wall_x: float, dmg: int, heavy: bool = false, proj_speed: float = 420.0) -> void:
	global_position = start_pos
	target_x = wall_x
	damage = dmg
	is_heavy = heavy
	speed = proj_speed
	_trail.clear()
	_trail.append(global_position)
	var outer: Node = get_node_or_null("OuterGlow")
	var core: Node = get_node_or_null("Core")
	if outer != null:
		outer.visible = false
	if core != null:
		core.visible = false


func _physics_process(delta: float) -> void:
	if frozen:
		return
	_time += delta
	position.x -= speed * delta
	position.y += sin(_time * 14.0) * 18.0 * delta

	_trail.push_front(global_position)
	if _trail.size() > 8:
		_trail.pop_back()
	queue_redraw()

	if position.x <= target_x:
		if get_parent() is Node2D:
			VfxHelper.spawn_hit_sparks(get_parent() as Node2D, global_position, Color(0.32, 0.95, 0.88, 1.0))
		hit_wall.emit(damage, is_heavy)
		queue_free()


func _draw() -> void:
	# Glowing comet tail trailing behind the bolt (to the right)
	for i in range(1, _trail.size()):
		var t: float = 1.0 - float(i) / float(_trail.size())
		var local_pt: Vector2 = to_local(_trail[i])
		var r: float = (11.0 if is_heavy else 8.0) * t
		draw_circle(local_pt, r, Color(0.24, 0.88, 0.84, 0.36 * t))

	var pulse: float = 0.88 + 0.16 * sin(_time * 22.0)
	var base_r: float = (16.0 if is_heavy else 12.0) * pulse
	# Outer turquoise aura
	draw_circle(Vector2.ZERO, base_r * 1.45, Color(0.20, 0.85, 0.82, 0.28))
	draw_circle(Vector2.ZERO, base_r, Color(0.30, 0.96, 0.90, 0.78))
	# Rotating diamond arcane spark
	var rot: float = _time * 9.0
	var pts := PackedVector2Array()
	for k in range(4):
		var a: float = rot + float(k) * PI * 0.5
		pts.append(Vector2(cos(a), sin(a)) * (base_r * 0.85))
	draw_colored_polygon(pts, Color(0.88, 1.0, 0.98, 0.95))
	draw_circle(Vector2.ZERO, base_r * 0.42, Color(1.0, 1.0, 1.0, 1.0))
