class_name BattleScene
extends Node2D

const ENEMY_PROJ_SCENE: PackedScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
const EndlessWaveGen = preload("res://scripts/endless_wave_generator.gd")
const BattleHudScript = preload("res://scenes/battle/battle_hud.gd")
const RealmAtmosphereScript = preload("res://scenes/battle/realm_atmosphere.gd")
const BattleTipBannerScript = preload("res://scenes/battle/battle_tip_banner.gd")
const BattlePauseOverlayScript = preload("res://scenes/battle/battle_pause_overlay.gd")
const SettingsOverlayScript = preload("res://scenes/ui/settings_overlay.gd")

var _loadout: Dictionary = {}
var _bonuses: Dictionary = {}
var _display_hp: float = 200.0
var _mana: float = 100.0
var _max_mana: float = 100.0
var _mana_regen: float = 6.0
var _display_mana: float = 100.0
var _shake_strength: float = 0.0
var _shake_decay: float = 28.0
var _is_battle_over: bool = false
var _is_card_picking: bool = false
var _is_paused: bool = false
var enable_wave_cards: bool = true
var _gold_committed: bool = false
var _second_wind_used: bool = false
var _stage_id: int = 1
var _is_endless: bool = false
var _endless_waves_cleared: int = 0
var _gold_earned: int = 0
var _kills: int = 0
var _turrets: Array[WallTurret] = []
var _moat: LavaMoat = null
var _skill_controller: SkillController = null
var _card_picker: WaveCardPicker = null
var _battle_hud: Control = null
var _atmosphere: Node2D = null
var _tip_banner: CanvasLayer = null
var _pause_overlay: CanvasLayer = null
var _settings_overlay: CanvasLayer = null
var _stage_def: Dictionary = {}
var _active_boss: EnemyBase = null
var _active_boss_behavior: BossBehavior = null
var _siege_bonus_gems: int = 0

@onready var castle: Castle = $Castle
@onready var archer: Archer = $Archer
@onready var entities: Node2D = $Entities
@onready var projectiles: Node2D = $Projectiles
@onready var wave_spawner: WaveSpawner = $WaveSpawner
@onready var camera: Camera2D = $Camera2D
@onready var hp_bar: ProgressBar = $HUD/BottomStatus/VBox/HpRow/HpBar
@onready var hp_label: Label = $HUD/BottomStatus/VBox/HpRow/HpLabel
@onready var mana_bar: ProgressBar = $HUD/BottomStatus/VBox/ManaRow/ManaBar
@onready var mana_label: Label = $HUD/BottomStatus/VBox/ManaRow/ManaLabel
@onready var wave_label: Label = $HUD/TopBar/WaveLabel
@onready var wave_progress: ProgressBar = $HUD/TopBar/WaveProgressBar
@onready var menu_btn: Button = $HUD/TopBar/MenuButton
@onready var gold_label: Label = $HUD/TopBar/GoldLabel
@onready var lightning_btn: Button = $HUD/SkillBar/LightningButton
@onready var fire_rain_btn: Button = $HUD/SkillBar/FireRainButton
@onready var frost_nova_btn: Button = $HUD/SkillBar/FrostNovaButton
@onready var result_screen: ResultScreen = $HUD/ResultScreen


func _ready() -> void:
	_is_endless = GameState.is_endless_mode
	_stage_id = maxi(1, GameState.current_stage)
	_stage_def = DataDB.get_stage(_stage_id) if not _is_endless else {}
	_loadout = GameState.get_battle_loadout()
	_bonuses = _loadout.get("bonuses", {}) as Dictionary

	var realm: Dictionary = DataDB.get_realm_for_stage(_stage_id)
	var realm_id: String = str(realm.get("id", "forest"))
	var realm_tint: Color = Color(str(realm.get("tint", "#ffffff")))

	castle.configure_from_loadout(_loadout.get("wall", {}) as Dictionary, realm_id)
	var mount_layout: Dictionary = castle.get_mount_layout()
	archer.position = mount_layout["archer"] as Vector2
	archer.configure_from_loadout(_loadout.get("bow", {}) as Dictionary)
	archer.projectiles_container = projectiles
	archer.entities_container = entities
	archer.crit_landed.connect(_on_archer_crit_landed)

	var bg_node: Sprite2D = $Background/ForestBg
	var realm_bg_path: String = "res://assets/sprites/realms/bg_%s.png" % realm_id
	if ResourceLoader.exists(realm_bg_path):
		bg_node.texture = load(realm_bg_path) as Texture2D
		bg_node.modulate = Color.WHITE
	else:
		bg_node.modulate = realm_tint
	castle.set_realm_tint(realm_tint)

	_atmosphere = RealmAtmosphereScript.new() as Node2D
	add_child(_atmosphere)
	_atmosphere.call("setup", realm_id, castle.wall_front_x)
	if not _is_endless and not _stage_def.is_empty():
		_atmosphere.call(
			"apply_cycle_atmosphere",
			int(_stage_def.get("cycle", 1)),
			str(_stage_def.get("cycle_name", "Gündüz")),
			_stage_def.get("atmosphere", {}) as Dictionary
		)

	_setup_modern_hud()
	_setup_fortress_defenses()
	_max_mana = float(_loadout.get("mana_max", 100.0))
	_mana_regen = float(_loadout.get("mana_regen", 6.0))
	_mana = _max_mana
	_display_mana = _mana

	_skill_controller = SkillController.new()
	add_child(_skill_controller)
	_skill_controller.entities_container = entities
	_skill_controller.projectiles_container = projectiles
	var skill_btns: Array[Button] = _battle_hud.get("skill_buttons") if _battle_hud != null else [lightning_btn, fire_rain_btn, frost_nova_btn]
	if skill_btns.size() >= 3:
		lightning_btn = skill_btns[0]
		fire_rain_btn = skill_btns[1]
		frost_nova_btn = skill_btns[2]
	_skill_controller.setup(
		self,
		skill_btns,
		_loadout.get("skills", []) as Array,
		float(_bonuses.get("combo_mult_bonus", 0.0))
	)
	_skill_controller.mana_spent.connect(_on_skill_mana_spent)
	_skill_controller.screen_shake_requested.connect(trigger_shake)
	_skill_controller.aiming_changed.connect(_on_skill_aiming_changed)

	castle.damaged.connect(_on_castle_damaged)
	castle.destroyed.connect(_on_castle_destroyed)
	wave_spawner.entities_container = entities
	wave_spawner.wall_front_x = castle.wall_front_x
	wave_spawner.wave_started.connect(_on_wave_started)
	wave_spawner.wave_cleared.connect(_on_wave_cleared)
	wave_spawner.wave_progress_changed.connect(_on_wave_progress_changed)
	wave_spawner.enemy_spawned.connect(_on_enemy_spawned)
	wave_spawner.boss_spawned.connect(_on_boss_spawned)
	wave_spawner.siege_engine_destroyed.connect(_on_siege_engine_destroyed)
	wave_spawner.all_waves_cleared.connect(_on_all_waves_cleared)
	result_screen.restart_requested.connect(_on_restart_requested)
	result_screen.next_stage_requested.connect(_on_next_stage_requested)
	result_screen.stage_select_requested.connect(_on_stage_select_requested)
	result_screen.fortress_hub_requested.connect(_on_fortress_hub_requested)
	menu_btn.pressed.connect(_on_stage_select_requested)

	_card_picker = WaveCardPicker.new()
	$HUD.add_child(_card_picker)
	_card_picker.card_selected.connect(_on_wave_card_selected)

	_tip_banner = BattleTipBannerScript.new() as CanvasLayer
	add_child(_tip_banner)
	_pause_overlay = BattlePauseOverlayScript.new() as CanvasLayer
	_pause_overlay.resume_requested.connect(func() -> void: set_battle_paused(false))
	_pause_overlay.restart_requested.connect(_on_restart_requested)
	_pause_overlay.settings_requested.connect(_on_pause_settings_requested)
	_pause_overlay.quit_confirmed.connect(_on_pause_quit_confirmed)
	add_child(_pause_overlay)

	_display_hp = float(castle.max_hp)
	hp_bar.max_value = float(castle.max_hp)
	hp_bar.value = _display_hp
	mana_bar.max_value = _max_mana
	mana_bar.value = _display_mana
	_style_top_hud()
	_add_audio_toggle_button()
	_update_hp_text()
	_update_mana_text()
	_update_gold_text()
	AudioManager.play_music("music_battle", -15.0)
	if _is_endless:
		wave_spawner.start_endless()
	else:
		wave_spawner.start_stage(_stage_id)
	_show_initial_battle_tip()


func _exit_tree() -> void:
	if _is_paused and get_tree() != null:
		get_tree().paused = false
		_is_paused = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if not _is_battle_over and not _is_paused:
			set_battle_paused(true)


func is_battle_paused() -> bool:
	return _is_paused


func set_battle_paused(paused: bool) -> void:
	if paused and _is_battle_over:
		return
	_is_paused = paused
	if paused:
		if _skill_controller != null:
			_skill_controller.cancel_aim()
		if archer != null:
			archer.set_firing_enabled(false)
		if _pause_overlay != null:
			_pause_overlay.call("open", _gold_earned)
	else:
		if _pause_overlay != null:
			_pause_overlay.call("close")
		if archer != null and not _is_battle_over and not _is_card_picking:
			archer.set_firing_enabled(true)
	if get_tree() != null:
		get_tree().paused = paused


func _on_pause_settings_requested() -> void:
	if _settings_overlay == null:
		_settings_overlay = SettingsOverlayScript.new() as CanvasLayer
		add_child(_settings_overlay)
	_settings_overlay.call("open", false, false)


func _on_pause_quit_confirmed() -> void:
	if not _is_battle_over and _gold_earned > 0:
		_commit_session_currencies(_gold_earned, 0, false)
		SaveManager.save_game()
	_on_stage_select_requested()


func _on_wave_progress_changed(overall_ratio: float) -> void:
	if _battle_hud != null:
		_battle_hud.call("set_wave_progress", overall_ratio)
	if wave_progress != null:
		wave_progress.value = overall_ratio * 100.0


func _show_initial_battle_tip() -> void:
	if _tip_banner == null:
		return
	if not GameState.has_seen("tip_aim"):
		_tip_banner.call("try_show_tip", "tip_aim", GameState)
	elif (_loadout.get("skills", []) as Array).size() > 0 and not GameState.has_seen("tip_spell"):
		_tip_banner.call("try_show_tip", "tip_spell", GameState)


func _input(event: InputEvent) -> void:
	if _is_paused:
		return
	if _tip_banner != null and str(_tip_banner.get("active_tip_id")) == "tip_aim":
		var pressed_field: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
		if pressed_field:
			_tip_banner.call("dismiss")
			if (_loadout.get("skills", []) as Array).size() > 0 and not GameState.has_seen("tip_spell"):
				_tip_banner.call("try_show_tip", "tip_spell", GameState)
	if _skill_controller != null and _skill_controller.handle_input(event):
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE and not _is_battle_over and not _is_card_picking:
		set_battle_paused(true)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var target_hp: float = float(castle.current_hp)
	if not is_equal_approx(_display_hp, target_hp):
		_display_hp = move_toward(_display_hp, target_hp, maxf(60.0, absf(target_hp - _display_hp) * 6.0) * delta)
		hp_bar.value = _display_hp

	if not _is_battle_over and not _is_card_picking:
		_mana = minf(_max_mana, _mana + _mana_regen * delta)
		if _skill_controller != null:
			_skill_controller.tick(delta, _mana, false)
		if not _is_endless:
			var c_rules: Array = _stage_def.get("cycle_rules", []) as Array
			if not c_rules.is_empty():
				CycleRules.tick_battle_rules(entities, c_rules, delta)

	if not is_equal_approx(_display_mana, _mana):
		_display_mana = move_toward(_display_mana, _mana, maxf(40.0, absf(_mana - _display_mana) * 6.0) * delta)
		mana_bar.value = _display_mana
		_update_mana_text()

	if _shake_strength > 0.1:
		_shake_strength = maxf(0.0, _shake_strength - _shake_decay * delta)
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		camera.offset = Vector2.ZERO


func trigger_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func set_wave_text(text: String) -> void:
	if wave_label != null:
		wave_label.text = text
	if _battle_hud != null:
		_battle_hud.call("set_stage_title", text)


func _setup_modern_hud() -> void:
	for legacy_path in ["HUD/TopBar", "HUD/BottomStatus", "HUD/SkillBar"]:
		var legacy: CanvasItem = get_node_or_null(legacy_path) as CanvasItem
		if legacy != null:
			legacy.visible = false
	_battle_hud = BattleHudScript.new() as Control
	$HUD.add_child(_battle_hud)
	$HUD.move_child(_battle_hud, 0)
	_battle_hud.connect("menu_requested", func() -> void: set_battle_paused(true))


func _style_top_hud() -> void:
	for lbl in [gold_label, wave_label]:
		if lbl != null:
			lbl.add_theme_constant_override("outline_size", 4)
			lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
	if wave_progress != null:
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.07, 0.06, 0.06, 0.78)
		bg.border_color = Color(0.55, 0.44, 0.24, 0.85)
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(4)
		wave_progress.add_theme_stylebox_override("background", bg)


func _setup_fortress_defenses() -> void:
	var layout: Dictionary = castle.get_mount_layout()
	var turrets_cfg: Array = _loadout.get("turrets", []) as Array
	var slot_positions: Array[Vector2] = [layout["turret_top"] as Vector2, layout["turret_bottom"] as Vector2]
	for i in range(mini(turrets_cfg.size(), slot_positions.size())):
		if turrets_cfg[i] is Dictionary:
			var turret := WallTurret.new()
			turret.position = slot_positions[i]
			turret.configure(turrets_cfg[i] as Dictionary)
			turret.entities_container = entities
			turret.projectiles_container = projectiles
			add_child(turret)
			_turrets.append(turret)

	var moat_cfg: Dictionary = _loadout.get("moat", {}) as Dictionary
	if bool(moat_cfg.get("enabled", false)):
		_moat = LavaMoat.new()
		_moat.set_center_x(float(layout.get("moat_x", 320.0)))
		_moat.configure(moat_cfg)
		_moat.entities_container = entities
		add_child(_moat)


func _freeze_battle() -> void:
	_is_battle_over = true
	_is_card_picking = false
	if _card_picker != null and is_instance_valid(_card_picker):
		_card_picker.visible = false
	castle.battle_frozen = true
	archer.set_firing_enabled(false)
	wave_spawner.stop()
	if _skill_controller != null:
		_skill_controller.set_enabled(false)
		_skill_controller.sync_buttons(_mana, true)
	for t in _turrets:
		if is_instance_valid(t):
			t.freeze()
	if _moat != null and is_instance_valid(_moat):
		_moat.active = false
	for child in entities.get_children():
		if child is EnemyBase:
			(child as EnemyBase).battle_frozen = true
	for child in projectiles.get_children():
		if child is Arrow:
			(child as Arrow).frozen = true
		elif child is EnemyProjectile:
			(child as EnemyProjectile).frozen = true
		child.set_physics_process(false)
		child.set_process(false)


func _update_hp_text() -> void:
	hp_label.text = "Kale Canı: %d / %d" % [castle.current_hp, castle.max_hp]
	if _battle_hud != null:
		_battle_hud.call("set_hp_values", float(castle.current_hp), float(castle.max_hp))


func _update_mana_text() -> void:
	mana_label.text = "Mana: %d / %d" % [int(floor(_mana)), int(round(_max_mana))]
	if _battle_hud != null:
		_battle_hud.call("set_mana_values", _mana, _max_mana)


func get_displayed_gold() -> int:
	return GameState.gold if _gold_committed else (GameState.gold + _gold_earned)


func _update_gold_text() -> void:
	var shown_gold: int = get_displayed_gold()
	gold_label.text = "Altın: %d  •  Elmas: %d" % [shown_gold, GameState.gems]
	if _battle_hud != null:
		_battle_hud.call("set_currencies", shown_gold, GameState.gems)


func _commit_session_currencies(total_gold: int, total_gems: int, is_stage_victory: bool = false, stars: int = 0) -> int:
	if _gold_committed:
		return 0
	var gold_before: int = GameState.gold
	var safe_gold: int = maxi(0, total_gold)
	var safe_gems: int = maxi(0, total_gems)
	if is_stage_victory:
		GameState.record_stage_victory(_stage_id, stars, safe_gold, safe_gems)
	elif safe_gold > 0 or safe_gems > 0:
		GameState.add_currencies(safe_gold, safe_gems)
	_gold_committed = true
	_update_gold_text()
	return GameState.gold - gold_before


func _compute_stars() -> int:
	var ratio: float = castle.get_hp_ratio()
	if ratio >= 0.8:
		return 3
	if ratio >= 0.4:
		return 2
	return 1


func _on_archer_crit_landed() -> void:
	if _is_battle_over:
		return
	AudioManager.play_sfx("crit_hit", -5.0, 0.06)
	var restore: float = float(_bonuses.get("crit_mana_restore", 0.0))
	if archer.weapon_special == "crit_siphon":
		restore += 3.0
	if restore > 0.0:
		_mana = minf(_max_mana, _mana + restore)


func _on_skill_mana_spent(amount: float) -> void:
	if _is_battle_over:
		return
	_mana = maxf(0.0, _mana - amount)
	GameState.record_stat("spells_cast", 1)
	_update_mana_text()


func _on_skill_aiming_changed(is_aiming: bool) -> void:
	if is_aiming and _tip_banner != null and str(_tip_banner.get("active_tip_id")) == "tip_spell":
		_tip_banner.call("dismiss")
	if not _is_battle_over:
		archer.set_firing_enabled(not is_aiming)


func _on_castle_damaged(_current_hp: int, _max_hp: int, is_heavy: bool) -> void:
	if _is_battle_over:
		return
	_update_hp_text()
	AudioManager.play_sfx("wall_hit", -2.0 if is_heavy else -5.0, 0.08)
	VfxHelper.spawn_wall_impact(projectiles, Vector2(castle.wall_front_x, randf_range(260.0, 820.0)), is_heavy)
	trigger_shake(14.0 if is_heavy else 6.0)


func _on_castle_destroyed() -> void:
	if _is_battle_over:
		return
	var sw_pct: float = float(_bonuses.get("second_wind_pct", 0.0))
	if sw_pct > 0.0 and not _second_wind_used:
		_second_wind_used = true
		castle.current_hp = maxi(1, int(round(float(castle.max_hp) * sw_pct)))
		_update_hp_text()
		trigger_shake(12.0)
		return
	_freeze_battle()
	_update_hp_text()
	AudioManager.play_sfx("defeat", -2.0, 0.0)
	if _is_endless:
		var is_new_best: bool = GameState.record_endless_run(_endless_waves_cleared, _kills, _gold_earned)
		var rewards: Dictionary = EndlessWaveGen.compute_endless_rewards(_endless_waves_cleared, _kills)
		var total_gold: int = _gold_earned + int(rewards.get("gold", 0))
		var bonus_gems: int = int(rewards.get("gems", 0))
		var loot: Dictionary = {"materials": rewards.get("materials", {}), "relic_shards": {}}
		var saved_gold_delta: int = _commit_session_currencies(total_gold, bonus_gems, false)
		GameState.apply_loot_bundle(loot)
		SaveManager.save_game()
		_update_gold_text()
		var record_tag: String = "  ★ YENİ REKOR!" if is_new_best else ""
		set_wave_text("Sonsuz Mod Bitti • Dalga %d%s" % [_endless_waves_cleared, record_tag])
		result_screen.show_result(_endless_waves_cleared >= 5, mini(3, _endless_waves_cleared / 5), _kills, saved_gold_delta, false, bonus_gems, loot)
		return
	set_wave_text("Yenilgi — Kale Yıkıldı!")
	var defeat_saved_gold: int = _commit_session_currencies(_gold_earned, 0, false)
	if defeat_saved_gold > 0:
		SaveManager.save_game()
	result_screen.show_result(false, 0, _kills, defeat_saved_gold)


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	castle.refresh_wave_shield()
	if wave_index > 1:
		var heal_pct: float = float(_bonuses.get("wave_heal_pct", 0.0))
		if heal_pct > 0.0:
			castle.heal(maxi(1, int(round(float(castle.max_hp) * heal_pct))))
			_update_hp_text()
	if _is_endless:
		var shown_best: int = maxi(GameState.endless_best_wave, _endless_waves_cleared)
		var ratio_e: float = float((wave_index - 1) % 5) / 5.0
		set_wave_text("SONSUZ MOD • DALGA %d" % wave_index)
		if _battle_hud != null:
			_battle_hud.call("set_stage_title", "SONSUZ MOD • DALGA %d" % wave_index, "Rekor: Dalga %d" % shown_best)
			_battle_hud.call("set_wave_progress", ratio_e)
		if wave_progress != null:
			wave_progress.value = ratio_e * 100.0
	else:
		var ratio_s: float = float(wave_index - 1) / float(maxi(1, total_waves))
		var cycle_n: int = int(_stage_def.get("cycle", 1))
		var cycle_tag: String = ("DÖNGÜ %d (%s) • " % [cycle_n, str(_stage_def.get("cycle_name", ""))]) if cycle_n > 1 else ""
		var title_s: String = "%sBÖLÜM %d" % [cycle_tag, _stage_id]
		set_wave_text(title_s)
		if _battle_hud != null:
			_battle_hud.call("set_stage_title", title_s, "Dalga %d / %d" % [wave_index, total_waves])
			_battle_hud.call("set_wave_progress", ratio_s)
		if wave_progress != null and total_waves > 0:
			wave_progress.value = ratio_s * 100.0


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	enemy.attacked_wall.connect(castle.take_damage)
	enemy.fired_projectile.connect(_on_enemy_fired_projectile)
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.died.connect(_on_enemy_died)
	if enemy.enemy_id.begins_with("boss_"):
		var bdata: Dictionary = DataDB.get_enemy(enemy.enemy_id)
		var bname: String = str(bdata.get("name", "BOSS"))
		var bcfg: Dictionary = DataDB.get_boss(enemy.enemy_id)
		var rules: Array = _stage_def.get("cycle_rules", []) as Array
		var allow_p2: bool = bool(_stage_def.get("is_big_boss", false)) or bool(_stage_def.get("is_siege", false)) or ("boss_phase2_all" in rules)
		var bb := BossBehavior.new()
		enemy.add_child(bb)
		bb.attach(enemy, bname, bcfg, allow_p2)
		bb.charge_started.connect(_on_boss_charge_started)
		bb.charge_interrupted.connect(_on_boss_charge_interrupted)
		bb.slam_unleashed.connect(_on_boss_slam_unleashed)
		bb.adds_requested.connect(wave_spawner.spawn_boss_adds)
		bb.phase2_entered.connect(_on_boss_phase2_entered)
		_active_boss = enemy
		_active_boss_behavior = bb
		_sync_boss_hud()


func _sync_boss_hud() -> void:
	if _battle_hud == null:
		return
	if _active_boss == null or not is_instance_valid(_active_boss) or _active_boss.state == EnemyBase.State.DEAD:
		_battle_hud.call("hide_boss_bar")
		return
	var bname: String = _active_boss_behavior.boss_name if _active_boss_behavior != null else "BOSS"
	var p: int = _active_boss_behavior.phase if _active_boss_behavior != null else 1
	var ch: bool = _active_boss_behavior.is_charging if _active_boss_behavior != null else false
	_battle_hud.call("set_boss_bar", bname, _active_boss.current_hp, _active_boss.max_hp, p, ch)


func _on_boss_phase2_entered(boss_name: String) -> void:
	if _is_battle_over:
		return
	set_wave_text("🔥 %s — AŞAMA 2!" % boss_name)
	AudioManager.play_sfx("boss_warn", -1.0, 0.03)
	trigger_shake(16.0)
	_sync_boss_hud()


func _on_siege_engine_destroyed(enemy: EnemyBase) -> void:
	if _is_battle_over:
		return
	_siege_bonus_gems += 2
	if enemy != null:
		VfxHelper.spawn_damage_number(projectiles, enemy.global_position + Vector2(0.0, -120.0), 0, true, "💎 +2 MANCINIK!")


func _on_boss_charge_started(boss_name: String) -> void:
	if not _is_battle_over:
		set_wave_text("⚠ %s SALDIRI HAZIRLIĞI — BÜYÜ İLE KES!" % boss_name)
		AudioManager.play_sfx("boss_warn", -2.0, 0.03)
		trigger_shake(8.0)
		_sync_boss_hud()


func _on_boss_charge_interrupted(world_pos: Vector2) -> void:
	if _is_battle_over:
		return
	set_wave_text("KESİLDİ! Boss zırhı kırıldı!")
	AudioManager.play_sfx("boss_interrupt", -2.0, 0.04)
	VfxHelper.spawn_damage_number(projectiles, world_pos + Vector2(0.0, -140.0), 0, true, "KESİLDİ!")
	trigger_shake(10.0)
	_sync_boss_hud()


func _on_boss_slam_unleashed(damage: int, world_pos: Vector2) -> void:
	if _is_battle_over:
		return
	VfxHelper.spawn_skill_vfx(projectiles, world_pos, 180.0, "earth_quake")
	AudioManager.play_sfx("earth_quake", -2.0, 0.05)
	castle.take_damage(damage, true)
	trigger_shake(18.0)
	_sync_boss_hud()


func _add_audio_toggle_button() -> void:
	var top_bar: HBoxContainer = get_node_or_null("HUD/TopBar") as HBoxContainer
	if top_bar == null:
		return
	var btn := Button.new()
	btn.name = "AudioToggleButton"
	btn.text = "Ses: Açık" if AudioManager.sfx_enabled else "Ses: Kapalı"
	btn.custom_minimum_size = Vector2(138, 48)
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(func() -> void:
		var next_state: bool = not AudioManager.sfx_enabled
		AudioManager.set_audio_enabled(next_state)
		btn.text = "Ses: Açık" if next_state else "Ses: Kapalı"
		if next_state:
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
	)
	top_bar.add_child(btn)
	top_bar.move_child(btn, 1)


func _on_wave_cleared(completed_wave: int, total_waves: int) -> void:
	if _is_endless:
		_endless_waves_cleared = maxi(_endless_waves_cleared, completed_wave)
		if completed_wave % 2 != 0:
			return
	elif not UnlockService.is_unlocked(GameState, DataDB, "wave_cards"):
		return
	if _is_battle_over or not enable_wave_cards or _card_picker == null:
		return
	var pool: Array[Dictionary] = DataDB.get_all_wave_cards()
	if pool.is_empty():
		return
	_is_card_picking = true
	wave_spawner.set_intermission_paused(true)
	archer.set_firing_enabled(false)
	if _skill_controller != null:
		_skill_controller.set_enabled(false)
	for child in projectiles.get_children():
		if child is Arrow:
			(child as Arrow).frozen = true
		child.set_physics_process(false)
	_card_picker.show_choices(completed_wave, total_waves, pool)
	if _tip_banner != null:
		_tip_banner.call("try_show_tip", "tip_cards", GameState)


func _on_wave_card_selected(card: Dictionary) -> void:
	if _tip_banner != null and str(_tip_banner.get("active_tip_id")) == "tip_cards":
		_tip_banner.call("dismiss")
	_apply_wave_card(card)
	_is_card_picking = false
	if not _is_battle_over:
		wave_spawner.set_intermission_paused(false)
		archer.set_firing_enabled(true)
		if _skill_controller != null:
			_skill_controller.set_enabled(true)
		for child in projectiles.get_children():
			if child is Arrow:
				(child as Arrow).frozen = false
			child.set_physics_process(true)


func _apply_wave_card(card: Dictionary) -> void:
	var eff: String = str(card.get("effect", ""))
	var val: float = float(card.get("value", 0.0))
	match eff:
		"fire_rate_pct":
			archer.fire_interval = maxf(0.055, archer.fire_interval / (1.0 + val))
		"bow_dmg_pct":
			archer.arrow_damage = maxi(1, int(round(float(archer.arrow_damage) * (1.0 + val))))
		"armor_pierce":
			archer.armor_pierce = clampf(archer.armor_pierce + val, 0.0, 0.95)
		"crit_chance":
			archer.crit_chance = clampf(archer.crit_chance + val, 0.0, 0.95)
		"mana_surge":
			_mana_regen *= (1.0 + val)
			_mana = minf(_max_mana, _mana + 40.0)
			_update_mana_text()
		"heal_wall_pct":
			castle.heal(maxi(1, int(round(float(castle.max_hp) * val))))
			_update_hp_text()
		"turret_speed_pct":
			for t in _turrets:
				if is_instance_valid(t):
					t.fire_interval = maxf(0.18, t.fire_interval / (1.0 + val))
		"storm_infuse":
			archer.arrow_knockback *= (1.0 + val)
			if archer.weapon_element == "none":
				archer.weapon_element = "wind"


func _on_enemy_damaged(world_pos: Vector2, amount: int, is_crit: bool) -> void:
	if _is_battle_over:
		return
	VfxHelper.spawn_damage_number(projectiles, world_pos, amount, is_crit)
	VfxHelper.spawn_hit_sparks(projectiles, world_pos + Vector2(0.0, 26.0))
	AudioManager.play_sfx("hit", -8.0, 0.12)
	if _active_boss != null:
		_sync_boss_hud()


func _on_enemy_fired_projectile(start_pos: Vector2, damage: int, is_heavy: bool) -> void:
	if _is_battle_over:
		return
	var proj: EnemyProjectile = ENEMY_PROJ_SCENE.instantiate() as EnemyProjectile
	projectiles.add_child(proj)
	proj.setup(start_pos, castle.wall_front_x, damage, is_heavy)
	proj.hit_wall.connect(castle.take_damage)


func _on_boss_spawned(boss_name: String) -> void:
	set_wave_text("BOSS: %s!" % boss_name)
	trigger_shake(14.0)


func _on_enemy_died(enemy: EnemyBase, gold: int) -> void:
	if _is_battle_over:
		return
	_kills += 1
	GameState.record_stat("total_kills", 1)
	var was_boss: bool = enemy != null and enemy.enemy_id.begins_with("boss_")
	if was_boss:
		GameState.record_stat("bosses_killed", 1)
		if enemy == _active_boss:
			_active_boss = null
			_active_boss_behavior = null
			_sync_boss_hud()
	if enemy != null:
		VfxHelper.spawn_death_burst(projectiles, enemy.global_position, was_boss)
	_gold_earned += maxi(1, int(round(float(gold) * GameState.get_bonus_gold_mult())))
	var heal_kill: float = float(_bonuses.get("kill_heal_wall", 0.0))
	if heal_kill > 0.0:
		castle.heal(maxi(1, int(round(heal_kill))))
		_update_hp_text()
	_update_gold_text()


func _on_all_waves_cleared() -> void:
	if _is_battle_over:
		return
	_freeze_battle()
	var stars: int = _compute_stars()
	var reward: Dictionary = RewardService.compute_stage_reward(GameState, DataDB, _stage_id, stars, _gold_earned, true)
	var total_gold: int = int(reward.get("gold", _gold_earned))
	var bonus_gems: int = int(reward.get("gems", 0)) + _siege_bonus_gems
	var trophy_id: String = str(reward.get("trophy_id", ""))
	_gold_earned = total_gold

	var prev_cleared: int = UnlockService.get_max_cleared_stage(GameState)
	var saved_gold_delta: int = _commit_session_currencies(total_gold, bonus_gems, true, stars)
	if not trophy_id.is_empty():
		GameState.grant_trophy(trophy_id)
	var unlocked: Array[Dictionary] = UnlockService.newly_unlocked(prev_cleared, UnlockService.get_max_cleared_stage(GameState), DataDB)
	UnlockService.apply_unlock_grants(GameState, DataDB, unlocked)
	var primary_unlock: Dictionary = UnlockService.pick_primary_unlock_card(unlocked)
	SaveManager.save_game()
	_update_gold_text()
	if wave_progress != null:
		wave_progress.value = 100.0
	if _battle_hud != null:
		_battle_hud.call("set_wave_progress", 1.0)
	AudioManager.play_sfx("victory", -2.0, 0.0)
	set_wave_text("Zafer! Bölüm %d Tamamlandı" % _stage_id)
	result_screen.show_result(true, stars, _kills, saved_gold_delta, true, bonus_gems, {"trophy_id": trophy_id, "unlock": primary_unlock})


func _on_restart_requested() -> void:
	set_battle_paused(false)
	get_tree().reload_current_scene()


func _on_next_stage_requested() -> void:
	set_battle_paused(false)
	GameState.current_stage = _stage_id + 1
	SaveManager.save_game()
	get_tree().reload_current_scene()


func _on_stage_select_requested() -> void:
	set_battle_paused(false)
	GameState.is_endless_mode = false
	var target: String = "res://scenes/ui/campaign_map.tscn" if UnlockService.is_unlocked(GameState, DataDB, "campaign_map") else "res://scenes/ui/main_menu.tscn"
	get_tree().change_scene_to_file(target)


func _on_fortress_hub_requested() -> void:
	set_battle_paused(false)
	GameState.is_endless_mode = false
	get_tree().change_scene_to_file("res://scenes/ui/shop_screen.tscn")
