class_name SkillController
extends Node

signal mana_spent(amount: float)
signal screen_shake_requested(strength: float)
signal aiming_changed(is_aiming: bool)

const CANCEL_ZONE_Y: float = 955.0

var entities_container: Node2D = null
var projectiles_container: Node2D = null
var battle_node: Node2D = null

var _skills: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _cooldowns: Dictionary = {}
var _aiming_slot: int = -1
var _aiming_radius: float = 230.0
var _aim_ring: SpellAimRing = null
var _enabled: bool = true
var _current_mana: float = 100.0
var _combo_mult_bonus: float = 0.0


func setup(parent_battle: Node2D, buttons: Array[Button], skills_cfg: Array, combo_bonus: float = 0.0) -> void:
	battle_node = parent_battle
	_buttons = buttons
	_skills.clear()
	_cooldowns.clear()
	_combo_mult_bonus = combo_bonus

	for s in skills_cfg:
		if s is Dictionary:
			_skills.append(s as Dictionary)

	_aim_ring = SpellAimRing.new()
	_aim_ring.visible = false
	_aim_ring.z_index = 25
	battle_node.add_child(_aim_ring)

	for i in range(_buttons.size()):
		var btn: Button = _buttons[i]
		if i < _skills.size():
			btn.visible = true
			if btn.has_method("configure_skill"):
				btn.call("configure_skill", _skills[i])
			btn.button_down.connect(_begin_aim.bind(i))
		else:
			btn.visible = false
	sync_buttons(_current_mana, false)


func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	if not enabled:
		cancel_aim()


func tick(delta: float, current_mana: float, is_battle_over: bool) -> void:
	_current_mana = current_mana
	if not is_battle_over:
		for sid in _cooldowns.keys():
			_cooldowns[sid] = maxf(0.0, float(_cooldowns[sid]) - delta)
	sync_buttons(current_mana, is_battle_over)


func sync_buttons(current_mana: float, is_battle_over: bool) -> void:
	_current_mana = current_mana
	for i in range(_buttons.size()):
		var btn: Button = _buttons[i]
		if i >= _skills.size():
			btn.disabled = true
			continue
		var s: Dictionary = _skills[i]
		var sid: String = str(s.get("id", ""))
		var cd_left: float = float(_cooldowns.get(sid, 0.0))
		var cd_total: float = float(s.get("cooldown", 8.0))
		var mana_cost: int = int(round(float(s.get("mana", 30.0))))
		if btn.has_method("update_slot_state"):
			btn.call("update_slot_state", cd_left, cd_total, current_mana, _enabled and not is_battle_over, _aiming_slot == i)
			continue
		var sname: String = str(s.get("name", sid))
		if cd_left > 0.05:
			btn.text = "%s (%.1fs)" % [sname, cd_left]
			btn.disabled = true
		else:
			btn.text = "%s (%d Mana)" % [sname, mana_cost]
			btn.disabled = is_battle_over or not _enabled or current_mana < float(mana_cost)


func handle_input(event: InputEvent) -> bool:
	if _aiming_slot < 0 or battle_node == null:
		return false

	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and k.keycode == KEY_ESCAPE:
			cancel_aim()
			return true

	if event is InputEventMouseMotion:
		_update_aim_pos((event as InputEventMouseMotion).position)
	elif event is InputEventScreenDrag:
		_update_aim_pos((event as InputEventScreenDrag).position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			cancel_aim()
			return true
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var world_pos: Vector2 = _screen_to_world(mb.position)
			if world_pos.y < CANCEL_ZONE_Y:
				commit_slot_at(_aiming_slot, world_pos)
			else:
				cancel_aim()
			return true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if not st.pressed:
			var world_pos: Vector2 = _screen_to_world(st.position)
			if world_pos.y < CANCEL_ZONE_Y:
				commit_slot_at(_aiming_slot, world_pos)
			else:
				cancel_aim()
			return true
	return false


func cancel_aim() -> void:
	if _aiming_slot >= 0:
		_aiming_slot = -1
		if _aim_ring != null:
			_aim_ring.visible = false
		for e in _get_living_enemies():
			e.set_targeted(false)
		aiming_changed.emit(false)


func commit_slot_at(slot_idx: int, impact_pos: Vector2) -> bool:
	cancel_aim()
	if not _enabled or slot_idx < 0 or slot_idx >= _skills.size():
		return false
	var skill: Dictionary = _skills[slot_idx]
	var sid: String = str(skill.get("id", ""))
	var mana_cost: float = float(skill.get("mana", 30.0))
	if float(_cooldowns.get(sid, 0.0)) > 0.05 or _current_mana < mana_cost:
		return false

	_current_mana -= mana_cost
	_cooldowns[sid] = float(skill.get("cooldown", 8.0))
	mana_spent.emit(mana_cost)

	var params: Dictionary = skill.get("params", {}) as Dictionary
	var dmg: int = int(params.get("damage", 40))
	var radius: float = float(params.get("radius", 230.0))
	var element: String = str(skill.get("element", "wind"))
	var enemies: Array[EnemyBase] = _get_living_enemies()

	_execute_skill(sid, element, impact_pos, dmg, radius, params, enemies)
	sync_buttons(_current_mana, false)
	return true


func get_equipped_skill_id(slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= _skills.size():
		return ""
	return str(_skills[slot_idx].get("id", ""))


func _begin_aim(slot_idx: int) -> void:
	if not _enabled or slot_idx < 0 or slot_idx >= _skills.size():
		return
	var skill: Dictionary = _skills[slot_idx]
	var sid: String = str(skill.get("id", ""))
	if float(_cooldowns.get(sid, 0.0)) > 0.05 or _current_mana < float(skill.get("mana", 30.0)):
		return
	_aiming_slot = slot_idx
	var params: Dictionary = skill.get("params", {}) as Dictionary
	_aiming_radius = float(params.get("radius", 230.0))
	_aim_ring.configure(_aiming_radius, str(skill.get("element", "wind")))
	_aim_ring.visible = true
	aiming_changed.emit(true)
	_update_aim_pos(battle_node.get_viewport().get_mouse_position())


func _update_aim_pos(screen_pos: Vector2) -> void:
	var world_pos: Vector2 = _screen_to_world(screen_pos)
	_aim_ring.position = world_pos
	for e in _get_living_enemies():
		e.set_targeted(e.position.distance_to(world_pos) <= _aiming_radius)


func _execute_skill(sid: String, element: String, impact_pos: Vector2, dmg: int, radius: float, params: Dictionary, enemies: Array[EnemyBase]) -> void:
	var vfx_key: String = sid
	var sfx_key: String = "lightning"
	var shake: float = 10.0

	match sid:
		"lightning_strike", "chain_tempest":
			var stun_dur: float = float(params.get("stun_duration", 1.4))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var was_frozen: bool = e.is_frozen()
					var mult: float = (1.5 + _combo_mult_bonus) if was_frozen else 1.0
					var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * mult)))
					e.take_hit(hit_dmg, 12.0, "wind", false)
					e.apply_stun(stun_dur)
					_notify_boss_spell_hit(e, hit_dmg)
					if was_frozen and projectiles_container != null:
						VfxHelper.spawn_damage_number(projectiles_container, e.position + Vector2(0, -130), hit_dmg, true, "KIRILMA!")
			sfx_key = "lightning" if sid == "lightning_strike" else "chain_tempest"
			shake = 12.0 if sid == "lightning_strike" else 15.0
		"fire_rain", "meteor_storm":
			var burn_dps: int = int(params.get("burn_dps", 10))
			var burn_dur: float = float(params.get("burn_duration", 3.5))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var was_frozen: bool = e.is_frozen()
					var mult: float = (1.35 + _combo_mult_bonus) if was_frozen else 1.0
					var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * mult)))
					e.take_hit(hit_dmg, 6.0, "fire", false)
					e.apply_burn(burn_dps, burn_dur)
					_notify_boss_spell_hit(e, hit_dmg)
					if was_frozen and projectiles_container != null:
						VfxHelper.spawn_damage_number(projectiles_container, e.position + Vector2(0, -130), hit_dmg, true, "BUHAR!")
			sfx_key = "fire_rain" if sid == "fire_rain" else "meteor_storm"
			shake = 14.0 if sid == "fire_rain" else 17.0
		"frost_nova", "glacial_wall":
			var freeze_dur: float = float(params.get("freeze_duration", 3.2))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var hit_dmg: int = _apply_siege_spell_bonus(e, dmg)
					e.take_hit(hit_dmg, 4.0, "water", false)
					e.apply_freeze(freeze_dur)
					_notify_boss_spell_hit(e, hit_dmg)
			sfx_key = "frost_nova"
			shake = 9.0 if sid == "frost_nova" else 12.0
		"wind_blade":
			var kb: float = float(params.get("knockback", 120.0))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var hit_dmg: int = _apply_siege_spell_bonus(e, dmg)
					e.take_hit(hit_dmg, kb, "wind", false)
					_notify_boss_spell_hit(e, hit_dmg)
			sfx_key = "wind_blade"
			shake = 10.0
		"earth_quake":
			var stun_dur: float = float(params.get("stun_duration", 1.6))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var hit_dmg: int = _apply_siege_spell_bonus(e, dmg)
					e.apply_armor_shred(0.45, 5.0)
					e.take_hit(hit_dmg, 10.0, "earth", false, 0.35)
					e.apply_stun(stun_dur)
					_notify_boss_spell_hit(e, hit_dmg)
			sfx_key = "earth_quake"
			shake = 15.0
		"void_rift":
			var stun_dur: float = float(params.get("stun_duration", 2.2))
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					var hit_dmg: int = _apply_siege_spell_bonus(e, dmg)
					e.global_position = e.global_position.lerp(impact_pos, 0.55 * (1.0 - e.knockback_resist))
					e.take_hit(hit_dmg, 0.0, element, false, 0.5)
					e.apply_stun(stun_dur)
					_notify_boss_spell_hit(e, hit_dmg)
			sfx_key = "void_rift"
			shake = 16.0
		_:
			for e in enemies:
				if e.position.distance_to(impact_pos) <= radius:
					e.take_hit(_apply_siege_spell_bonus(e, dmg), 8.0, element, false)

	if projectiles_container != null:
		VfxHelper.spawn_skill_vfx(projectiles_container, impact_pos, radius, vfx_key)
	AudioManager.play_sfx(sfx_key, -2.0, 0.06)
	screen_shake_requested.emit(shake)


func _apply_siege_spell_bonus(enemy: EnemyBase, base_dmg: int) -> int:
	if enemy == null or not bool(enemy.get_meta("is_siege_engine", false)):
		return base_dmg
	var boosted: int = maxi(base_dmg + 1, int(round(float(base_dmg) * CombatFeel.SIEGE_SPELL_DAMAGE_MULT)))
	if projectiles_container != null:
		VfxHelper.spawn_damage_number(projectiles_container, enemy.position + Vector2(0.0, -145.0), boosted, true, "KUŞATMA KIRILDI!")
	return boosted


func _notify_boss_spell_hit(enemy: EnemyBase, spell_dmg: int) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var bb: Node = enemy.get_node_or_null("BossBehavior")
	if bb != null and bb.has_method("on_spell_hit"):
		bb.call("on_spell_hit", spell_dmg)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return battle_node.get_canvas_transform().affine_inverse() * screen_pos


func _get_living_enemies() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	if entities_container == null:
		return list
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state != EnemyBase.State.DEAD:
				list.append(e)
	return list
