extends Node

func _ready() -> void:
	var original: Dictionary = GameState.to_save_dict()
	GameState.reset_all()
	var hub: Control = load("res://scenes/ui/fortress_hub.tscn").instantiate()
	add_child(hub)
	await get_tree().process_frame
	for tab in range(4):
		hub._select_tab(tab)
		await get_tree().process_frame
		assert(hub._body_host.get_child_count() > 0, "Empty hub tab %d" % tab)
	for cat in ["weapon", "turret", "wall", "moat", "skill"]:
		hub._select_tab(0)
		hub._on_armory_cat(cat)
		await get_tree().process_frame
		assert(hub._body_host.get_child_count() > 0 and hub._body_host.get_child(0).get_child_count() > 0, "Empty armory category " + cat)
	GameState.gold = 10000
	GameState.highest_unlocked_stage = 500
	assert(FortressActions.run("unlock_weapon", "storm_bow", -1))
	assert(FortressActions.run("equip_weapon", "storm_bow", -1))
	assert(GameState.equipped_weapon == "storm_bow")
	assert(FortressActions.run("research", "bow_damage", -1))
	assert(FortressActions.run("market", "pack_rune_1", -1))
	GameState.add_relic_shards("forest_heart", 1)
	assert(FortressActions.run("equip_relic", "forest_heart", 0))
	var result: Dictionary = InventoryService.open_chest(GameState, DataDB, "gold_chest")
	assert(bool(result.get("ok", false)))
	GameState.load_from_dict(original)
	print("FORTRESS_HUB_TEST_OK")
	get_tree().quit()
