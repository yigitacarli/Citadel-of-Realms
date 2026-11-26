class_name WallTurret
extends Node2D

@export var damage: int = 18
@export var fire_interval: float = 1.35
@export var attack_range: float = 920.0
@export var splash_radius: float = 95.0

var entities_container: Node2D = null
var projectiles_container: Node2D = null
var active: bool = true

var _cooldown: float = 0.6
var _bob_time: float = 0.0
var _orb: Polygon2D = null


func _ready() -> void:
	var base := Polygon2D.new()
	base.color = Color(0.55, 0.44, 0.22, 1.0)
	base.polygon = _circle_pts(28.0, 12)
	add_child(base)

	var glow := Polygon2D.new()
	glow.color = Color(0.28, 0.78, 1.0, 0.4)
	glow.polygon = _circle_pts(22.0, 12)
	add_child(glow)

	_orb = Polygon2D.new()
	_orb.color = Color(0.7, 0.95, 1.0, 1.0)
	_orb.polygon = _circle_pts(13.0, 10)
	add_child(_orb)


func _process(delta: float) -> void:
	_bob_time += delta * 4.0
	if _orb != null:
		_orb.position.y = sin(_bob_time) * 4.5

	if not active or entities_container == null:
		return

	_cooldown -= delta
	if _cooldown > 0.0:
		return

	var target: EnemyBase = _find_target()
	if target == null:
		_cooldown = 0.2
		return

	_cooldown = fire_interval
	_fire_orb_at(target)


func _find_target() -> EnemyBase:
	var best: EnemyBase = null
	var best_x: float = 99999.0
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD:
				continue
			if global_position.distance_to(e.global_position) <= attack_range and e.position.x < best_x:
				best_x = e.position.x
				best = e
	return best


func _fire_orb_at(target: EnemyBase) -> void:
	var parent_node: Node2D = projectiles_container if projectiles_container != null else self
	var target_pos: Vector2 = target.global_position + Vector2(0.0, -45.0)
	var orb := Polygon2D.new()
	orb.polygon = _circle_pts(10.0, 10)
	orb.color = Color(0.55, 0.92, 1.0, 1.0)
	orb.global_position = global_position
	orb.z_index = 26
	parent_node.add_child(orb)

	var dist: float = global_position.distance_to(target_pos)
	var travel_t: float = clampf(dist / 980.0, 0.14, 0.55)
	var tw: Tween = orb.create_tween()
	tw.tween_property(orb, "global_position", target_pos, travel_t)
	tw.tween_callback(func() -> void:
		_explode_at(target_pos)
		orb.queue_free()
	)


func _explode_at(pos: Vector2) -> void:
	if entities_container == null:
		return
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD and e.global_position.distance_to(pos) <= splash_radius:
				e.take_hit(damage, 6.0, "wind")
	if projectiles_container != null:
		VfxHelper.spawn_hit_sparks(projectiles_container, pos, Color(0.45, 0.9, 1.0, 1.0))


static func _circle_pts(r: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
