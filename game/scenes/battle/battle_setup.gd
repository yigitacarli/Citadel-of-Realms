class_name BattleSetup
extends RefCounted

const BattleHudScript = preload("res://scenes/battle/battle_hud.gd")
const BattleFeedbackScript = preload("res://scenes/battle/battle_feedback_layer.gd")
const RealmAtmosphereScript = preload("res://scenes/battle/realm_atmosphere.gd")
const BattleTipBannerScript = preload("res://scenes/battle/battle_tip_banner.gd")
const BattlePauseOverlayScript = preload("res://scenes/battle/battle_pause_overlay.gd")


static func initialize(battle: BattleScene) -> void:
	_setup_arena_and_castle(battle)
	_setup_hud_and_overlays(battle)
	_setup_fortress_defenses(battle)
	_setup_skills_and_spawner(battle)
	battle._display_hp = float(battle.castle.max_hp)
	battle.hp_bar.max_value = float(battle.castle.max_hp)
	battle.hp_bar.value = battle._display_hp
	battle.mana_bar.max_value = battle._max_mana
	battle.mana_bar.value = battle._display_mana
	battle._update_hp_text()
	battle._update_mana_text()
	battle._update_gold_text()


static func _setup_arena_and_castle(battle: BattleScene) -> void:
	var realm: Dictionary = DataDB.get_realm_for_stage(battle._stage_id)
	var realm_id: String = str(realm.get("id", "forest"))
	var realm_tint: Color = Color(str(realm.get("tint", "#ffffff")))
	battle.castle.configure_from_loadout(battle._loadout.get("wall", {}) as Dictionary, realm_id)
	battle.archer.position = battle.castle.get_mount_layout()["archer"] as Vector2
	battle.archer.configure_from_loadout(battle._loadout.get("bow", {}) as Dictionary)
	battle.archer.projectiles_container = battle.projectiles
	battle.archer.entities_container = battle.entities
	battle.archer.crit_landed.connect(battle._on_archer_crit_landed)

	var bg_node: Sprite2D = battle.get_node("Background/ForestBg") as Sprite2D
	var painted_bg_path: String = "res://assets/sprites/v3_forest_painted/bg_%s.png" % realm_id
	var realm_bg_path: String = "res://assets/sprites/realms/bg_%s.png" % realm_id
	if ResourceLoader.exists(painted_bg_path):
		bg_node.texture = load(painted_bg_path) as Texture2D
		bg_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg_node.modulate = Color.WHITE
	elif ResourceLoader.exists(realm_bg_path):
		bg_node.texture = load(realm_bg_path) as Texture2D
		bg_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg_node.modulate = Color.WHITE
	else:
		bg_node.modulate = realm_tint
	battle.castle.set_realm_tint(realm_tint)

	battle._atmosphere = RealmAtmosphereScript.new() as Node2D
	battle.add_child(battle._atmosphere)
	battle._atmosphere.call("setup", realm_id, battle.castle.wall_front_x)
	if not battle._is_endless and not battle._stage_def.is_empty():
		battle._atmosphere.call(
			"apply_cycle_atmosphere",
			int(battle._stage_def.get("cycle", 1)),
			str(battle._stage_def.get("cycle_name", "Gündüz")),
			battle._stage_def.get("atmosphere", {}) as Dictionary
		)


static func _setup_hud_and_overlays(battle: BattleScene) -> void:
	for legacy_path in ["HUD/TopBar", "HUD/BottomStatus", "HUD/SkillBar"]:
		var legacy: CanvasItem = battle.get_node_or_null(legacy_path) as CanvasItem
		if legacy != null:
			legacy.visible = false
	var hud_root: Node = battle.get_node("HUD")
	battle._battle_hud = BattleHudScript.new() as Control
	hud_root.add_child(battle._battle_hud)
	hud_root.move_child(battle._battle_hud, 0)
	battle._battle_hud.connect("menu_requested", func() -> void: battle.set_battle_paused(true))
	battle._battle_hud.connect("speed_toggled", func(mult: float) -> void: battle.set_battle_speed(mult))

	battle._feedback_layer = BattleFeedbackScript.new() as Control
	hud_root.add_child(battle._feedback_layer)
	hud_root.move_child(battle._feedback_layer, 0)

	battle._card_picker = WaveCardPicker.new()
	hud_root.add_child(battle._card_picker)
	battle._card_picker.card_selected.connect(battle._on_wave_card_selected)
	battle._card_picker.reroll_used.connect(func() -> void: battle._card_rerolls_left = maxi(0, battle._card_rerolls_left - 1))

	battle._tip_banner = BattleTipBannerScript.new() as CanvasLayer
	battle.add_child(battle._tip_banner)

	battle._pause_overlay = BattlePauseOverlayScript.new() as CanvasLayer
	battle._pause_overlay.resume_requested.connect(func() -> void: battle.set_battle_paused(false))
	battle._pause_overlay.restart_requested.connect(battle._on_restart_requested)
	battle._pause_overlay.settings_requested.connect(battle._on_pause_settings_requested)
	battle._pause_overlay.quit_confirmed.connect(battle._on_pause_quit_confirmed)
	battle.add_child(battle._pause_overlay)


static func _setup_fortress_defenses(battle: BattleScene) -> void:
	var layout: Dictionary = battle.castle.get_mount_layout()
	var turrets_cfg: Array = battle._loadout.get("turrets", []) as Array
	var slot_pos: Array[Vector2] = [layout["turret_top"] as Vector2, layout["turret_bottom"] as Vector2]
	for i in range(mini(turrets_cfg.size(), slot_pos.size())):
		if turrets_cfg[i] is Dictionary:
			var turret := WallTurret.new()
			turret.position = slot_pos[i]
			turret.configure(turrets_cfg[i] as Dictionary)
			turret.entities_container = battle.entities
			turret.projectiles_container = battle.projectiles
			battle.add_child(turret)
			battle._turrets.append(turret)
	var moat_cfg: Dictionary = battle._loadout.get("moat", {}) as Dictionary
	if bool(moat_cfg.get("enabled", false)):
		battle._moat = LavaMoat.new()
		battle._moat.set_center_x(float(layout.get("moat_x", 320.0)))
		battle._moat.configure(moat_cfg)
		battle._moat.entities_container = battle.entities
		battle.add_child(battle._moat)


static func _setup_skills_and_spawner(battle: BattleScene) -> void:
	battle._max_mana = float(battle._loadout.get("mana_max", 100.0))
	battle._mana_regen = float(battle._loadout.get("mana_regen", 6.0))
	battle._mana = battle._max_mana
	battle._display_mana = battle._mana

	battle._skill_controller = SkillController.new()
	battle.add_child(battle._skill_controller)
	battle._skill_controller.entities_container = battle.entities
	battle._skill_controller.projectiles_container = battle.projectiles
	var skill_btns: Array[Button] = battle._battle_hud.get("skill_buttons") if battle._battle_hud != null else [battle.lightning_btn, battle.fire_rain_btn, battle.frost_nova_btn]
	if skill_btns.size() >= 3:
		battle.lightning_btn = skill_btns[0]
		battle.fire_rain_btn = skill_btns[1]
		battle.frost_nova_btn = skill_btns[2]
	battle._skill_controller.setup(battle, skill_btns, battle._loadout.get("skills", []) as Array, float(battle._bonuses.get("combo_mult_bonus", 0.0)))
	battle._skill_controller.mana_spent.connect(battle._on_skill_mana_spent)
	battle._skill_controller.screen_shake_requested.connect(battle.trigger_shake)
	battle._skill_controller.aiming_changed.connect(battle._on_skill_aiming_changed)

	battle.castle.damaged.connect(battle._on_castle_damaged)
	battle.castle.destroyed.connect(battle._on_castle_destroyed)
	battle.wave_spawner.entities_container = battle.entities
	battle.wave_spawner.wall_front_x = battle.castle.wall_front_x
	battle.wave_spawner.wave_started.connect(battle._on_wave_started)
	battle.wave_spawner.wave_cleared.connect(battle._on_wave_cleared)
	battle.wave_spawner.wave_progress_changed.connect(battle._on_wave_progress_changed)
	battle.wave_spawner.enemy_spawned.connect(battle._on_enemy_spawned)
	battle.wave_spawner.boss_spawned.connect(func(n: String) -> void: battle.set_wave_text("BOSS: %s!" % n); battle.trigger_shake(14.0))
	battle.wave_spawner.siege_engine_destroyed.connect(battle._on_siege_engine_destroyed)
	battle.wave_spawner.all_waves_cleared.connect(battle._on_all_waves_cleared)
	battle.result_screen.restart_requested.connect(battle._on_restart_requested)
	battle.result_screen.next_stage_requested.connect(battle._on_next_stage_requested)
	battle.result_screen.stage_select_requested.connect(battle._on_stage_select_requested)
	battle.result_screen.fortress_hub_requested.connect(battle._on_fortress_hub_requested)
	battle.menu_btn.pressed.connect(battle._on_stage_select_requested)
