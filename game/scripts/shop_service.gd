class_name ShopService
extends RefCounted

const VALID_CATEGORIES: Array[String] = ["weapon", "turret", "skill", "moat"]


static func get_item_def(db: Node, category: String, item_id: String) -> Dictionary:
	match category:
		"weapon": return db.get_weapon(item_id)
		"turret": return db.get_turret(item_id)
		"skill": return db.get_skill(item_id)
		"moat": return db.get_moat(item_id)
		_: return {}


static func get_unlock_price(db: Node, category: String, item_id: String) -> Dictionary:
	var item: Dictionary = get_item_def(db, category, item_id)
	if item.is_empty():
		return {"currency": "gold", "amount": 0}
	return db.get_item_price(item)


static func get_owned_level(gs: Node, category: String, item_id: String) -> int:
	match category:
		"weapon":
			if not gs.owned_weapons.has(item_id):
				return 0
			var w_entry: Variant = gs.owned_weapons[item_id]
			return int((w_entry as Dictionary).get("level", 1)) if w_entry is Dictionary else int(w_entry)
		"turret":
			if not gs.owned_turrets.has(item_id):
				return 0
			var t_entry: Variant = gs.owned_turrets[item_id]
			return int((t_entry as Dictionary).get("level", 1)) if t_entry is Dictionary else int(t_entry)
		"skill":
			return int(gs.owned_skills.get(item_id, 0))
		"moat":
			return gs.get_moat_level(item_id)
		_:
			return 0


static func is_owned(gs: Node, category: String, item_id: String) -> bool:
	return get_owned_level(gs, category, item_id) > 0


static func get_visual_tier(item_def: Dictionary, level: int) -> int:
	var tier: int = 1
	for threshold in (item_def.get("visual_tiers", [10, 25, 50]) as Array):
		if level >= int(threshold):
			tier += 1
	return tier


static func get_item_upgrade_cost(db: Node, category: String, item_id: String, current_level: int) -> int:
	var item: Dictionary = get_item_def(db, category, item_id)
	if item.is_empty():
		return 0
	var rmult: float = _rarity_mult(str(item.get("rarity", "common")))
	var base: float = 50.0
	var step: float = 30.0
	match category:
		"skill":
			base = 65.0
			step = 42.0
		"turret":
			base = 55.0
			step = 34.0
		"moat":
			base = 55.0
			step = 32.0
	return maxi(25, int(round((base + float(current_level) * step) * rmult * pow(1.07, float(current_level / 5)))))


static func can_buy_item(gs: Node, db: Node, category: String, item_id: String) -> bool:
	if not (category in VALID_CATEGORIES) or is_owned(gs, category, item_id):
		return false
	var item: Dictionary = get_item_def(db, category, item_id)
	if item.is_empty():
		return false
	if gs.highest_unlocked_stage < int(item.get("unlock_stage", 1)):
		return false
	var price: Dictionary = db.get_item_price(item)
	return gs.can_afford(str(price["currency"]), int(price["amount"]))


static func buy_item(gs: Node, db: Node, category: String, item_id: String) -> bool:
	if not can_buy_item(gs, db, category, item_id):
		return false
	var price: Dictionary = get_unlock_price(db, category, item_id)
	if not gs.spend_currency(str(price["currency"]), int(price["amount"])):
		return false
	_set_owned_level(gs, category, item_id, 1)
	gs.inventory_changed.emit()
	return true


static func can_upgrade_item(gs: Node, db: Node, category: String, item_id: String) -> bool:
	var lvl: int = get_owned_level(gs, category, item_id)
	if lvl <= 0:
		return false
	var item: Dictionary = get_item_def(db, category, item_id)
	if item.is_empty() or lvl >= int(item.get("max_level", 100)):
		return false
	# GDD v2 rule: item upgrades ALWAYS cost gold (never gems)
	return gs.can_afford("gold", get_item_upgrade_cost(db, category, item_id, lvl))


static func upgrade_item(gs: Node, db: Node, category: String, item_id: String) -> bool:
	if not can_upgrade_item(gs, db, category, item_id):
		return false
	var lvl: int = get_owned_level(gs, category, item_id)
	var cost: int = get_item_upgrade_cost(db, category, item_id, lvl)
	if not gs.spend_currency("gold", cost):
		return false
	_set_owned_level(gs, category, item_id, lvl + 1)
	gs.inventory_changed.emit()
	return true


static func get_stat_upgrade_cost(gs: Node, db: Node, upgrade_id: String) -> int:
	var upg: Dictionary = db.get_upgrade(upgrade_id)
	if upg.is_empty():
		return 0
	return db.get_upgrade_cost(upg, gs.get_upgrade_level(upgrade_id))


static func can_buy_stat_upgrade(gs: Node, db: Node, upgrade_id: String) -> bool:
	var upg: Dictionary = db.get_upgrade(upgrade_id)
	if upg.is_empty():
		return false
	var lvl: int = gs.get_upgrade_level(upgrade_id)
	if lvl >= int(upg.get("max_level", 100)):
		return false
	# GDD v2 rule: all 8 core stat upgrades cost gold only
	return gs.can_afford("gold", db.get_upgrade_cost(upg, lvl))


static func buy_stat_upgrade(gs: Node, db: Node, upgrade_id: String) -> bool:
	if not can_buy_stat_upgrade(gs, db, upgrade_id):
		return false
	var upg: Dictionary = db.get_upgrade(upgrade_id)
	var lvl: int = gs.get_upgrade_level(upgrade_id)
	var cost: int = db.get_upgrade_cost(upg, lvl)
	if not gs.spend_currency("gold", cost):
		return false
	gs.set_upgrade_level(upgrade_id, lvl + 1)
	return true


static func grant_item_if_missing(gs: Node, category: String, item_id: String) -> bool:
	if is_owned(gs, category, item_id):
		return false
	_set_owned_level(gs, category, item_id, 1)
	gs.inventory_changed.emit()
	return true


static func _set_owned_level(gs: Node, category: String, item_id: String, level: int) -> void:
	var lvl: int = maxi(1, level)
	match category:
		"weapon":
			gs.owned_weapons[item_id] = {"level": lvl}
		"turret":
			gs.owned_turrets[item_id] = {"level": lvl}
		"skill":
			gs.owned_skills[item_id] = lvl
		"moat":
			gs.set_moat_level(item_id, lvl)


static func _rarity_mult(rarity: String) -> float:
	match rarity:
		"rare": return 1.2
		"epic": return 1.45
		"legendary": return 1.75
		_: return 1.0
