extends RefCounted
class_name FortressActions

static func run(action: String, id: String, slot: int) -> bool:
	match action:
		"unlock_weapon": return InventoryService.unlock_weapon(GameState, DataDB, id)
		"equip_weapon": return InventoryService.equip_weapon(GameState, DataDB, id)
		"level_weapon": return InventoryService.level_up_weapon(GameState, DataDB, id)
		"evolve_weapon": return InventoryService.evolve_weapon(GameState, DataDB, id)
		"unlock_turret": return InventoryService.unlock_turret(GameState, DataDB, id)
		"equip_turret": return InventoryService.equip_turret(GameState, slot, id)
		"level_turret": return InventoryService.level_up_turret(GameState, DataDB, id)
		"unlock_wall": return InventoryService.unlock_wall(GameState, DataDB, id)
		"equip_wall": return InventoryService.equip_wall(GameState, id)
		"unlock_moat": return InventoryService.unlock_moat(GameState, DataDB, id)
		"equip_moat": return InventoryService.equip_moat(GameState, id)
		"unlock_skill": return InventoryService.unlock_skill(GameState, DataDB, id)
		"equip_skill": return InventoryService.equip_skill(GameState, slot, id)
		"level_skill": return InventoryService.level_up_skill(GameState, DataDB, id)
		"equip_relic": return InventoryService.equip_relic(GameState, slot, id)
		"upgrade_relic": return InventoryService.upgrade_relic_star(GameState, id)
		"market": return InventoryService.buy_market_item(GameState, DataDB, id)
		"research":
			var entry: Dictionary = DataDB.get_upgrade(id)
			if entry.is_empty(): return false
			var level: int = GameState.get_upgrade_level(id)
			if level >= int(entry.get("max_level", 10)): return false
			if not GameState.spend_currency(str(entry.get("currency", "gold")), DataDB.get_upgrade_cost(entry, level)): return false
			GameState.set_upgrade_level(id, level + 1)
			return true
	return false
