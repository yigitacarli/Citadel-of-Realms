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
var _aiming_type: String = "circle"
var _aiming_tier: int = 0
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
	var aim_type: String = str(skill.get("aim_type", "circle"))
	var tier: int = int(skill.get("tier", SpellGeometry.get_tier(int(skill.get("level", 1)))))
	var enemies: Array[EnemyBase] = _get_living_enemies()

	_execute_skill(sid, element, impact_pos, dmg, radius, params, enemies, aim_type, tier)
	sync_buttons(_current_mana, false)
	return true


func get_equipped_skill_id(slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= _skills.size():
		return ""
	return str(_skills[slot_idx].get("id", ""))


func reduce_cooldowns(ratio: float, flat_trim: float = 2.0) -> void:
	var factor: float = clampf(1.0 - ratio, 0.45, 1.0)
	for s in _skills:
		var sid: String = str(s.get("id", ""))
		s["cooldown"] = maxf(1.2, float(s.get("cooldown", 8.0)) * factor)
		if _cooldowns.has(sid):
			_cooldowns[sid] = maxf(0.0, float(_cooldowns[sid]) - flat_trim)
	sync_buttons(_current_mana, false)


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
	_aiming_type = str(skill.get("aim_type", "circle"))
	_aiming_tier = int(skill.get("tier", SpellGeometry.get_tier(int(skill.get("level", 1)))))
	_aim_ring.configure(_aiming_radius, str(skill.get("element", "wind")), _aiming_type, _aiming_tier)
	_aim_ring.visible = true
	aiming_changed.emit(true)
	_update_aim_pos(battle_node.get_viewport().get_mouse_position())


func _update_aim_pos(screen_pos: Vector2) -> void:
	var world_pos: Vector2 = _screen_to_world(screen_pos)
	_aim_ring.position = world_pos
	for e in _get_living_enemies():
		e.set_targeted(SpellGeometry.is_in_area(e.position, world_pos, _aiming_radius, _aiming_type))


func _execute_skill(sid: String, element: String, impact_pos: Vector2, dmg: int, radius: float, params: Dictionary, enemies: Array[EnemyBase], aim_type: String = "circle", tier: int = 0) -> void:
	var vfx_key: String = sid
	var sfx_key: String = "lightning"
	var shake: float = 10.0 + float(tier) * 1.5
	var hit_ids: Dictionary = {}

	for e in enemies:
		if not SpellGeometry.is_in_area(e.position, impact_pos, radius, aim_type):
			continue
		hit_ids[e.get_instance_id()] = true
		var core_mult: float = CombatFeel.POINT_CORE_DAMAGE_MULT if SpellGeometry.is_point_core(e.position, impact_pos, radius, aim_type) else 1.0
		e.set_meta("dmg_src", "spell")
		match sid:
			"lightning_strike", "chain_tempest":
				var was_frozen: bool = e.is_frozen()
				var mult: float = ((1.5 + _combo_mult_bonus) if was_frozen else 1.0) * core_mult
				var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * mult)))
				e.take_hit(hit_dmg, 12.0, "wind", false)
				e.apply_stun(float(params.get("stun_duration", 1.4)))
				_notify_boss_spell_hit(e, hit_dmg)
				if was_frozen and projectiles_container != null:
					VfxHelper.spawn_damage_number(projectiles_container, e.position + Vector2(0, -130), hit_dmg, true, "KIRILMA!")
			"fire_rain", "meteor_storm":
				var was_frozen: bool = e.is_frozen()
				var mult: float = ((1.35 + _combo_mult_bonus) if was_frozen else 1.0) * core_mult
				var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * mult)))
				e.take_hit(hit_dmg, 6.0, "fire", false)
				e.apply_burn(int(params.get("burn_dps", 10)), float(params.get("burn_duration", 3.5)), "spell")
				_notify_boss_spell_hit(e, hit_dmg)
				if was_frozen and projectiles_container != null:
					VfxHelper.spawn_damage_number(projectiles_container, e.position + Vector2(0, -130), hit_dmg, true, "BUHAR!")
			"frost_nova", "glacial_wall":
				var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * core_mult)))
				e.take_hit(hit_dmg, 4.0, "water", false)
				e.apply_freeze(float(params.get("freeze_duration", 3.2)))
				_notify_boss_spell_hit(e, hit_dmg)
			"wind_blade":
				var kb: float = float(params.get("knockback", 120.0)) * (1.0 + 0.18 * float(tier))
				var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * core_mult)))
				e.take_hit(hit_dmg, kb, "wind", false)
				_notify_boss_spell_hit(e, hit_dmg)
			"earth_quake":
				var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * core_mult)))
				e.apply_armor_shred(minf(0.72, 0.45 + 0.08 * float(tier)), 5.0)
				e.take_hit(hit_dmg, 10.0, "earth", false, 0.35)
				e.apply_stun(float(params.get("stun_duration", 1.6)))
				_notify_boss_spell_hit(e, hit_dmg)
			"void_rift":
				var hit_dmg: int = _apply_siege_spell_bonus(e, int(round(float(dmg) * core_mult)))
				var pull: float = minf(0.75, 0.55 + 0.06 * float(tier)) * (1.0 - e.knockback_resist)
				e.global_position = e.global_position.lerp(impact_pos, pull)
				e.take_hit(hit_dmg, 0.0, element, false, 0.5)
				e.apply_stun(float(params.get("stun_duration", 2.2)))
				_notify_boss_spell_hit(e, hit_dmg)
			_:
				e.take_hit(_apply_siege_spell_bonus(e, int(round(float(dmg) * core_mult))), 8.0, element, false)

	SpellGeometry.apply_tier_effects(sid, tier, impact_pos, dmg, radius, params, enemies, hit_ids, projectiles_container)
	sfx_key = sid if sid in ["chain_tempest", "fire_rain", "meteor_storm", "frost_nova", "wind_blade", "earth_quake", "void_rift"] else ("frost_nova" if sid == "glacial_wall" else "lightning")
	shake += 4.0 if sid in ["meteor_storm", "void_rift", "earth_quake", "chain_tempest"] else 2.0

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
