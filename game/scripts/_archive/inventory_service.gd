class_name InventoryService
extends RefCounted
## Deprecated transitional facade delegating to ShopService & LoadoutService.
## Archived together with fortress_hub in R3.1.

const MAX_EVOLVE_TIER: int = 4
const MAX_RELIC_STARS: int = 0


static func get_weapon_level_cost(weapon: Dictionary, current_level: int) -> int:
	return ShopService.get_item_upgrade_cost(DataDB, "weapon", str(weapon.get("id", "")), current_level)


static func get_turret_level_cost(turret: Dictionary, current_level: int) -> int:
	return ShopService.get_item_upgrade_cost(DataDB, "turret", str(turret.get("id", "")), current_level)


static func get_weapon_evolve_req(_weapon: Dictionary, _current_tier: int) -> Dictionary:
	return {}


static func unlock_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	return ShopService.buy_item(gs, db, "weapon", weapon_id)


static func level_up_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	return ShopService.upgrade_item(gs, db, "weapon", weapon_id)


static func evolve_weapon(_gs: Node, _db: Node, _weapon_id: String) -> bool:
	return false


static func equip_weapon(gs: Node, db: Node, weapon_id: String) -> bool:
	return LoadoutService.equip_weapon(gs, db, weapon_id)


static func unlock_turret(gs: Node, db: Node, turret_id: String) -> bool:
	return ShopService.buy_item(gs, db, "turret", turret_id)


static func level_up_turret(gs: Node, db: Node, turret_id: String) -> bool:
	return ShopService.upgrade_item(gs, db, "turret", turret_id)


static func equip_turret(gs: Node, slot_idx: int, turret_id: String) -> bool:
	return LoadoutService.equip_turret(gs, slot_idx, turret_id)


static func unlock_wall(_gs: Node, _db: Node, _wall_id: String) -> bool:
	return false


static func equip_wall(_gs: Node, _wall_id: String) -> bool:
	return false


static func unlock_moat(gs: Node, db: Node, moat_id: String) -> bool:
	return ShopService.buy_item(gs, db, "moat", moat_id)


static func equip_moat(gs: Node, moat_id: String) -> bool:
	return LoadoutService.equip_moat(gs, moat_id)


static func unlock_skill(gs: Node, db: Node, skill_id: String) -> bool:
	return ShopService.buy_item(gs, db, "skill", skill_id)


static func level_up_skill(gs: Node, db: Node, skill_id: String) -> bool:
	return ShopService.upgrade_item(gs, db, "skill", skill_id)


static func equip_skill(gs: Node, slot_idx: int, skill_id: String) -> bool:
	return LoadoutService.equip_skill(gs, slot_idx, skill_id)


static func get_relic_shards_needed(_current_stars: int) -> int: return 0
static func upgrade_relic_star(_gs: Node, _relic_id: String) -> bool: return false
static func equip_relic(_gs: Node, _slot_idx: int, _relic_id: String) -> bool: return false
static func open_chest(_gs: Node, _db: Node, _chest_id: String, _use_key: bool = false, _rng: RandomNumberGenerator = null) -> Dictionary: return {"ok": false}
static func buy_market_item(_gs: Node, _db: Node, _entry_id: String) -> bool: return false


static func compute_battle_bonuses(gs: Node, db: Node) -> Dictionary:
	return LoadoutService.compute_battle_bonuses(gs, db)


static func roll_stage_loot(_db: Node, _stage_id: int, _realm_id: String, _is_boss: bool, _is_mega_boss: bool, _stars: int, _rng: RandomNumberGenerator = null) -> Dictionary:
	return {"materials": {}, "relic_shards": {}}
