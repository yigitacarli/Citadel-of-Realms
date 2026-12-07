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
var _start_x: float = 0.0
var _base_y: float = 0.0
var _total_dist: float = 1.0
var _arc_height: float = 0.0


func setup(start_pos: Vector2, wall_x: float, dmg: int, heavy: bool = false, proj_speed: float = 420.0) -> void:
	global_position = start_pos
	target_x = wall_x
	damage = dmg
	is_heavy = heavy
	speed = proj_speed
	_start_x = start_pos.x
	_base_y = start_pos.y
	_total_dist = maxf(1.0, start_pos.x - wall_x)
	_arc_height = clampf(_total_dist * 0.19, 60.0, 210.0) if is_heavy else 0.0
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
	if is_heavy:
		var progress: float = clampf((_start_x - position.x) / _total_dist, 0.0, 1.0)
		position.y = _base_y - 4.0 * _arc_height * progress * (1.0 - progress)
	else:
		position.y += sin(_time * 14.0) * 18.0 * delta

	_trail.push_front(global_position)
	if _trail.size() > 8:
		_trail.pop_back()
	queue_redraw()

	if position.x <= target_x:
		if get_parent() is Node2D:
			var spark_col: Color = Color(1.0, 0.52, 0.16, 1.0) if is_heavy else Color(0.32, 0.95, 0.88, 1.0)
			VfxHelper.spawn_hit_sparks(get_parent() as Node2D, global_position, spark_col)
		hit_wall.emit(damage, is_heavy)
		queue_free()


func _draw() -> void:
	if is_heavy:
		_draw_siege_boulder()
		return
	# Glowing comet tail trailing behind the bolt (to the right)
	for i in range(1, _trail.size()):
		var t: float = 1.0 - float(i) / float(_trail.size())
		var local_pt: Vector2 = to_local(_trail[i])
		var r: float = 8.0 * t
		draw_circle(local_pt, r, Color(0.24, 0.88, 0.84, 0.36 * t))

	var pulse: float = 0.88 + 0.16 * sin(_time * 22.0)
	var base_r: float = 12.0 * pulse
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


func _draw_siege_boulder() -> void:
	for i in range(1, _trail.size()):
		var t: float = 1.0 - float(i) / float(_trail.size())
		var local_pt: Vector2 = to_local(_trail[i])
		draw_circle(local_pt, 13.0 * t, Color(0.95, 0.42, 0.12, 0.38 * t))
		draw_circle(local_pt, 8.0 * t, Color(0.25, 0.18, 0.14, 0.30 * t))

	var base_r: float = 20.0
	draw_circle(Vector2.ZERO, base_r * 1.38, Color(1.0, 0.44, 0.10, 0.34))
	var rot: float = -_time * 6.5
	var rock := PackedVector2Array()
	for k in range(7):
		var a: float = rot + TAU * float(k) / 7.0
		var rr: float = base_r * (0.86 if k % 2 == 0 else 1.05)
		rock.append(Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(rock, Color(0.26, 0.22, 0.20, 1.0))
	draw_circle(Vector2.ZERO, base_r * 0.52, Color(1.0, 0.55, 0.16, 0.85))
	draw_circle(Vector2.ZERO, base_r * 0.25, Color(1.0, 0.88, 0.45, 0.95))
