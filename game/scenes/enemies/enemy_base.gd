class_name EnemyBase
extends Area2D

enum State { WALK, ATTACK, DEAD }

signal died(enemy: EnemyBase, gold_reward: int)
signal attacked_wall(damage: int, is_heavy: bool)
signal fired_projectile(start_pos: Vector2, damage: int, is_heavy: bool)
signal damaged(world_pos: Vector2, amount: int, is_crit: bool)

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

var _attack_timer: float = 0.0
var _hit_slow_timer: float = 0.0
var _stun_timer: float = 0.0
var _freeze_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick_timer: float = 0.0
var _burn_dps: int = 0
var _is_targeted: bool = false
var _flash_timer: float = 0.0
var _hp_bar_timer: float = 0.0
var _walk_time: float = 0.0
var _lunge_x: float = 0.0
var _death_timer: float = 0.0

@onready var _visual: Node2D = $Visual
@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _hp_bar: ProgressBar = $HpBar
@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	current_hp = max_hp
	_hp_bar.max_value = float(max_hp)
	_hp_bar.value = float(current_hp)
	_hp_bar.visible = false
	_attack_timer = attack_interval * 0.4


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
	if _hp_bar != null:
		_hp_bar.max_value = float(max_hp)
		_hp_bar.value = float(current_hp)
		_hp_bar.visible = false


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_death_timer += delta
		var progress: float = minf(1.0, _death_timer / 0.3)
		_visual.rotation = progress * 0.9
		_visual.position = Vector2(progress * 26.0, progress * 14.0)
		modulate.a = maxf(0.0, 1.0 - progress)
		if _death_timer >= 0.3:
			queue_free()
		return

	if _hit_slow_timer > 0.0:
		_hit_slow_timer = maxf(0.0, _hit_slow_timer - delta)

	if _burn_timer > 0.0:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick_timer += delta
		if _burn_tick_timer >= 0.5:
			_burn_tick_timer -= 0.5
			take_hit(maxi(1, int(round(float(_burn_dps) * 0.5))), 0.0, "fire")
			if state == State.DEAD:
				return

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
	else:
		_sprite.modulate = Color.WHITE

	if _hp_bar_timer > 0.0:
		_hp_bar_timer = maxf(0.0, _hp_bar_timer - delta)
		if _hp_bar_timer <= 0.0:
			_hp_bar.visible = false

	if _lunge_x < 0.0:
		_lunge_x = minf(0.0, _lunge_x + 140.0 * delta)

	match state:
		State.WALK:
			var speed_mult: float = 0.5 if _hit_slow_timer > 0.0 else 1.0
			position.x -= move_speed * speed_mult * delta
			_walk_time += delta * speed_mult * (1.2 if move_speed > 140.0 else 1.0)
			var bounce: float = absf(sin(_walk_time * 7.5)) * (10.0 if flying else 6.0)
			_visual.position = Vector2(_lunge_x, -bounce)
			_visual.rotation = sin(_walk_time * 7.5) * (0.09 if flying else 0.06)
			var squash: float = sin(_walk_time * 15.0) * 0.035
			_visual.scale = Vector2(1.0 - squash, 1.0 + squash)
			if position.x <= wall_stop_x:
				position.x = wall_stop_x
				state = State.ATTACK
				_attack_timer = attack_interval * 0.35
		State.ATTACK:
			_visual.position = Vector2(_lunge_x, 0.0)
			_visual.rotation = _lunge_x * 0.008
			_visual.scale = Vector2.ONE
			if position.x > wall_stop_x + 8.0:
				state = State.WALK
				return
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack_timer = attack_interval
				_lunge_x = -18.0
				if ranged:
					fired_projectile.emit(global_position + Vector2(-36.0, -68.0), atk, is_heavy)
				else:
					attacked_wall.emit(atk, is_heavy)


func take_hit(raw_damage: int, knockback: float = 0.0, atk_element: String = "none", is_crit: bool = false) -> bool:
	if state == State.DEAD:
		return false

	var res_val: float = float(element_resist.get(atk_element.to_lower(), 0.0))
	var final_damage: int = Combat.calculate_damage(float(raw_damage), atk_element, element, res_val, float(def_val), is_crit)
	current_hp = maxi(0, current_hp - final_damage)
	_hit_slow_timer = 0.22
	_flash_timer = 0.09
	_hp_bar_timer = 1.2
	_hp_bar.value = float(current_hp)
	_hp_bar.visible = true
	damaged.emit(global_position + Vector2(0.0, -90.0), final_damage, is_crit)

	var push: float = knockback * (1.0 - knockback_resist)
	if push > 0.0:
		position.x += push
		if state == State.ATTACK and position.x > wall_stop_x + 8.0:
			state = State.WALK

	if current_hp <= 0:
		_die()
	return true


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


func apply_burn(dps: int, duration: float) -> void:
	if state == State.DEAD:
		return
	var effective: float = duration * (1.0 - burn_resist)
	if effective > 0.1:
		_burn_dps = maxi(_burn_dps, dps)
		_burn_timer = maxf(_burn_timer, effective)


func _die() -> void:
	state = State.DEAD
	_hp_bar.visible = false
	_collision.set_deferred("disabled", true)
	died.emit(self, gold_reward)
