class_name BattleLoadout
extends RefCounted

const MULTISHOT_DAMAGE_SCALES: Array[float] = [1.0, 0.78, 0.68, 0.60, 0.55]


static func get_multishot_scale(arrow_count: int) -> float:
	var idx: int = clampi(arrow_count - 1, 0, MULTISHOT_DAMAGE_SCALES.size() - 1)
	return MULTISHOT_DAMAGE_SCALES[idx]


static func build(gs: Node, db: Node) -> Dictionary:
	var b: Dictionary = LoadoutService.compute_battle_bonuses(gs, db)
	var weapon_id: String = str(gs.equipped_weapon)
	var weapon_def: Dictionary = db.get_weapon(weapon_id)
	var weapon_tier: int = maxi(1, int(b.get("weapon_tier", 1)))
	var weapon_special: String = str(b.get("weapon_special", "steady_aim"))

	var arrow_count: int = gs.get_arrow_count()
	var arrow_speed: float = 2250.0
	if weapon_special == "steady_aim":
		arrow_speed *= 1.0 + 0.08 * float(weapon_tier - 1)

	var knockback: float = gs.get_arrow_knockback()
	var armor_pierce: float = clampf(float(b.get("armor_pierce", 0.0)), 0.0, 0.95)
	if weapon_special == "armor_pierce":
		armor_pierce = clampf(armor_pierce + 0.40 + 0.04 * float(weapon_tier - 1), 0.0, 0.95)
		knockback *= 1.35

	var crit_mult: float = Combat.CRIT_MULT + float(b.get("crit_dmg_bonus", 0.0))
	if weapon_special == "crit_siphon":
		crit_mult += 0.15

	var bow_cfg: Dictionary = {
		"weapon_id": weapon_id,
		"damage": gs.get_bow_damage(),
		"fire_interval": gs.get_fire_interval(),
		"arrow_speed": arrow_speed,
		"arrow_count": arrow_count,
		"multishot_scale": get_multishot_scale(arrow_count),
		"crit_chance": gs.get_crit_chance(),
		"crit_mult": crit_mult,
		"knockback": knockback,
		"element": str(b.get("weapon_element", "none")),
		"special_id": weapon_special,
		"tier": weapon_tier,
		"armor_pierce": armor_pierce,
		"name": str(weapon_def.get("name", weapon_id)),
	}

	var skills_cfg: Array[Dictionary] = []
	var spell_power: float = gs.get_spell_power_mult()
	var cd_reduce: float = clampf(float(b.get("cooldown_reduce_pct", 0.0)), 0.0, 0.45)
	var unlocked_spell_slots: int = UnlockService.get_unlocked_spell_slots(gs, db)
	for slot_i in range(mini(unlocked_spell_slots, gs.equipped_skills.size())):
		var sid: String = str(gs.equipped_skills[slot_i])
		var sdef: Dictionary = db.get_skill(sid)
		if sdef.is_empty():
			continue
		var slvl: int = maxi(1, int(gs.owned_skills.get(sid, 1)))
		var stier: int = SpellGeometry.get_tier(slvl)
		var lvl_mult: float = 1.0 + 0.12 * float(slvl - 1)
		var base_params: Dictionary = (sdef.get("params", {}) as Dictionary).duplicate(true)
		if base_params.has("damage"):
			base_params["damage"] = maxi(1, int(round(float(base_params["damage"]) * lvl_mult * spell_power)))
		if base_params.has("radius"):
			base_params["radius"] = snappedf(SpellGeometry.get_scaled_radius(float(base_params["radius"]), slvl), 1.0)
		if base_params.has("burn_dps"):
			base_params["burn_dps"] = maxi(1, int(round(float(base_params["burn_dps"]) * lvl_mult * spell_power)))
		if base_params.has("freeze_duration"):
			base_params["freeze_duration"] = float(base_params["freeze_duration"]) * (1.0 + 0.05 * float(slvl - 1))
		if base_params.has("stun_duration"):
			base_params["stun_duration"] = float(base_params["stun_duration"]) * (1.0 + 0.05 * float(slvl - 1))
		skills_cfg.append({
			"id": sid,
			"name": str(sdef.get("name", sid)),
			"element": str(sdef.get("element", "wind")),
			"aim_type": str(sdef.get("aim_type", "circle")),
			"mana": float(sdef.get("mana", 30.0)),
			"cooldown": maxf(1.5, float(sdef.get("cooldown", 8.0)) * (1.0 - cd_reduce)),
			"level": slvl,
			"tier": stier,
			"params": base_params,
		})

	var turrets_cfg: Array[Dictionary] = []
	var turret_slots: int = gs.get_turret_slots()
	var base_turret_dmg: float = float(gs.get_turret_damage())
	var turret_speed_mult: float = 1.0 + float(b.get("turret_speed_pct", 0.0))
	for i in range(turret_slots):
		var tid: String = str(gs.equipped_turrets[i]) if i < gs.equipped_turrets.size() else "arcane_turret"
		var tdef: Dictionary = db.get_turret(tid)
		if tdef.is_empty():
			tdef = db.get_turret("arcane_turret")
			tid = "arcane_turret"
		var tstate: Dictionary = gs.owned_turrets.get(tid, {"level": 1}) as Dictionary
		var tlvl: int = maxi(1, int(tstate.get("level", 1)))
		var lvl_mult: float = 1.0 + 0.10 * float(tlvl - 1)
		turrets_cfg.append({
			"id": tid,
			"name": str(tdef.get("name", tid)),
			"level": tlvl,
			"element": str(tdef.get("element", "wind")),
			"damage": maxi(3, int(round(base_turret_dmg * float(tdef.get("damage_mult", 1.0)) * lvl_mult))),
			"fire_interval": maxf(0.22, float(tdef.get("fire_interval", 1.35)) / turret_speed_mult),
			"splash_radius": float(tdef.get("splash_radius", 72.0)),
			"special_id": str(tdef.get("special_id", "arcane_splash")),
			"icon_color": str(tdef.get("icon_color", "#6b8cff")),
		})

	var wall_cfg: Dictionary = {
		"id": str(b.get("wall_id", "stone_wall")),
		"overlay": str(b.get("wall_overlay", "none")),
		"max_hp": gs.get_wall_max_hp(),
		"armor": float(b.get("wall_armor", 0.0)),
		"reflect": float(b.get("wall_reflect", 0.0)),
		"wave_shield_ratio": float(b.get("wall_wave_shield", 0.0)),
	}

	var moat_def: Dictionary = db.get_moat(str(gs.equipped_moat))
	var moat_cfg: Dictionary = {
		"enabled": gs.has_lava_moat(),
		"id": str(gs.equipped_moat),
		"element": str(moat_def.get("element", "fire")),
		"dps": maxi(2, int(round(float(gs.get_lava_dps()) * float(moat_def.get("dps_mult", 1.0))))),
		"slow_ratio": clampf(float(moat_def.get("slow_ratio", 0.35)), 0.0, 0.75),
		"armor_shred": clampf(float(moat_def.get("armor_shred", 0.0)), 0.0, 0.75),
		"icon_color": str(moat_def.get("icon_color", "#f05a28")),
	}

	return {
		"bow": bow_cfg,
		"skills": skills_cfg,
		"turrets": turrets_cfg,
		"wall": wall_cfg,
		"moat": moat_cfg,
		"mana_max": gs.get_max_mana(),
		"mana_regen": gs.get_mana_regen(),
		"bonuses": b,
	}
