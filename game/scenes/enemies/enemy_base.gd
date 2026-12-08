class_name EnemyBase
extends Area2D

const EnemyGrounding = preload("res://scenes/enemies/enemy_grounding.gd")
const RealmSpriteAnim = preload("res://scenes/enemies/realm_sprite_animation.gd")

enum State { WALK, ATTACK, DEAD }

signal died(enemy: EnemyBase, gold_reward: int)
signal attacked_wall(damage: int, is_heavy: bool, attacker: EnemyBase)
signal fired_projectile(start_pos: Vector2, damage: int, is_heavy: bool)
signal damaged(world_pos: Vector2, amount: int, is_crit: bool)
signal damage_attributed(source: String, amount: int)

@export var enemy_id: String = "grunt"
@export var max_hp: int = 30
@export var atk: int = 6
@export var def_val: int = 0
@export var move_speed: float = 95.0
@export var attack_range: float = 36.0
@export var attack_interval: float = 1.2
@export var element: String = "none"
@export var flying: bool = false
@export var ranged: bool = false
@export var knockback_resist: float = 0.0
@export var stun_resist: float = 0.0
@export var freeze_resist: float = 0.0
@export var burn_resist: float = 0.0
@export var gold_reward: int = 3
@export var is_heavy: bool = false

var current_hp: int = 30
var element_resist: Dictionary = {}
var state: State = State.WALK
var wall_stop_x: float = 340.0
var battle_frozen: bool = false
var is_elite: bool = false
var elite_affix: String = ""
var elite_component: EnemyElite = null
var front_shield_ratio: float = 0.0

var _attack_timer: float = 0.0
var _hit_slow_timer: float = 0.0
var _hit_slow_peak: float = 0.0
var _hit_slow_dr_stacks: int = 0
var _hit_slow_dr_reset_timer: float = 0.0
var _knockback_remaining: float = 0.0
var _knockback_total_time: float = 0.0
var _knockback_cancel_immunity: float = 0.0
var _shield_flash_timer: float = 0.0
var _shield_fx: Node2D = null
var _chill_timer: float = 0.0
var _chill_ratio: float = 0.0
var _moat_slow_ratio: float = 0.0
var _armor_shred_timer: float = 0.0
var _armor_shred_ratio: float = 0.0
var _stun_timer: float = 0.0
var _freeze_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick_timer: float = 0.0
var _burn_dps: int = 0
var _burn_source: String = "other"
var _is_targeted: bool = false
var _flash_timer: float = 0.0
var _hp_bar_timer: float = 0.0
var _walk_time: float = 0.0
var _dust_timer: float = 0.0
var _realm_tint: Color = Color.WHITE
var _lunge_x: float = 0.0
var _death_timer: float = 0.0
var _grunt_animation: AnimatedSprite2D = null
var _runner_animation: AnimatedSprite2D = null
var _flyer_animation: AnimatedSprite2D = null
var _ranged_animation: AnimatedSprite2D = null
var _tank_animation: AnimatedSprite2D = null
var _boss_forest_animation: AnimatedSprite2D = null
var _desert_animation: AnimatedSprite2D = null
var _realm_animation: AnimatedSprite2D = null

@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _hp_bar: ProgressBar = $HpBar
@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	current_hp = max_hp
	_style_hp_bar()
	_hp_bar.max_value = float(max_hp)
	_hp_bar.value = float(current_hp)
	_hp_bar.visible = false
	_attack_timer = attack_interval * 0.4
	_shield_fx = Node2D.new()
	_shield_fx.name = "ShieldFlashFx"
	_shield_fx.z_index = 12
	_shield_fx.visible = false
	_shield_fx.draw.connect(_draw_shield_flash)
	add_child(_shield_fx)


static var _hp_bg_style: StyleBoxFlat = null
static var _hp_fill_style: StyleBoxFlat = null


func _style_hp_bar() -> void:
	if _hp_bar == null:
		return
	if _hp_bg_style == null:
		_hp_bg_style = StyleBoxFlat.new()
		_hp_bg_style.bg_color = Color(0.10, 0.09, 0.08, 0.90)
		_hp_bg_style.border_color = Color(0.46, 0.37, 0.25, 0.92)
		_hp_bg_style.set_border_width_all(1)
		_hp_bg_style.set_corner_radius_all(3)
	if _hp_fill_style == null:
		_hp_fill_style = StyleBoxFlat.new()
		_hp_fill_style.bg_color = Color(0.78, 0.20, 0.16, 1.0)
		_hp_fill_style.set_corner_radius_all(2)
	_hp_bar.add_theme_stylebox_override("background", _hp_bg_style)
	_hp_bar.add_theme_stylebox_override("fill", _hp_fill_style)


func setup_from_dict(data: Dictionary, wall_x: float) -> void:
	enemy_id = str(data.get("id", enemy_id))
	max_hp = int(data.get("hp", max_hp))
	current_hp = max_hp
	atk = int(data.get("atk", atk))
	def_val = int(data.get("def", def_val))
	move_speed = float(data.get("speed", move_speed))
	attack_range = float(data.get("range", attack_range))
	attack_interval = float(data.get("attack_interval", attack_interval))
	element = str(data.get("element", element))
	var raw_res: Variant = data.get("resist", {})
	element_resist = (raw_res as Dictionary).duplicate(true) if raw_res is Dictionary else {}
	flying = bool(data.get("flying", flying))
	ranged = bool(data.get("ranged", ranged))
	var status_res: Dictionary = data.get("status_resist", {})
	knockback_resist = clampf(float(status_res.get("knockback", knockback_resist)), 0.0, 1.0)
	stun_resist = clampf(float(status_res.get("stun", stun_resist)), 0.0, 1.0)
	freeze_resist = clampf(float(status_res.get("freeze", freeze_resist)), 0.0, 1.0)
	burn_resist = clampf(float(status_res.get("burn", burn_resist)), 0.0, 1.0)
	gold_reward = int(data.get("gold", gold_reward))
	is_heavy = bool(data.get("is_heavy", is_heavy))
	wall_stop_x = wall_x + attack_range
	_configure_grunt_animation()
	_configure_runner_animation()
	_configure_flyer_animation()
	_configure_ranged_animation()
	_configure_tank_animation()
	_configure_boss_forest_animation()
	_configure_desert_animation()
	_configure_realm_animation()
	_apply_visual_grounding()
	if _hp_bar != null:
		_hp_bar.max_value = float(max_hp)
		_hp_bar.value = float(current_hp)
		_hp_bar.visible = false


func _physics_process(delta: float) -> void:
	if battle_frozen:
		return
	if _active_animation() != null:
		_sync_grunt_animation()
	if state == State.DEAD:
		_death_timer += delta
		if _active_animation() != null:
			_sync_grunt_animation()
			if _death_timer >= 0.8:
				queue_free()
			return
		var progress: float = minf(1.0, _death_timer / 0.3)
		_visual.rotation = progress * 0.9
		_visual.position = Vector2(progress * 26.0, progress * 14.0)
		modulate.a = maxf(0.0, 1.0 - progress)
		if _death_timer >= 0.3:
			queue_free()
		return

	if _hit_slow_timer > 0.0:
		_hit_slow_timer = maxf(0.0, _hit_slow_timer - delta)
		if _hit_slow_timer <= 0.0:
			_hit_slow_peak = 0.0
	if _hit_slow_dr_reset_timer > 0.0:
		_hit_slow_dr_reset_timer = maxf(0.0, _hit_slow_dr_reset_timer - delta)
		if _hit_slow_dr_reset_timer <= 0.0:
			_hit_slow_dr_stacks = 0
	if _knockback_cancel_immunity > 0.0:
		_knockback_cancel_immunity = maxf(0.0, _knockback_cancel_immunity - delta)
	if _shield_flash_timer > 0.0:
		_shield_flash_timer = maxf(0.0, _shield_flash_timer - delta)
		if _shield_fx != null:
			_shield_fx.visible = _shield_flash_timer > 0.0
			_shield_fx.queue_redraw()
	if _knockback_remaining > 0.1:
		var kb_speed: float = maxf(180.0, _knockback_remaining / maxf(0.04, _knockback_total_time))
		var kb_step: float = minf(_knockback_remaining, kb_speed * delta)
		position.x += kb_step
		_knockback_remaining = maxf(0.0, _knockback_remaining - kb_step)
		_knockback_total_time = maxf(0.02, _knockback_total_time - delta)
		if state == State.ATTACK:
			if _knockback_cancel_immunity > 0.0:
				position.x = minf(position.x, wall_stop_x + CombatFeel.ATTACK_CANCEL_PUSH_PX * 0.5)
				_knockback_remaining = 0.0
			elif position.x > wall_stop_x + CombatFeel.ATTACK_CANCEL_PUSH_PX:
				state = State.WALK
				_attack_timer = attack_interval * 0.65
				_knockback_cancel_immunity = CombatFeel.KNOCKBACK_CANCEL_IMMUNITY_S
	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			_chill_ratio = 0.0
	if _armor_shred_timer > 0.0:
		_armor_shred_timer = maxf(0.0, _armor_shred_timer - delta)
		if _armor_shred_timer <= 0.0:
			_armor_shred_ratio = 0.0

	if _burn_timer > 0.0:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick_timer += delta
		if _burn_tick_timer >= 0.5:
			_burn_tick_timer -= 0.5
			set_meta("dmg_src", _burn_source)
			take_hit(maxi(1, int(round(float(_burn_dps) * 0.5))), 0.0, "fire", false, 0.0, Combat.CRIT_MULT, 0.0)
			if state == State.DEAD:
				return
		if _burn_timer <= 0.0:
			_burn_dps = 0

	if _freeze_timer > 0.0:
		_freeze_timer = maxf(0.0, _freeze_timer - delta)
		_sprite.modulate = Color(0.52, 0.86, 1.35, 1.0)
		return

	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		_sprite.modulate = Color(0.7, 0.9, 1.45, 1.0)
		_visual.rotation = sin(_stun_timer * 40.0) * 0.05
		return

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_sprite.modulate = Color(1.6, 1.6, 1.6, 1.0) if _flash_timer > 0.0 else Color.WHITE
	elif _is_targeted:
		_sprite.modulate = Color(1.4, 1.25, 0.75, 1.0)
	elif _burn_timer > 0.0:
		_sprite.modulate = Color(1.35, 0.72, 0.52, 1.0)
	elif _chill_timer > 0.0 or _moat_slow_ratio > 0.0:
		_sprite.modulate = Color(0.72, 0.90, 1.25, 1.0)
	elif is_elite:
		_sprite.modulate = Color(1.22, 1.08, 0.72, 1.0)
	else:
		_sprite.modulate = Color.WHITE

	if _hp_bar_timer > 0.0:
		_hp_bar_timer = maxf(0.0, _hp_bar_timer - delta)
		if _hp_bar_timer <= 0.0:
			_hp_bar.visible = false

	if _lunge_x < 0.0:
		_lunge_x = minf(0.0, _lunge_x + 140.0 * delta)

	var hit_slow_mult: float = CombatFeel.current_hit_slow_mult(_hit_slow_timer, _hit_slow_peak)
	match state:
		State.WALK:
			var slow_pct: float = maxf(_moat_slow_ratio, _chill_ratio)
			var speed_mult: float = clampf(1.0 - slow_pct, 0.25, 1.0) * hit_slow_mult
			position.x -= move_speed * speed_mult * delta
			_walk_time += delta * speed_mult * (1.2 if move_speed > 140.0 else 1.0)
			if not flying:
				_dust_timer += delta * speed_mult
				if _dust_timer >= (0.52 if is_heavy else 0.42):
					_dust_timer = 0.0
					EnemyGrounding.spawn_footstep_dust(self, global_position, _realm_tint, is_heavy)
			var bounce: float = absf(sin(_walk_time * 7.5)) * (10.0 if flying else 6.0)
			if _active_animation() == null:
				_visual.position = Vector2(_lunge_x, -bounce)
				_visual.rotation = sin(_walk_time * 7.5) * (0.09 if flying else 0.06)
				var squash: float = sin(_walk_time * 15.0) * 0.035
				_visual.scale = Vector2(1.0 - squash, 1.0 + squash)
			else:
				var hit_recoil: float = (_flash_timer / 0.10) * 6.0 if _flash_timer > 0.0 else 0.0
				var subtle_bob: float = absf(sin(_walk_time * 9.0)) * (5.0 if flying else 2.6)
				var hit_squash: float = (_flash_timer / 0.10) * 0.08 if _flash_timer > 0.0 else sin(_walk_time * 18.0) * 0.02
				_visual.position = Vector2(hit_recoil, -subtle_bob)
				_visual.rotation = (_flash_timer / 0.10) * 0.06 if _flash_timer > 0.0 else 0.0
				_visual.scale = Vector2(1.0 - hit_squash, 1.0 + hit_squash)
			if position.x <= wall_stop_x:
				position.x = wall_stop_x
				state = State.ATTACK
				_attack_timer = attack_interval * 0.35
		State.ATTACK:
			# Readable Defender-style pre-strike windup lean back (last 0.16s before lunge snap)
			var windup_x: float = 0.0
			if _attack_timer > 0.0 and _attack_timer <= 0.16 and _lunge_x >= -0.5:
				var w_t: float = 1.0 - (_attack_timer / 0.16)
				windup_x = sin(w_t * PI * 0.5) * 9.0
			if _active_animation() == null:
				_visual.position = Vector2(_lunge_x + windup_x, 0.0)
				_visual.rotation = (_lunge_x + windup_x) * 0.008
				_visual.scale = Vector2.ONE
			else:
				var hit_recoil_a: float = (_flash_timer / 0.10) * 5.0 if _flash_timer > 0.0 else 0.0
				var hit_sq_a: float = (_flash_timer / 0.10) * 0.07 if _flash_timer > 0.0 else 0.0
				_visual.position = Vector2(_lunge_x * 0.55 + windup_x * 0.65 + hit_recoil_a, 0.0)
				_visual.rotation = (_lunge_x + windup_x) * 0.003
				_visual.scale = Vector2(1.0 - hit_sq_a, 1.0 + hit_sq_a)
			if _knockback_cancel_immunity <= 0.0 and position.x > wall_stop_x + CombatFeel.ATTACK_CANCEL_PUSH_PX:
				state = State.WALK
				_attack_timer = attack_interval * 0.65
				_knockback_cancel_immunity = CombatFeel.KNOCKBACK_CANCEL_IMMUNITY_S
				return
			_attack_timer -= delta * hit_slow_mult
			if _attack_timer <= 0.0:
				_attack_timer = attack_interval
				_lunge_x = -18.0
				if _active_animation() != null:
					_sync_grunt_animation()
				if ranged:
					fired_projectile.emit(global_position + Vector2(-36.0, -68.0), atk, is_heavy)
				else:
					attacked_wall.emit(atk, is_heavy, self)


func apply_elite(affix: String) -> void:
	if is_elite:
		return
	is_elite = true
	elite_affix = affix
	elite_component = EnemyElite.new()
	add_child(elite_component)
	elite_component.attach(self, affix)
	if _hp_bar != null:
		_hp_bar.max_value = float(max_hp)
		_hp_bar.value = float(current_hp)


func take_hit(
	raw_damage: int,
	knockback: float = 0.0,
	atk_element: String = "none",
	is_crit: bool = false,
	armor_pierce: float = 0.0,
	crit_mult: float = Combat.CRIT_MULT,
	hit_scale: float = 1.0
) -> bool:
	if state == State.DEAD or battle_frozen:
		return false
	if elite_component != null and elite_component.intercept_hit():
		_flash_timer = 0.08
		_trigger_shield_flash()
		damaged.emit(global_position + Vector2(0.0, -90.0), 0, false)
		return true

	var eff_raw: float = float(raw_damage) * (1.0 - clampf(front_shield_ratio, 0.0, 0.75))
	var res_val: float = float(element_resist.get(atk_element.to_lower(), 0.0))
	if res_val >= 0.35 or front_shield_ratio >= 0.35:
		_trigger_shield_flash()
	var eff_pierce: float = clampf(maxf(armor_pierce, _armor_shred_ratio), 0.0, 1.0)
	var final_damage: int = Combat.calculate_damage(eff_raw, atk_element, element, res_val, float(def_val), is_crit, eff_pierce, crit_mult)
	current_hp = maxi(0, current_hp - final_damage)
	var dmg_src: String = str(get_meta("dmg_src", "other"))
	if has_meta("dmg_src"):
		remove_meta("dmg_src")
	if final_damage > 0:
		damage_attributed.emit(dmg_src, final_damage)
	if hit_scale > 0.0:
		var current_eff_slow: float = 1.0 - CombatFeel.current_hit_slow_mult(_hit_slow_timer, _hit_slow_peak)
		var slow_red: float = CombatFeel.compute_hit_slow_reduction(_hit_slow_dr_stacks, hit_scale)
		_hit_slow_dr_stacks = mini(_hit_slow_dr_stacks + 1, CombatFeel.HIT_SLOW_DECAY_FACTORS.size() - 1)
		_hit_slow_dr_reset_timer = CombatFeel.HIT_SLOW_DR_RESET_S
		if slow_red > 0.01 and slow_red >= current_eff_slow:
			_hit_slow_peak = slow_red
			_hit_slow_timer = CombatFeel.HIT_SLOW_DURATION_S
	_flash_timer = 0.09
	_hp_bar_timer = 1.2
	_hp_bar.value = float(current_hp)
	_hp_bar.visible = true
	damaged.emit(global_position + Vector2(0.0, -90.0), final_damage, is_crit)

	var push: float = knockback * (1.0 - knockback_resist)
	if push > 0.0:
		if state == State.ATTACK and _knockback_cancel_immunity > 0.0:
			push = minf(push, 4.0)
		_knockback_remaining = minf(_knockback_remaining + push, CombatFeel.KNOCKBACK_MAX_BUFFER_PX)
		_knockback_total_time = CombatFeel.KNOCKBACK_EASE_DURATION_S

	if current_hp <= 0:
		_die()
	return true


func _trigger_shield_flash() -> void:
	_shield_flash_timer = CombatFeel.SHIELD_FLASH_DURATION_S
	AudioManager.play_sfx("shield_clang", -6.0, 0.08)
	if _shield_fx != null:
		_shield_fx.visible = true
		_shield_fx.queue_redraw()


func _draw_shield_flash() -> void:
	if _shield_fx == null or _shield_flash_timer <= 0.0:
		return
	var a: float = clampf(_shield_flash_timer / CombatFeel.SHIELD_FLASH_DURATION_S, 0.0, 1.0)
	var r: float = 54.0 if is_heavy else 38.0
	_shield_fx.draw_arc(Vector2(-12.0, -48.0), r, deg_to_rad(118.0), deg_to_rad(242.0), 16, Color(0.52, 0.88, 1.0, 0.85 * a), 5.0, true)
	_shield_fx.draw_arc(Vector2(-12.0, -48.0), r - 5.0, deg_to_rad(124.0), deg_to_rad(236.0), 14, Color(0.92, 0.98, 1.0, 0.60 * a), 2.5, true)


func set_moat_slow(ratio: float) -> void:
	_moat_slow_ratio = clampf(ratio * (1.0 - freeze_resist * 0.5), 0.0, 0.75)


func apply_chill(ratio: float, duration: float) -> void:
	if state == State.DEAD:
		return
	var eff_dur: float = duration * (1.0 - freeze_resist * 0.6)
	if eff_dur > 0.1:
		_chill_ratio = maxf(_chill_ratio, clampf(ratio, 0.0, 0.75))
		_chill_timer = maxf(_chill_timer, eff_dur)


func apply_armor_shred(ratio: float, duration: float) -> void:
	if state == State.DEAD:
		return
	_armor_shred_ratio = maxf(_armor_shred_ratio, clampf(ratio, 0.0, 0.75))
	_armor_shred_timer = maxf(_armor_shred_timer, duration)


func apply_stun(duration: float) -> void:
	if state == State.DEAD:
		return
	var effective: float = duration * (1.0 - stun_resist)
	if effective > 0.05:
		_stun_timer = maxf(_stun_timer, effective)


func apply_freeze(duration: float) -> void:
	if state == State.DEAD:
		return
	var effective: float = duration * (1.0 - freeze_resist)
	if effective > 0.08:
		_freeze_timer = maxf(_freeze_timer, effective)


func is_frozen() -> bool:
	return _freeze_timer > 0.0


func set_targeted(active: bool) -> void:
	_is_targeted = active


func apply_burn(dps: int, duration: float, src: String = "other") -> void:
	if state == State.DEAD:
		return
	var effective: float = duration * (1.0 - burn_resist)
	if effective > 0.1:
		_burn_dps = maxi(_burn_dps, dps) if _burn_timer > 0.0 else dps
		_burn_timer = maxf(_burn_timer, effective)
		if src != "other" or _burn_source == "other":
			_burn_source = src


func _die() -> void:
	state = State.DEAD
	if _active_animation() != null:
		_visual.position = Vector2.ZERO
		_visual.rotation = 0.0
		_visual.scale = Vector2.ONE
	_hp_bar.visible = false
	_collision.set_deferred("disabled", true)
	died.emit(self, gold_reward)


func _configure_grunt_animation() -> void:
	if enemy_id != "grunt" or _grunt_animation != null or not is_node_ready():
		return
	_add_ground_shadow(38.0, 12.0)
	_grunt_animation = preload("res://scenes/enemies/grunt_animation.gd").new()
	_visual.add_child(_grunt_animation)
	_sprite.visible = false


func _sync_grunt_animation() -> void:
	var active: AnimatedSprite2D = _active_animation()
	if active == null:
		return
	active.modulate = _sprite.modulate
	if state == State.DEAD:
		active.set_pose("death", mini(3, int(_death_timer / 0.2)))
	elif state == State.WALK:
		var walk_fps: float = clampf(move_speed / 12.0, 7.0, 13.5)
		active.set_pose("walk", int(_walk_time * walk_fps) % 8)
	else:
		var pose: int = 0
		if _lunge_x < 0.0:
			var impact_frame: int = 3 if _flyer_animation != null else (4 if _desert_animation != null or _runner_animation != null or _ranged_animation != null or _tank_animation != null or _boss_forest_animation != null else 5)
			pose = impact_frame + mini(7 - impact_frame, int((18.0 + _lunge_x) / 18.0 * float(8 - impact_frame)))
		else:
			var windup_duration: float = minf(0.28, attack_interval * 0.35)
			if windup_duration > 0.0 and _attack_timer < windup_duration:
				var windup_last: int = 2 if _flyer_animation != null else (3 if _desert_animation != null or _runner_animation != null or _ranged_animation != null or _tank_animation != null or _boss_forest_animation != null else 4)
				pose = mini(windup_last, 1 + int((1.0 - _attack_timer / windup_duration) * float(windup_last)))
		active.set_pose("attack", pose)


func _configure_runner_animation() -> void:
	if enemy_id != "runner" or _runner_animation != null or not is_node_ready():
		return
	_add_ground_shadow(44.0, 11.0)
	_runner_animation = preload("res://scenes/enemies/runner_animation.gd").new()
	_visual.add_child(_runner_animation)
	_sprite.visible = false


func _configure_flyer_animation() -> void:
	if enemy_id != "flyer" or _flyer_animation != null or not is_node_ready():
		return
	_flyer_animation = preload("res://scenes/enemies/flyer_animation.gd").new()
	_visual.add_child(_flyer_animation)
	_sprite.visible = false


func _configure_ranged_animation() -> void:
	if enemy_id != "ranged" or _ranged_animation != null or not is_node_ready():
		return
	_add_ground_shadow(38.0, 12.0)
	_ranged_animation = preload("res://scenes/enemies/ranged_animation.gd").new()
	_visual.add_child(_ranged_animation)
	_sprite.visible = false


func _configure_tank_animation() -> void:
	if enemy_id != "tank" or _tank_animation != null or not is_node_ready():
		return
	$Visual/Shadow.visible = false
	_add_ground_shadow(56.0, 17.0)
	_tank_animation = preload("res://scenes/enemies/tank_animation.gd").new()
	_visual.add_child(_tank_animation)
	_sprite.visible = false


func _configure_boss_forest_animation() -> void:
	if enemy_id != "boss_forest" or _boss_forest_animation != null or not is_node_ready():
		return
	# BossBehavior supplies the ground shadow for boss encounters.
	$Visual/Shadow.visible = false
	_boss_forest_animation = preload("res://scenes/enemies/boss_forest_animation.gd").new()
	_visual.add_child(_boss_forest_animation)
	_sprite.visible = false


func _add_ground_shadow(rx: float, ry: float) -> void:
	if _visual.get_node_or_null("GroundShadow") != null:
		return
	_visual.add_child(EnemyGrounding.create_soft_shadow(rx, ry))


func _apply_visual_grounding() -> void:
	if not is_node_ready():
		return
	_realm_tint = EnemyGrounding.get_realm_tint()
	var active: AnimatedSprite2D = _active_animation()
	# V4 painted Forest Grunt already carries its warm matte palette; skip darkening shader.
	if active != null and active == _grunt_animation:
		active.material = null
		return
	EnemyGrounding.apply_grounding_material(active if active != null else _sprite, _realm_tint)


func has_sprite_animation() -> bool:
	return _active_animation() != null


func _active_animation() -> AnimatedSprite2D:
	if _realm_animation != null:
		return _realm_animation
	if _desert_animation != null:
		return _desert_animation
	if _boss_forest_animation != null:
		return _boss_forest_animation
	if _tank_animation != null:
		return _tank_animation
	if _ranged_animation != null:
		return _ranged_animation
	if _flyer_animation != null:
		return _flyer_animation
	return _runner_animation if _runner_animation != null else _grunt_animation


func _configure_desert_animation() -> void:
	var scripts: Dictionary = {
		"desert_grunt": preload("res://scenes/enemies/desert_grunt_animation.gd"),
		"desert_runner": preload("res://scenes/enemies/desert_runner_animation.gd"),
		"desert_flyer": preload("res://scenes/enemies/desert_flyer_animation.gd"),
		"desert_ranged": preload("res://scenes/enemies/desert_ranged_animation.gd"),
		"desert_tank": preload("res://scenes/enemies/desert_tank_animation.gd"),
		"boss_desert": preload("res://scenes/enemies/boss_desert_animation.gd"),
	}
	if not scripts.has(enemy_id) or not is_node_ready() or _desert_animation != null:
		return
	for pose: String in ["walk", "attack", "death"]:
		if not ResourceLoader.exists("res://assets/sprites/enemies/%s_%s.png" % [enemy_id, pose]):
			return
	var animation_script: Script = scripts[enemy_id]
	_desert_animation = animation_script.new() as AnimatedSprite2D
	_visual.add_child(_desert_animation)
	_sprite.visible = false
	if enemy_id == "boss_desert":
		$Visual/Shadow.visible = false
	elif not flying:
		$Visual/Shadow.visible = false
		_add_ground_shadow(56.0 if is_heavy else 38.0, 17.0 if is_heavy else 12.0)


func _configure_realm_animation() -> void:
	if _active_animation() != null or not is_node_ready() or enemy_id.is_empty():
		return
	for pose: String in ["walk", "attack", "death"]:
		if not ResourceLoader.exists("res://assets/sprites/enemies/%s_%s.png" % [enemy_id, pose]):
			return
	var anim: AnimatedSprite2D = RealmSpriteAnim.new() as AnimatedSprite2D
	anim.call("configure", enemy_id, flying, is_heavy)
	_realm_animation = anim
	_visual.add_child(_realm_animation)
	_sprite.visible = false
	if enemy_id.begins_with("boss_"):
		$Visual/Shadow.visible = false
	elif not flying:
		$Visual/Shadow.visible = false
		_add_ground_shadow(56.0 if is_heavy else 38.0, 17.0 if is_heavy else 12.0)
