class_name BossBehavior
extends Node2D

signal charge_started(boss_name: String)
signal charge_interrupted(world_pos: Vector2)
signal slam_unleashed(damage: int, world_pos: Vector2)

const CHARGE_COOLDOWN: float = 7.5
const CHARGE_DURATION: float = 2.4
const INTERRUPT_HP_RATIO: float = 0.14
const SLAM_DAMAGE_MULT: float = 2.2

var boss: EnemyBase = null
var boss_name: String = "BOSS"
var is_charging: bool = false

var _cooldown_timer: float = 4.0
var _charge_timer: float = 0.0
var _charge_damage_taken: int = 0
var _interrupt_threshold: int = 100
var _pulse_time: float = 0.0


func attach(target_boss: EnemyBase, display_name: String) -> void:
	boss = target_boss
	boss_name = display_name
	_interrupt_threshold = maxi(40, int(round(float(boss.max_hp) * INTERRUPT_HP_RATIO)))
	boss.damaged.connect(_on_boss_damaged)
	z_index = 20
	# Replace default Visual/Shadow with wider boss contact shadow (no double shadow)
	var old_shadow: CanvasItem = boss.get_node_or_null("Visual/Shadow") as CanvasItem
	if old_shadow != null:
		old_shadow.visible = false
	var shadow := Polygon2D.new()
	shadow.name = "BossGroundShadow"
	shadow.z_index = -2
	shadow.position = Vector2(0.0, 2.0)
	shadow.color = Color(0.02, 0.03, 0.04, 0.54)
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		pts.append(Vector2(cos(a) * 84.0, sin(a) * 26.0))
	shadow.polygon = pts
	boss.add_child(shadow)


func _process(delta: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss.state == EnemyBase.State.DEAD or boss.battle_frozen:
		if is_charging:
			is_charging = false
			queue_redraw()
		return

	if is_charging:
		_pulse_time += delta * 10.0
		_charge_timer -= delta
		queue_redraw()
		if boss.is_frozen():
			_interrupt_charge()
			return
		if _charge_timer <= 0.0:
			_complete_slam()
		return

	if boss.position.x <= boss.wall_stop_x + 420.0:
		_cooldown_timer -= delta
		if _cooldown_timer <= 0.0:
			_begin_charge()


func _begin_charge() -> void:
	is_charging = true
	_charge_timer = CHARGE_DURATION
	_charge_damage_taken = 0
	_pulse_time = 0.0
	queue_redraw()
	charge_started.emit(boss_name)


func _on_boss_damaged(_world_pos: Vector2, amount: int, _is_crit: bool) -> void:
	if not is_charging or boss == null or boss.state == EnemyBase.State.DEAD:
		return
	_charge_damage_taken += amount
	if _charge_damage_taken >= _interrupt_threshold:
		_interrupt_charge()


func _interrupt_charge() -> void:
	is_charging = false
	_cooldown_timer = CHARGE_COOLDOWN
	queue_redraw()
	if boss != null and is_instance_valid(boss) and boss.state != EnemyBase.State.DEAD:
		boss.apply_armor_shred(0.50, 4.0)
		boss.apply_chill(0.65, 1.8)
		charge_interrupted.emit(boss.global_position)


func _complete_slam() -> void:
	is_charging = false
	_cooldown_timer = CHARGE_COOLDOWN
	queue_redraw()
	if boss != null and is_instance_valid(boss) and boss.state != EnemyBase.State.DEAD:
		var slam_dmg: int = maxi(10, int(round(float(boss.atk) * SLAM_DAMAGE_MULT)))
		slam_unleashed.emit(slam_dmg, boss.global_position)


func _draw() -> void:
	if not is_charging:
		return
	var progress: float = clampf(1.0 - (_charge_timer / CHARGE_DURATION), 0.0, 1.0)
	var pulse: float = 0.65 + 0.35 * sin(_pulse_time)
	# Perspective ground ellipse warning ring at boss feet
	var rx: float = 95.0 + progress * 40.0
	var ry: float = rx * 0.38
	var pts := PackedVector2Array()
	for i in range(33):
		var a: float = TAU * float(i) / 32.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(1.0, 0.35, 0.10, (0.14 + 0.16 * progress) * pulse))
	draw_polyline(pts, Color(1.0, 0.62, 0.16, 0.92 * pulse), 5.0, true)

	# Centered charge progress bar cleanly above boss antlers
	var bar_w: float = 156.0
	var bar_pos := Vector2(-bar_w * 0.5, -258.0)
	draw_rect(Rect2(bar_pos - Vector2(2.0, 2.0), Vector2(bar_w + 4.0, 18.0)), Color(0.04, 0.03, 0.03, 0.92), true)
	draw_rect(Rect2(bar_pos, Vector2(bar_w, 14.0)), Color(0.20, 0.12, 0.08, 0.95), true)
	draw_rect(Rect2(bar_pos + Vector2(2.0, 2.0), Vector2((bar_w - 4.0) * progress, 10.0)), Color(1.0, 0.56, 0.12, 1.0), true)
