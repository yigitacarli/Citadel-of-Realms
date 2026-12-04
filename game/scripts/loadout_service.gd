class_name LoadoutService
extends RefCounted


static func equip_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	if not ShopService.is_owned(gs, "weapon", weapon_id):
		return false
	var w: Dictionary = db.get_weapon(weapon_id)
	if w.is_empty():
		return false
	gs.equipped_weapon = weapon_id
	gs.equipped_element = str(w.get("element", "none"))
	gs.loadout_changed.emit()
	return true


static func equip_turret(gs: Node, slot_idx: int, turret_id: String) -> bool:
	if slot_idx < 0 or slot_idx > 1 or not ShopService.is_owned(gs, "turret", turret_id):
		return false
	gs.equipped_turrets[slot_idx] = turret_id
	gs.loadout_changed.emit()
	return true


static func equip_skill(gs: Node, slot_idx: int, skill_id: String) -> bool:
	if slot_idx < 0 or slot_idx > 2 or not ShopService.is_owned(gs, "skill", skill_id):
		return false
	var existing_idx: int = gs.equipped_skills.find(skill_id)
	if existing_idx != -1 and existing_idx != slot_idx:
		gs.equipped_skills[existing_idx] = gs.equipped_skills[slot_idx]
	gs.equipped_skills[slot_idx] = skill_id
	gs.loadout_changed.emit()
	return true


static func equip_moat(gs: Node, moat_id: String) -> bool:
	if not ShopService.is_owned(gs, "moat", moat_id):
		return false
	gs.equipped_moat = moat_id
	gs.loadout_changed.emit()
	return true


static func compute_battle_bonuses(gs: Node, db: Node) -> Dictionary:
	var b: Dictionary = {
		"weapon_dmg_flat": 0.0,
		"weapon_fire_rate_mult": 1.0,
		"weapon_crit_bonus": 0.0,
		"weapon_element": "none",
		"weapon_special": "steady_aim",
		"weapon_tier": 1,
		"wall_id": "stone_wall",
		"wall_overlay": "none",
		"wall_hp_mult": 1.0,
		"wall_armor": 0.0,
		"wall_reflect": 0.0,
		"wall_wave_shield": 0.0,
		"mana_regen_flat": 0.0,
		"bow_dmg_pct": 0.0,
		"fire_rate_pct": 0.0,
		"crit_chance": 0.0,
		"crit_dmg_bonus": 0.0,
		"armor_pierce": 0.0,
		"gold_pct": 0.0,
		"spell_pct": 0.0,
		"turret_dmg_pct": 0.0,
		"turret_speed_pct": 0.0,
		"all_dmg_pct": 0.0,
		"cooldown_reduce_pct": 0.0,
		"boss_dmg_pct": 0.0,
		"combo_mult_bonus": 0.0,
		"knockback_pct": 0.0,
		"moat_dmg_pct": 0.0,
		"kill_heal_wall": 0.0,
		"wave_heal_pct": 0.0,
		"crit_mana_restore": 0.0,
		"second_wind_pct": 0.0,
	}

	var w: Dictionary = db.get_weapon(str(gs.equipped_weapon))
	if not w.is_empty():
		var w_lvl: int = maxi(1, ShopService.get_owned_level(gs, "weapon", str(gs.equipped_weapon)))
		var w_tier: int = ShopService.get_visual_tier(w, w_lvl)
		var tier_mult: float = 1.0 + 0.12 * float(w_tier - 1)
		b["weapon_dmg_flat"] = (float(w.get("base_dmg_bonus", 0.0)) + float(w.get("dmg_per_level", 2.5)) * float(w_lvl - 1)) * tier_mult
		b["weapon_fire_rate_mult"] = float(w.get("fire_rate_mult", 1.0)) * (1.0 + 0.03 * float(w_tier - 1))
		b["weapon_crit_bonus"] = float(w.get("crit_bonus", 0.0))
		b["weapon_element"] = str(w.get("element", "none"))
		b["weapon_special"] = str(w.get("special_id", "steady_aim"))
		b["weapon_tier"] = w_tier

	# GDD v2: Wall tier is automatically derived from Sur Canı (wall_hp) upgrade level
	var wall_tier: Dictionary = db.get_wall_tier_for_level(gs.get_upgrade_level("wall_hp"))
	if not wall_tier.is_empty():
		b["wall_id"] = str(wall_tier.get("id", "stone_wall"))
		b["wall_overlay"] = str(wall_tier.get("overlay", "none"))
		b["wall_hp_mult"] = float(wall_tier.get("hp_mult", 1.0))
		b["wall_armor"] = float(wall_tier.get("armor_flat", 0.0))
		b["wall_reflect"] = float(wall_tier.get("reflect", 0.0))
		b["wall_wave_shield"] = float(wall_tier.get("wave_shield", 0.0))
		b["mana_regen_flat"] = float(b["mana_regen_flat"]) + float(wall_tier.get("mana_regen", 0.0))

	# GDD v2: Boss Trophies apply automatic permanent passive bonuses
	for tid in gs.trophies:
		var trophy: Dictionary = db.get_trophy(str(tid))
		if trophy.is_empty():
			continue
		var stat: String = str(trophy.get("stat", ""))
		var val: float = float(trophy.get("value", 0.0))
		if b.has(stat):
			b[stat] = float(b[stat]) + val

	return b
