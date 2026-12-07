class_name EnemyArchetype
extends Node2D

# Phase P4 enemy behavior archetypes attachable to any EnemyBase:
# - "hopper": periodic parabolic leap forward (briefly airborne over moat hazards)
# - "seed_turret": advances to mid-field, roots in place as a mini-turret firing light bolts

const HOP_INTERVAL_S: float = 2.8
const HOP_DURATION_S: float = 0.42
const HOP_DISTANCE_PX: float = 135.0
const HOP_HEIGHT_PX: float = 62.0

const SEED_DEPLOY_X: float = 1280.0
const SEED_FIRE_INTERVAL_S: float = 1.75

var enemy: EnemyBase = null
var archetype: String = ""
var is_hopping: bool = false
var is_deployed: bool = false
var hop_count: int = 0
var seed_shots_fired: int = 0

var _timer: float = 1.4
var _hop_elapsed: float = 0.0
var _hop_start_x: float = 0.0
var _hop_target_x: float = 0.0
var _pulse: float = 0.0
var _orig_speed: float = 95.0
var _badge: Label = null


func attach(target: EnemyBase, arch_type: String) -> void:
	name = "EnemyArchetype"
	enemy = target
	archetype = arch_type
	_orig_speed = target.move_speed
	z_index = 14
	if archetype == "hopper":
		_timer = 1.6
		_add_badge("⤴ ZIPLAYAN", Color(0.56, 0.96, 1.0))
	elif archetype == "seed_turret":
		_timer = SEED_FIRE_INTERVAL_S * 0.6
		_add_badge("◉ KULE-TOHUM", Color(1.0, 0.78, 0.34))


func trigger_hop_now() -> bool:
	if archetype != "hopper" or enemy == null or is_hopping or enemy.state != EnemyBase.State.WALK:
		return false
	if enemy.position.x <= enemy.wall_stop_x + 90.0:
		return false
	is_hopping = true
	_hop_elapsed = 0.0
	_hop_start_x = enemy.position.x
	_hop_target_x = maxf(enemy.wall_stop_x + 12.0, enemy.position.x - HOP_DISTANCE_PX)
	enemy.flying = true
	hop_count += 1
	queue_redraw()
	return true


func deploy_seed_now() -> bool:
	if archetype != "seed_turret" or enemy == null or is_deployed or enemy.state == EnemyBase.State.DEAD:
		return false
	is_deployed = true
	enemy.move_speed = 0.0
	enemy.ranged = true
	_timer = SEED_FIRE_INTERVAL_S * 0.5
	queue_redraw()
	return true


func _physics_process(delta: float) -> void:
	if enemy == null or not is_instance_valid(enemy) or enemy.battle_frozen or enemy.state == EnemyBase.State.DEAD:
		return
	if enemy.is_frozen() or enemy._stun_timer > 0.0:
		if is_hopping:
			_finish_hop()
		return

	_pulse += delta * 6.0
	match archetype:
		"hopper":
			_tick_hopper(delta)
		"seed_turret":
			_tick_seed_turret(delta)


func _tick_hopper(delta: float) -> void:
	if is_hopping:
		_hop_elapsed += delta
		var t: float = clampf(_hop_elapsed / HOP_DURATION_S, 0.0, 1.0)
		enemy.position.x = lerpf(_hop_start_x, _hop_target_x, t)
		var arc_y: float = -4.0 * HOP_HEIGHT_PX * t * (1.0 - t)
		var vis: Node2D = enemy.get_node_or_null("Visual") as Node2D
		if vis != null:
			vis.position.y = arc_y
		queue_redraw()
		if t >= 1.0:
			_finish_hop()
		return

	if enemy.state != EnemyBase.State.WALK:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = HOP_INTERVAL_S
		trigger_hop_now()


func _finish_hop() -> void:
	is_hopping = false
	if enemy != null and is_instance_valid(enemy):
		enemy.flying = false
		var vis: Node2D = enemy.get_node_or_null("Visual") as Node2D
		if vis != null:
			vis.position.y = 0.0
	queue_redraw()


func _tick_seed_turret(delta: float) -> void:
	if not is_deployed:
		if enemy.position.x <= SEED_DEPLOY_X:
			deploy_seed_now()
		return
	queue_redraw()
	_timer -= delta
	if _timer <= 0.0:
		_timer = SEED_FIRE_INTERVAL_S
		var dmg: int = maxi(2, int(round(float(enemy.atk) * 0.72)))
		seed_shots_fired += 1
		enemy.fired_projectile.emit(enemy.global_position + Vector2(-28.0, -56.0), dmg, false)


func _add_badge(text: String, col: Color) -> void:
	_badge = Label.new()
	_badge.name = "ArchetypeBadge"
	_badge.text = text
	_badge.position = Vector2(-64.0, -124.0)
	_badge.custom_minimum_size = Vector2(128.0, 20.0)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_theme_font_size_override("font_size", 13)
	_badge.add_theme_color_override("font_color", col)
	_badge.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.01, 0.95))
	_badge.add_theme_constant_override("outline_size", 3)
	enemy.add_child(_badge)


func _draw() -> void:
	if archetype == "seed_turret" and is_deployed:
		var r: float = 34.0 + sin(_pulse) * 3.0
		draw_arc(Vector2(0.0, -8.0), r, 0.0, TAU, 24, Color(1.0, 0.72, 0.25, 0.78), 3.0, true)
		draw_circle(Vector2(0.0, -8.0), r * 0.65, Color(1.0, 0.62, 0.18, 0.16))
	elif archetype == "hopper" and is_hopping:
		draw_arc(Vector2(0.0, 0.0), 26.0, 0.0, TAU, 16, Color(0.52, 0.94, 1.0, 0.65), 2.5, true)
