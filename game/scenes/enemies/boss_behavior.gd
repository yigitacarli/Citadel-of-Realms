class_name BossBehavior
extends Node2D

signal charge_started(boss_name: String)
signal charge_interrupted(world_pos: Vector2)
signal slam_unleashed(damage: int, world_pos: Vector2)
signal adds_requested(unit_token: String, count: int)
signal phase2_entered(boss_name: String)
signal barrage_requested(origin: Vector2, damage: int, count: int)
signal barrier_broken(world_pos: Vector2)

const CHARGE_COOLDOWN: float = 7.5
const DEFAULT_CHARGE_DURATION: float = 2.2
const INTERRUPT_HP_RATIO: float = 0.14
const SLAM_DAMAGE_MULT: float = 2.2

var boss: EnemyBase = null
var boss_name: String = "BOSS"
var personality: String = "barrier"
var is_charging: bool = false
var barrier_active: bool = false
var phase: int = 1
var allow_phase2: bool = false
var charge_duration: float = DEFAULT_CHARGE_DURATION
var weak_effect: String = "interrupt_by_spell"
var weak_bonus_damage: float = 1.5
var telegraph_attack: String = "slam"

var _charge_cooldown: float = CHARGE_COOLDOWN
var _cooldown_timer: float = 4.0
var _charge_timer: float = 0.0
var _charge_damage_taken: int = 0
var _interrupt_threshold: int = 100
var _pulse_time: float = 0.0
var _adds_unit: String = ""
var _adds_count: int = 0
var _adds_interval: float = 0.0
var _adds_timer: float = 0.0
var _phase2_at_hp: float = 0.5
var _phase2_atk_speed: float = 1.3
var _phase2_adds_interval: float = 8.0
var _personality_timer: float = 6.5
var _barrier_timer: float = 0.0
var _dash_remaining: float = 0.0


func attach(target_boss: EnemyBase, display_name: String, boss_cfg: Dictionary = {}, enable_phase2: bool = false) -> void:
	name = "BossBehavior"
	boss = target_boss
	boss_name = display_name
	personality = str(boss_cfg.get("personality", "barrier"))
	phase = 1
	allow_phase2 = enable_phase2
	barrier_active = false
	_barrier_timer = 0.0
	_dash_remaining = 0.0
	_personality_timer = 5.5 if personality == "dasher" else 7.0

	var tele: Dictionary = boss_cfg.get("telegraph", {}) as Dictionary
	telegraph_attack = str(tele.get("attack", "slam"))
	charge_duration = maxf(1.0, float(tele.get("windup_s", DEFAULT_CHARGE_DURATION)))

	var weak: Dictionary = boss_cfg.get("weak_window", {}) as Dictionary
	weak_effect = str(weak.get("effect", "interrupt_by_spell"))
	weak_bonus_damage = maxf(1.0, float(weak.get("bonus_damage", 1.5)))

	var adds: Array = boss_cfg.get("adds", []) as Array
	if not adds.is_empty() and adds[0] is Dictionary:
		var a0: Dictionary = adds[0] as Dictionary
		_adds_unit = str(a0.get("unit", "runner"))
		_adds_count = maxi(1, int(a0.get("count", 2)))
		_adds_interval = maxf(5.0, float(a0.get("every_s", 14.0)))
		if personality == "summoner":
			_adds_interval = maxf(6.5, _adds_interval * 0.85)
		_adds_timer = _adds_interval * 0.75

	var p2: Dictionary = boss_cfg.get("phase2", {}) as Dictionary
	if not p2.is_empty():
		_phase2_at_hp = clampf(float(p2.get("at_hp", 0.5)), 0.15, 0.85)
		var ch: Dictionary = p2.get("changes", {}) as Dictionary
		_phase2_atk_speed = maxf(1.05, float(ch.get("attack_speed", 1.3)))
		_phase2_adds_interval = maxf(4.0, float(ch.get("adds_every_s", 8.5)))

	_interrupt_threshold = maxi(40, int(round(float(boss.max_hp) * INTERRUPT_HP_RATIO)))
	boss.damaged.connect(_on_boss_damaged)
	z_index = 20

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


func trigger_charge_now() -> void:
	if boss != null and is_instance_valid(boss) and boss.state != EnemyBase.State.DEAD and not is_charging:
		_begin_charge()


func trigger_personality_action_now() -> bool:
	if boss == null or not is_instance_valid(boss) or boss.state == EnemyBase.State.DEAD:
		return false
	match personality:
		"barrier":
			barrier_active = true
			_barrier_timer = 4.0
			boss.front_shield_ratio = maxf(boss.front_shield_ratio, 0.55)
			queue_redraw()
			return true
		"dasher":
			if boss.position.x > boss.wall_stop_x + 80.0:
				_dash_remaining = minf(220.0, boss.position.x - boss.wall_stop_x)
				return true
			return false
		"summoner":
			var u: String = _adds_unit if not _adds_unit.is_empty() else "runner"
			adds_requested.emit(u, 2)
			return true
		"barrage":
			var b_dmg: int = maxi(8, int(round(float(boss.atk) * 0.62)))
			barrage_requested.emit(boss.global_position + Vector2(-42.0, -72.0), b_dmg, 3)
			return true
	return false


func on_spell_hit(spell_damage: int) -> bool:
	if boss == null or not is_instance_valid(boss) or boss.state == EnemyBase.State.DEAD:
		return false
	var handled: bool = false
	if barrier_active:
		barrier_active = false
		_barrier_timer = 0.0
		boss.front_shield_ratio = 0.0
		queue_redraw()
		var shatter_bonus: int = maxi(1, int(round(float(spell_damage) * 0.35)))
		boss.take_hit(shatter_bonus, 0.0, "none", true, 0.65)
		barrier_broken.emit(boss.global_position)
		handled = true
	if is_charging and weak_effect == "interrupt_by_spell":
		var extra: int = maxi(0, int(round(float(spell_damage) * (weak_bonus_damage - 1.0))))
		_interrupt_charge()
		if extra > 0 and boss.state != EnemyBase.State.DEAD:
			boss.take_hit(extra, 0.0, "none", true, 0.5)
		return true
	return handled


func _process(delta: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss.state == EnemyBase.State.DEAD or boss.battle_frozen:
		if is_charging:
			is_charging = false
			queue_redraw()
		return

	_check_phase2()
	_tick_personality(delta)

	if _adds_interval > 0.0 and not _adds_unit.is_empty():
		_adds_timer -= delta
		if _adds_timer <= 0.0:
			_adds_timer = _adds_interval
			adds_requested.emit(_adds_unit, _adds_count)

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

	if phase >= 2:
		_pulse_time += delta * 5.0
		queue_redraw()

	if boss.position.x <= boss.wall_stop_x + 420.0:
		_cooldown_timer -= delta
		if _cooldown_timer <= 0.0:
			_begin_charge()


func _check_phase2() -> void:
	if not allow_phase2 or phase >= 2 or boss == null or boss.max_hp <= 0:
		return
	if float(boss.current_hp) <= float(boss.max_hp) * _phase2_at_hp:
		phase = 2
		boss.attack_interval = maxf(0.45, boss.attack_interval / _phase2_atk_speed)
		_charge_cooldown = maxf(3.8, CHARGE_COOLDOWN * 0.72)
		if _adds_interval > 0.0:
			_adds_interval = minf(_adds_interval, _phase2_adds_interval)
			_adds_timer = minf(_adds_timer, 2.0)
		queue_redraw()
		phase2_entered.emit(boss_name)


func _begin_charge() -> void:
	is_charging = true
	_charge_timer = charge_duration
	_charge_damage_taken = 0
	_pulse_time = 0.0
	queue_redraw()
	charge_started.emit(boss_name)


func _on_boss_damaged(_world_pos: Vector2, amount: int, _is_crit: bool) -> void:
	if boss == null or boss.state == EnemyBase.State.DEAD:
		return
	_check_phase2()
	if not is_charging:
		return
	_charge_damage_taken += amount
	if _charge_damage_taken >= _interrupt_threshold:
		_interrupt_charge()


func _interrupt_charge() -> void:
	is_charging = false
	_cooldown_timer = _charge_cooldown
	queue_redraw()
	if boss != null and is_instance_valid(boss) and boss.state != EnemyBase.State.DEAD:
		boss.apply_armor_shred(0.50, 4.0)
		boss.apply_chill(0.65, 1.8)
		charge_interrupted.emit(boss.global_position)


func _complete_slam() -> void:
	is_charging = false
	_cooldown_timer = _charge_cooldown
	queue_redraw()
	if boss != null and is_instance_valid(boss) and boss.state != EnemyBase.State.DEAD:
		var mult: float = SLAM_DAMAGE_MULT * (1.2 if phase >= 2 else 1.0)
		var slam_dmg: int = maxi(10, int(round(float(boss.atk) * mult)))
		slam_unleashed.emit(slam_dmg, boss.global_position)
		if personality == "summoner":
			adds_requested.emit(_adds_unit if not _adds_unit.is_empty() else "runner", 2)
		elif personality == "barrage":
			barrage_requested.emit(boss.global_position + Vector2(-42.0, -72.0), maxi(8, int(round(float(boss.atk) * 0.75))), 3)


func _tick_personality(delta: float) -> void:
	if _barrier_timer > 0.0:
		_barrier_timer -= delta
		queue_redraw()
		if _barrier_timer <= 0.0:
			barrier_active = false
			boss.front_shield_ratio = 0.0
	if _dash_remaining > 0.5:
		if boss.is_frozen() or boss._stun_timer > 0.0:
			_dash_remaining = 0.0
		else:
			var step: float = minf(_dash_remaining, 480.0 * delta)
			boss.position.x = maxf(boss.wall_stop_x, boss.position.x - step)
			_dash_remaining -= step
	_personality_timer -= delta
	if _personality_timer <= 0.0:
		var base_cd: float = 13.0 if personality in ["summoner", "barrage"] else 10.5
		_personality_timer = (base_cd * 0.78) if phase >= 2 else base_cd
		trigger_personality_action_now()


func _draw() -> void:
	if barrier_active:
		draw_arc(Vector2(-24.0, -64.0), 86.0, deg_to_rad(115.0), deg_to_rad(245.0), 20, Color(0.45, 0.90, 1.0, 0.88), 7.0, true)
		draw_arc(Vector2(-24.0, -64.0), 78.0, deg_to_rad(120.0), deg_to_rad(240.0), 16, Color(0.90, 0.98, 1.0, 0.55), 3.0, true)
	if phase >= 2:
		var p_pulse: float = 0.55 + 0.35 * sin(_pulse_time)
		var p_pts := PackedVector2Array()
		for i in range(29):
			var a: float = TAU * float(i) / 28.0
			p_pts.append(Vector2(cos(a) * 92.0, sin(a) * 34.0))
		draw_polyline(p_pts, Color(0.98, 0.22, 0.16, 0.72 * p_pulse), 4.0, true)

	if not is_charging:
		return
	var progress: float = clampf(1.0 - (_charge_timer / maxf(0.1, charge_duration)), 0.0, 1.0)
	var pulse: float = 0.65 + 0.35 * sin(_pulse_time)
	var rx: float = 95.0 + progress * 40.0
	var ry: float = rx * 0.38
	var pts := PackedVector2Array()
	for i in range(33):
		var a: float = TAU * float(i) / 32.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(1.0, 0.35, 0.10, (0.16 + 0.18 * progress) * pulse))
	draw_polyline(pts, Color(1.0, 0.68, 0.16, 0.96 * pulse), 5.0, true)
	var wy: float = -168.0
	var s: float = 20.0 + 3.0 * pulse
	var tri := PackedVector2Array([Vector2(0.0, wy - s), Vector2(s * 0.95, wy + s * 0.75), Vector2(-s * 0.95, wy + s * 0.75)])
	draw_colored_polygon(tri, Color(0.96, 0.24, 0.12, 0.92))
	tri.append(tri[0])
	draw_polyline(tri, Color(1.0, 0.88, 0.38, 0.98), 3.0, true)
	draw_line(Vector2(0.0, wy - s * 0.42), Vector2(0.0, wy + s * 0.18), Color(1.0, 0.98, 0.88), 4.0)
	draw_circle(Vector2(0.0, wy + s * 0.44), 2.8, Color(1.0, 0.98, 0.88))
