class_name InventoryService
extends RefCounted

const MAX_EVOLVE_TIER: int = 3
const MAX_RELIC_STARS: int = 5
const EVOLVE_LEVEL_THRESHOLDS: Array[int] = [10, 25]
const RELIC_SHARDS_PER_STAR: Array[int] = [1, 2, 4, 7, 12]


static func get_weapon_level_cost(weapon: Dictionary, current_level: int) -> int:
	var rarity_mult: float = _rarity_cost_mult(str(weapon.get("rarity", "common")))
	return maxi(25, int(round((45.0 + float(current_level) * 32.0) * rarity_mult * pow(1.08, float(current_level / 5)))))


static func get_weapon_evolve_req(weapon: Dictionary, current_tier: int) -> Dictionary:
	if current_tier >= MAX_EVOLVE_TIER:
		return {}
	var req_level: int = EVOLVE_LEVEL_THRESHOLDS[clampi(current_tier - 1, 0, EVOLVE_LEVEL_THRESHOLDS.size() - 1)]
	return {
		"req_level": req_level,
		"material_id": str(weapon.get("evolve_material", "essence_forest")),
		"material_count": 4 * current_tier,
		"rune_count": current_tier,
		"gold": 250 * current_tier * current_tier,
	}


static func unlock_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	if gs.owned_weapons.has(weapon_id):
		return false
	var w: Dictionary = db.get_weapon(weapon_id)
	if w.is_empty():
		return false
	if gs.highest_unlocked_stage < int(w.get("unlock_stage", 1)):
		return false
	var p: Dictionary = db.get_item_price(w)
	var currency: String = str(p.get("currency", "gold"))
	var amount: int = int(p.get("amount", 0))
	if not gs.spend_currency(currency, amount):
		return false
	gs.owned_weapons[weapon_id] = {"level": 1, "tier": 1}
	gs.inventory_changed.emit()
	return true


static func level_up_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	if not gs.owned_weapons.has(weapon_id):
		return false
	var w: Dictionary = db.get_weapon(weapon_id)
	var state: Dictionary = gs.owned_weapons[weapon_id] as Dictionary
	var lvl: int = int(state.get("level", 1))
	if lvl >= int(w.get("max_level", 50)):
		return false
	var cost: int = get_weapon_level_cost(w, lvl)
	if not gs.spend_currency("gold", cost):
		return false
	state["level"] = lvl + 1
	gs.owned_weapons[weapon_id] = state
	gs.inventory_changed.emit()
	return true


static func evolve_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	if not gs.owned_weapons.has(weapon_id):
		return false
	var w: Dictionary = db.get_weapon(weapon_id)
	var state: Dictionary = gs.owned_weapons[weapon_id] as Dictionary
	var lvl: int = int(state.get("level", 1))
	var tier: int = int(state.get("tier", 1))
	var req: Dictionary = get_weapon_evolve_req(w, tier)
	if req.is_empty() or lvl < int(req["req_level"]):
		return false
	var mat_id: String = str(req["material_id"])
	var mat_cnt: int = int(req["material_count"])
	var rune_cnt: int = int(req["rune_count"])
	var gold_cost: int = int(req["gold"])
	if gs.get_material_count(mat_id) < mat_cnt or gs.get_material_count("evolve_rune") < rune_cnt or not gs.can_afford("gold", gold_cost):
		return false
	gs.consume_material(mat_id, mat_cnt)
	gs.consume_material("evolve_rune", rune_cnt)
	gs.spend_currency("gold", gold_cost)
	state["tier"] = tier + 1
	gs.owned_weapons[weapon_id] = state
	gs.inventory_changed.emit()
	return true


static func equip_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	if not gs.owned_weapons.has(weapon_id):
		return false
	var w: Dictionary = db.get_weapon(weapon_id)
	if w.is_empty():
		return false
	gs.equipped_weapon = weapon_id
	gs.equipped_element = str(w.get("element", "none"))
	gs.loadout_changed.emit()
	return true


static func unlock_turret(gs: Node, db: Node, turret_id: String) -> bool:
	if gs.owned_turrets.has(turret_id):
		return false
	var t: Dictionary = db.get_turret(turret_id)
	if t.is_empty() or gs.highest_unlocked_stage < int(t.get("unlock_stage", 1)):
		return false
	var p: Dictionary = db.get_item_price(t)
	if not gs.spend_currency(str(p.get("currency", "gold")), int(p.get("amount", 0))):
		return false
	gs.owned_turrets[turret_id] = {"level": 1}
	gs.inventory_changed.emit()
	return true


static func get_turret_level_cost(turret: Dictionary, current_level: int) -> int:
	return maxi(30, int(round((55.0 + float(current_level) * 35.0) * _rarity_cost_mult(str(turret.get("rarity", "common"))))))


static func level_up_turret(gs: Node, db: Node, turret_id: String) -> bool:
	if not gs.owned_turrets.has(turret_id):
		return false
	var t: Dictionary = db.get_turret(turret_id)
	var state: Dictionary = gs.owned_turrets[turret_id] as Dictionary
	var lvl: int = int(state.get("level", 1))
	if lvl >= int(t.get("max_level", 40)):
		return false
	var cost: int = get_turret_level_cost(t, lvl)
	if not gs.spend_currency("gold", cost):
		return false
	state["level"] = lvl + 1
	gs.owned_turrets[turret_id] = state
	gs.inventory_changed.emit()
	return true


static func equip_turret(gs: Node, slot_idx: int, turret_id: String) -> bool:
	if slot_idx < 0 or slot_idx > 1 or not gs.owned_turrets.has(turret_id):
		return false
	gs.equipped_turrets[slot_idx] = turret_id
	gs.loadout_changed.emit()
	return true


static func unlock_wall(gs: Node, db: Node, wall_id: String) -> bool:
	if gs.owned_walls.has(wall_id):
		return false
	var w: Dictionary = db.get_wall(wall_id)
	if w.is_empty() or gs.highest_unlocked_stage < int(w.get("unlock_stage", 1)):
		return false
	var p: Dictionary = db.get_item_price(w)
	if not gs.spend_currency(str(p.get("currency", "gold")), int(p.get("amount", 0))):
		return false
	gs.owned_walls.append(wall_id)
	gs.inventory_changed.emit()
	return true


static func equip_wall(gs: Node, wall_id: String) -> bool:
	if not gs.owned_walls.has(wall_id):
		return false
	gs.equipped_wall = wall_id
	gs.loadout_changed.emit()
	return true


static func unlock_moat(gs: Node, db: Node, moat_id: String) -> bool:
	if gs.owned_moats.has(moat_id):
		return false
	var m: Dictionary = db.get_moat(moat_id)
	if m.is_empty() or gs.highest_unlocked_stage < int(m.get("unlock_stage", 1)):
		return false
	var p: Dictionary = db.get_item_price(m)
	if not gs.spend_currency(str(p.get("currency", "gold")), int(p.get("amount", 0))):
		return false
	gs.owned_moats.append(moat_id)
	gs.inventory_changed.emit()
	return true


static func equip_moat(gs: Node, moat_id: String) -> bool:
	if not gs.owned_moats.has(moat_id):
		return false
	gs.equipped_moat = moat_id
	gs.loadout_changed.emit()
	return true


static func unlock_skill(gs: Node, db: Node, skill_id: String) -> bool:
	if gs.owned_skills.has(skill_id):
		return false
	var s: Dictionary = db.get_skill(skill_id)
	if s.is_empty() or gs.highest_unlocked_stage < int(s.get("unlock_stage", 1)):
		return false
	var p: Dictionary = db.get_item_price(s)
	if not gs.spend_currency(str(p.get("currency", "gold")), int(p.get("amount", 0))):
		return false
	gs.owned_skills[skill_id] = 1
	gs.inventory_changed.emit()
	return true


static func level_up_skill(gs: Node, db: Node, skill_id: String) -> bool:
	if not gs.owned_skills.has(skill_id):
		return false
	var s: Dictionary = db.get_skill(skill_id)
	var lvl: int = int(gs.owned_skills[skill_id])
	if lvl >= int(s.get("max_level", 10)):
		return false
	var cost: int = maxi(50, 80 * lvl)
	if not gs.spend_currency("gold", cost):
		return false
	gs.owned_skills[skill_id] = lvl + 1
	gs.inventory_changed.emit()
	return true


static func equip_skill(gs: Node, slot_idx: int, skill_id: String) -> bool:
	if slot_idx < 0 or slot_idx > 2 or not gs.owned_skills.has(skill_id):
		return false
	var existing_idx: int = gs.equipped_skills.find(skill_id)
	if existing_idx != -1 and existing_idx != slot_idx:
		gs.equipped_skills[existing_idx] = gs.equipped_skills[slot_idx]
	gs.equipped_skills[slot_idx] = skill_id
	gs.loadout_changed.emit()
	return true


static func get_relic_shards_needed(current_stars: int) -> int:
	if current_stars >= MAX_RELIC_STARS:
		return 0
	return RELIC_SHARDS_PER_STAR[clampi(current_stars, 0, RELIC_SHARDS_PER_STAR.size() - 1)]


static func upgrade_relic_star(gs: Node, relic_id: String) -> bool:
	if not gs.relics.has(relic_id):
		return false
	var entry: Dictionary = gs.relics[relic_id] as Dictionary
	var stars: int = int(entry.get("stars", 0))
	var shards: int = int(entry.get("shards", 0))
	var need: int = get_relic_shards_needed(stars)
	if need <= 0 or shards < need:
		return false
	entry["shards"] = shards - need
	entry["stars"] = stars + 1
	gs.relics[relic_id] = entry
	gs.inventory_changed.emit()
	return true


static func equip_relic(gs: Node, slot_idx: int, relic_id: String) -> bool:
	if slot_idx < 0 or slot_idx > 3:
		return false
	if relic_id.is_empty():
		gs.equipped_relics[slot_idx] = ""
		gs.loadout_changed.emit()
		return true
	if not gs.relics.has(relic_id) or int((gs.relics[relic_id] as Dictionary).get("stars", 0)) <= 0:
		return false
	var existing_idx: int = gs.equipped_relics.find(relic_id)
	if existing_idx != -1 and existing_idx != slot_idx:
		gs.equipped_relics[existing_idx] = ""
	gs.equipped_relics[slot_idx] = relic_id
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
		"wall_hp_mult": 1.0,
		"wall_armor": 0.0,
		"wall_reflect": 0.0,
		"wall_wave_shield": 0.0,
		"mana_regen_flat": 0.0,
		"bow_dmg_pct": 0.0,
		"fire_rate_pct": 0.0,
		"crit_chance": 0.0,
		"crit_dmg_bonus": 0.0,
		"gold_pct": 0.0,
		"spell_pct": 0.0,
		"turret_dmg_pct": 0.0,
		"turret_speed_pct": 0.0,
		"all_dmg_pct": 0.0,
		"cooldown_reduce_pct": 0.0,
		"boss_dmg_pct": 0.0,
		"frozen_bonus_dmg": 0.0,
		"combo_mult_bonus": 0.0,
		"knockback_pct": 0.0,
		"moat_dmg_pct": 0.0,
		"kill_heal_wall": 0.0,
		"wave_heal_pct": 0.0,
		"crit_mana_restore": 0.0,
		"second_wind_pct": 0.0,
	}
	var w: Dictionary = db.get_weapon(gs.equipped_weapon)
	if not w.is_empty():
		var w_state: Dictionary = gs.owned_weapons.get(gs.equipped_weapon, {"level": 1, "tier": 1}) as Dictionary
		var w_lvl: int = maxi(1, int(w_state.get("level", 1)))
		var w_tier: int = clampi(int(w_state.get("tier", 1)), 1, MAX_EVOLVE_TIER)
		var tier_mult: float = 1.0 + 0.22 * float(w_tier - 1)
		b["weapon_dmg_flat"] = (float(w.get("base_dmg_bonus", 0.0)) + float(w.get("dmg_per_level", 2.0)) * float(w_lvl - 1)) * tier_mult
		b["weapon_fire_rate_mult"] = float(w.get("fire_rate_mult", 1.0)) * (1.0 + 0.05 * float(w_tier - 1))
		b["weapon_crit_bonus"] = float(w.get("crit_bonus", 0.0))
		b["weapon_element"] = str(w.get("element", "none"))
		b["weapon_special"] = str(w.get("special_id", "steady_aim"))
		b["weapon_tier"] = w_tier

	var wall: Dictionary = db.get_wall(gs.equipped_wall)
	if not wall.is_empty():
		b["wall_hp_mult"] = float(wall.get("hp_mult", 1.0))
		b["wall_armor"] = float(wall.get("armor_flat", 0.0))
		b["wall_reflect"] = float(wall.get("reflect_ratio", 0.0))
		b["wall_wave_shield"] = float(wall.get("wave_shield_ratio", 0.0))
		b["mana_regen_flat"] = float(b["mana_regen_flat"]) + float(wall.get("mana_regen_bonus", 0.0))

	for rid in gs.relics.keys():
		var entry: Dictionary = gs.relics[rid] as Dictionary
		var stars: int = int(entry.get("stars", 0))
		if stars <= 0:
			continue
		var r: Dictionary = db.get_relic(str(rid))
		if r.is_empty():
			continue
		var p_stat: String = str(r.get("passive_stat", ""))
		var p_val: float = float(r.get("passive_per_star", 0.0)) * float(stars)
		if p_stat == "wall_hp_pct":
			b["wall_hp_mult"] = float(b["wall_hp_mult"]) + p_val
		elif b.has(p_stat):
			b[p_stat] = float(b[p_stat]) + p_val

	for eq_rid in gs.equipped_relics:
		if eq_rid.is_empty() or not gs.relics.has(eq_rid):
			continue
		var stars: int = int((gs.relics[eq_rid] as Dictionary).get("stars", 0))
		if stars <= 0:
			continue
		var r: Dictionary = db.get_relic(eq_rid)
		var eff: String = str(r.get("active_effect", ""))
		var val: float = float(r.get("active_value", 0.0)) + float(r.get("active_per_star", 0.0)) * float(stars - 1)
		if b.has(eff):
			b[eff] = float(b[eff]) + val
	return b


static func roll_stage_loot(db: Node, stage_id: int, realm_id: String, is_boss: bool, is_mega_boss: bool, stars: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var mats: Dictionary = {}
	var essence_id: String = db.get_essence_for_realm(realm_id)
	var base_ess: int = 1 + (stage_id / 15) + (1 if stars >= 3 else 0)
	if is_mega_boss:
		base_ess += 6
	elif is_boss:
		base_ess += 3
	mats[essence_id] = base_ess

	if is_mega_boss:
		mats["evolve_rune"] = 2
		mats["chest_key"] = 2
	elif is_boss:
		mats["evolve_rune"] = 1
		mats["chest_key"] = 1
	elif r.randf() < 0.25:
		mats["evolve_rune"] = 1

	var relic_drops: Dictionary = {}
	var relic_chance: float = 1.0 if is_boss else 0.18
	if r.randf() <= relic_chance:
		var weights: Dictionary = {"common": 50, "rare": 35, "epic": 13, "legendary": 2}
		if is_mega_boss:
			weights = {"common": 0, "rare": 20, "epic": 50, "legendary": 30}
		elif is_boss:
			weights = {"common": 20, "rare": 45, "epic": 28, "legendary": 7}
		var picked: String = _pick_weighted_relic(db, weights, r)
		if not picked.is_empty():
			relic_drops[picked] = 2 if is_mega_boss else 1

	return {"materials": mats, "relic_shards": relic_drops}


static func open_chest(gs: Node, db: Node, chest_id: String, use_key: bool = false, rng: RandomNumberGenerator = null) -> Dictionary:
	var chest: Dictionary = db.get_chest(chest_id)
	if chest.is_empty():
		return {"ok": false, "reason": "unknown_chest"}
	var alt_mat: String = str(chest.get("alt_material", ""))
	var alt_amt: int = int(chest.get("alt_material_amount", 0))
	if use_key and not alt_mat.is_empty() and alt_amt > 0:
		if not gs.consume_material(alt_mat, alt_amt):
			return {"ok": false, "reason": "no_key"}
	else:
		if not gs.spend_currency(str(chest.get("cost_currency", "gold")), int(chest.get("cost_amount", 0))):
			return {"ok": false, "reason": "no_currency"}

	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var rewards: Array[Dictionary] = []
	var realms: Array[Dictionary] = db.get_all_realms()
	var ess_count: int = r.randi_range(int(chest.get("essence_min", 2)), int(chest.get("essence_max", 5)))
	var picked_realm: String = str(realms[r.randi_range(0, realms.size() - 1)].get("id", "forest")) if not realms.is_empty() else "forest"
	var ess_id: String = db.get_essence_for_realm(picked_realm)
	gs.add_material(ess_id, ess_count)
	rewards.append({"type": "material", "id": ess_id, "amount": ess_count})

	if r.randf() <= float(chest.get("rune_chance", 0.35)):
		var runes: int = 2 if chest_id == "legendary_chest" else 1
		gs.add_material("evolve_rune", runes)
		rewards.append({"type": "material", "id": "evolve_rune", "amount": runes})

	if r.randf() <= float(chest.get("relic_chance", 0.5)):
		var weights: Dictionary = chest.get("rarity_weights", {"common": 60, "rare": 30, "epic": 9, "legendary": 1}) as Dictionary
		var rid: String = _pick_weighted_relic(db, weights, r)
		if not rid.is_empty():
			var shards: int = 2 if chest_id == "legendary_chest" else 1
			gs.add_relic_shards(rid, shards)
			rewards.append({"type": "relic", "id": rid, "amount": shards})

	if r.randf() <= float(chest.get("bonus_gems_chance", 0.0)):
		var bonus_gems: int = r.randi_range(2, 5)
		gs.add_currencies(0, bonus_gems)
		rewards.append({"type": "gems", "id": "gems", "amount": bonus_gems})

	return {"ok": true, "rewards": rewards}


static func buy_market_item(gs: Node, db: Node, entry_id: String) -> bool:
	var item: Dictionary = db.get_market_item(entry_id)
	if item.is_empty():
		return false
	if not gs.spend_currency(str(item.get("cost_currency", "gold")), int(item.get("cost_amount", 0))):
		return false
	gs.add_material(str(item.get("material_id", "")), int(item.get("amount", 1)))
	return true


static func _pick_weighted_relic(db: Node, weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var all_relics: Array[Dictionary] = db.get_all_relics()
	var total: int = 0
	var pool: Array[Dictionary] = []
	for rel in all_relics:
		var w: int = int(weights.get(str(rel.get("rarity", "common")), 0))
		if w > 0:
			total += w
			pool.append({"id": str(rel["id"]), "w": w})
	if total <= 0 or pool.is_empty():
		return ""
	var roll: int = rng.randi_range(1, total)
	var acc: int = 0
	for p in pool:
		acc += int(p["w"])
		if roll <= acc:
			return str(p["id"])
	return str(pool[0]["id"])


static func _rarity_cost_mult(rarity: String) -> float:
	match rarity:
		"rare":
			return 1.25
		"epic":
			return 1.55
		"legendary":
			return 2.0
		_:
			return 1.0
