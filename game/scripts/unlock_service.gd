class_name UnlockService
extends RefCounted

const STARTER_UPGRADES: Array[String] = ["bow_damage", "fire_rate", "wall_hp"]
const PRIMARY_UNLOCK_ORDER: Array[String] = [
	"cycle_2",
	"campaign_map",
	"shop_weapons",
	"shop_skills",
	"wave_cards",
	"moat_slot",
	"turret_bottom",
	"turret_top",
	"spell_slot_3",
	"spell_slot_2",
	"spell_slot_1",
	"upgrades_full",
	"shop_upgrades",
	"endless_mode",
]


static func get_max_cleared_stage(gs: Node) -> int:
	var best: int = maxi(0, int(gs.max_cleared_stage))
	for key in gs.stage_stars.keys():
		if int(gs.stage_stars[key]) > 0:
			best = maxi(best, int(str(key)))
	return best


static func is_unlocked(gs: Node, db: Node, unlock_id: String) -> bool:
	var entry: Dictionary = db.get_unlock(unlock_id)
	if entry.is_empty():
		return true
	return get_max_cleared_stage(gs) >= int(entry.get("after_stage", 0))


static func get_unlocked_spell_slots(gs: Node, db: Node) -> int:
	var slots: int = 0
	if is_unlocked(gs, db, "spell_slot_1"):
		slots = 1
	if is_unlocked(gs, db, "spell_slot_2"):
		slots = 2
	if is_unlocked(gs, db, "spell_slot_3"):
		slots = 3
	return slots


static func get_unlocked_turret_slots(gs: Node, db: Node) -> int:
	var slots: int = 0
	if is_unlocked(gs, db, "turret_top"):
		slots = 1
	if is_unlocked(gs, db, "turret_bottom"):
		slots = 2
	return slots


static func is_moat_unlocked(gs: Node, db: Node) -> bool:
	return is_unlocked(gs, db, "moat_slot")


static func is_category_unlocked(gs: Node, db: Node, category_id: String) -> bool:
	match category_id:
		"upgrade":
			return is_unlocked(gs, db, "shop_upgrades")
		"castle":
			return is_unlocked(gs, db, "turret_top")
		"skill":
			return is_unlocked(gs, db, "shop_skills")
		"weapon":
			return is_unlocked(gs, db, "shop_weapons")
	return true


static func get_unlocked_categories(gs: Node, db: Node) -> Array[String]:
	var out: Array[String] = []
	for cid in ["weapon", "skill", "castle", "upgrade"]:
		if is_category_unlocked(gs, db, cid):
			out.append(cid)
	if out.is_empty():
		out.append("upgrade")
	return out


static func is_upgrade_unlocked(gs: Node, db: Node, upgrade_id: String) -> bool:
	if upgrade_id in STARTER_UPGRADES:
		return true
	return is_unlocked(gs, db, "upgrades_full")


static func is_newly_unlocked_unseen(gs: Node, db: Node, unlock_id: String) -> bool:
	return is_unlocked(gs, db, unlock_id) and not gs.has_seen("unlock_seen_" + unlock_id)


static func mark_unlock_seen(gs: Node, unlock_id: String) -> void:
	gs.mark_seen("unlock_seen_" + unlock_id)


static func pick_primary_unlock_card(unlocked_entries: Array[Dictionary]) -> Dictionary:
	if unlocked_entries.is_empty():
		return {}
	for preferred_id in PRIMARY_UNLOCK_ORDER:
		for entry in unlocked_entries:
			if str(entry.get("id", "")) == preferred_id:
				return entry
	return unlocked_entries[0]


static func newly_unlocked(prev_cleared: int, new_cleared: int, db: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if new_cleared <= prev_cleared:
		return out
	for entry in db.get_all_unlocks():
		var req: int = int(entry.get("after_stage", 0))
		if req > prev_cleared and req <= new_cleared:
			out.append(entry)
	return out


static func apply_unlock_grants(gs: Node, _db: Node, unlocked_entries: Array[Dictionary]) -> void:
	for entry in unlocked_entries:
		var gid: String = str(entry.get("grant", ""))
		var gtype: String = str(entry.get("grant_type", ""))
		if gid.is_empty() or gtype.is_empty():
			continue
		ShopService.grant_item_if_missing(gs, gtype, gid)


static func next_hint(gs: Node, db: Node) -> Dictionary:
	var cleared: int = get_max_cleared_stage(gs)
	var best_stage: int = 999999
	var best_entry: Dictionary = {}
	for entry in db.get_all_unlocks():
		var req: int = int(entry.get("after_stage", 0))
		if req > cleared and req < best_stage:
			best_stage = req
			best_entry = entry
	return best_entry
