class_name BattleScene
extends Node2D

const ENEMY_PROJ_SCENE: PackedScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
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
var _feedback_layer: Control = null
var _atmosphere: Node2D = null
var _battle_speed: float = 1.0
var _kill_streak: int = 0
var _best_kill_streak: int = 0
var _streak_timer: float = 0.0
var _active_cards: Array[Dictionary] = []
var _card_rerolls_left: int = 1
var _vampiric_wall_pct: float = 0.0
var _session_gold_bonus: float = 0.0
var _tip_banner: CanvasLayer = null
var _pause_overlay: CanvasLayer = null
var _settings_overlay: CanvasLayer = null
var _stage_def: Dictionary = {}
var _active_boss: EnemyBase = null
var _active_boss_behavior: BossBehavior = null
var _siege_bonus_gems: int = 0
var _defeat_stats: Dictionary = {"boss_hits": 0, "flyer_hits": 0, "ranged_hits": 0, "spells_cast": 0}
var _damage_stats: Dictionary = {"bow": 0, "turret": 0, "spell": 0, "moat": 0}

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
	BattleSetup.initialize(self)
	AudioManager.play_music("music_battle", -15.0)
	if _is_endless:
		wave_spawner.start_endless()
	else:
		wave_spawner.start_stage(_stage_id)
	BattleFlow.show_initial_tip(self)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _is_paused and get_tree() != null:
		get_tree().paused = false
		_is_paused = false


func set_battle_speed(mult: float) -> void:
	BattleFlow.set_battle_speed(self, mult)


func toggle_battle_speed() -> void:
	set_battle_speed(1.0 if _battle_speed >= 1.5 else 2.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if not _is_battle_over and not _is_paused:
			set_battle_paused(true)


func is_battle_paused() -> bool:
	return _is_paused


func set_battle_paused(paused: bool) -> void:
	BattleFlow.set_battle_paused(self, paused)


func _input(event: InputEvent) -> void:
	if _is_paused:
		return
	BattleFlow.handle_tip_input(self, event)
	if _skill_controller != null and _skill_controller.handle_input(event):
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE and not _is_battle_over and not _is_card_picking:
		set_battle_paused(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_F and not _is_battle_over and not _is_card_picking:
		toggle_battle_speed()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var target_hp: float = float(castle.current_hp)
	if not is_equal_approx(_display_hp, target_hp):
		_display_hp = move_toward(_display_hp, target_hp, maxf(60.0, absf(target_hp - _display_hp) * 6.0) * delta)
		hp_bar.value = _display_hp
	if not _is_battle_over and not _is_card_picking:
		var mana_mult: float = BattleFlow.tick_kill_streak(self, delta)
		_mana = minf(_max_mana, _mana + _mana_regen * mana_mult * delta)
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
		camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
	else:
		camera.offset = Vector2.ZERO


func trigger_shake(strength: float) -> void:
	if not GameState.is_screen_shake_enabled():
		return
	_shake_strength = maxf(_shake_strength, strength)


func set_wave_text(text: String) -> void:
	if wave_label != null:
		wave_label.text = text
	if _battle_hud != null:
		_battle_hud.call("set_stage_title", text)


func get_displayed_gold() -> int:
	return GameState.gold if _gold_committed else (GameState.gold + _gold_earned)


func _update_hp_text() -> void:
	hp_label.text = "Kale Canı: %d / %d" % [castle.current_hp, castle.max_hp]
	if _battle_hud != null:
		_battle_hud.call("set_hp_values", float(castle.current_hp), float(castle.max_hp))
	if _feedback_layer != null:
		_feedback_layer.call("set_wall_hp_ratio", castle.get_hp_ratio())


func _update_mana_text() -> void:
	mana_label.text = "Mana: %d / %d" % [int(floor(_mana)), int(round(_max_mana))]
	if _battle_hud != null:
		_battle_hud.call("set_mana_values", _mana, _max_mana)


func _update_gold_text() -> void:
	var shown: int = get_displayed_gold()
	gold_label.text = "Altın: %d  •  Elmas: %d" % [shown, GameState.gems]
	if _battle_hud != null:
		_battle_hud.call("set_currencies", shown, GameState.gems)


func _on_wave_progress_changed(ratio: float) -> void:
	if _battle_hud != null:
		_battle_hud.call("set_wave_progress", ratio)
	if wave_progress != null:
		wave_progress.value = ratio * 100.0


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	BattleFlow.on_wave_started(self, wave_index, total_waves)


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	enemy.attacked_wall.connect(_on_enemy_attacked_wall)
	enemy.fired_projectile.connect(_on_enemy_fired_projectile)
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.damage_attributed.connect(_on_enemy_damage_attributed)
	enemy.died.connect(_on_enemy_died)
	BattleFlow.attach_boss_if_needed(self, enemy)


func _on_enemy_damage_attributed(source: String, amount: int) -> void:
	if _is_battle_over or amount <= 0:
		return
	if _damage_stats.has(source):
		_damage_stats[source] = int(_damage_stats[source]) + amount


func _on_enemy_attacked_wall(amount: int, is_heavy: bool, attacker: EnemyBase = null) -> void:
	if attacker != null and is_instance_valid(attacker):
		if attacker.enemy_id.begins_with("boss_"):
			_defeat_stats["boss_hits"] = int(_defeat_stats["boss_hits"]) + 1
		elif attacker.flying:
			_defeat_stats["flyer_hits"] = int(_defeat_stats["flyer_hits"]) + 1
	castle.take_damage(amount, is_heavy, attacker)


func _on_enemy_fired_projectile(start_pos: Vector2, damage: int, is_heavy: bool) -> void:
	if _is_battle_over:
		return
	var proj: EnemyProjectile = ENEMY_PROJ_SCENE.instantiate() as EnemyProjectile
	projectiles.add_child(proj)
	proj.setup(start_pos, castle.wall_front_x, damage, is_heavy)
	if is_heavy:
		AudioManager.play_sfx("catapult_launch", -4.0, 0.07)
	proj.hit_wall.connect(func(d: int, h: bool) -> void:
		_defeat_stats["ranged_hits"] = int(_defeat_stats["ranged_hits"]) + 1
		castle.take_damage(d, h)
	)


func _on_enemy_damaged(world_pos: Vector2, amount: int, is_crit: bool) -> void:
	if _is_battle_over:
		return
	VfxHelper.spawn_damage_number(projectiles, world_pos, amount, is_crit)
	VfxHelper.spawn_hit_sparks(projectiles, world_pos + Vector2(0.0, 26.0))
	AudioManager.play_sfx("hit", -8.0, 0.12)
	if _active_boss != null:
		BattleFlow.sync_boss_hud(self)


func _on_enemy_died(enemy: EnemyBase, gold: int) -> void:
	BattleFlow.on_enemy_died(self, enemy, gold)


func _on_siege_engine_destroyed(enemy: EnemyBase) -> void:
	if _is_battle_over:
		return
	var reward_kind: String = str(enemy.get_meta("siege_reward", "gems")) if enemy != null else "gems"
	if bool(_stage_def.get("is_siege", false)) or reward_kind == "gems":
		_siege_bonus_gems += 2
		if enemy != null:
			VfxHelper.spawn_damage_number(projectiles, enemy.global_position + Vector2(0.0, -120.0), 0, true, "💎 +2 MANCINIK!")
	else:
		var stage_gold: float = float((_stage_def.get("reward", {}) as Dictionary).get("gold", 120))
		var bonus: int = maxi(80, int(round(stage_gold * 0.25)))
		_gold_earned += bonus
		_update_gold_text()
		if enemy != null:
			VfxHelper.spawn_damage_number(projectiles, enemy.global_position + Vector2(0.0, -120.0), bonus, true, "⚙ +%d ALTIN!" % bonus)


func _on_archer_crit_landed() -> void:
	if _is_battle_over:
		return
	AudioManager.play_sfx("crit_hit", -5.0, 0.06)
	var restore: float = float(_bonuses.get("crit_mana_restore", 0.0)) + (3.0 if archer.weapon_special == "crit_siphon" else 0.0)
	if restore > 0.0:
		_mana = minf(_max_mana, _mana + restore)


func _on_skill_mana_spent(amount: float) -> void:
	if _is_battle_over:
		return
	_mana = maxf(0.0, _mana - amount)
	_defeat_stats["spells_cast"] = int(_defeat_stats["spells_cast"]) + 1
	GameState.record_stat("spells_cast", 1)
	_update_mana_text()


func _on_skill_aiming_changed(is_aiming: bool) -> void:
	if is_aiming and _tip_banner != null and str(_tip_banner.get("active_tip_id")) == "tip_spell":
		_tip_banner.call("dismiss")
	if not _is_battle_over:
		archer.set_firing_enabled(not is_aiming)


func _on_castle_damaged(_cur: int, _max: int, is_heavy: bool) -> void:
	if _is_battle_over:
		return
	_update_hp_text()
	AudioManager.play_sfx("wall_hit", -2.0 if is_heavy else -5.0, 0.08)
	VfxHelper.spawn_wall_impact(projectiles, Vector2(castle.wall_front_x, randf_range(260.0, 820.0)), is_heavy)
	trigger_shake(14.0 if is_heavy else 6.0)


func _freeze_battle() -> void: BattleFlow.freeze_battle(self)
func _commit_session_currencies(g: int, gems: int, win: bool = false, stars: int = 0) -> int: return BattleRewards.commit_session_currencies(self, g, gems, win, stars)
func _on_wave_cleared(w: int, tw: int) -> void: BattleFlow.on_wave_cleared(self, w, tw)
func _on_wave_card_selected(card: Dictionary) -> void: BattleFlow.on_wave_card_selected(self, card)
func _apply_wave_card(card: Dictionary) -> void: BattleFlow.apply_wave_card(self, card)
func _on_all_waves_cleared() -> void: BattleRewards.handle_stage_victory(self)
func _on_castle_destroyed() -> void: BattleRewards.handle_defeat(self)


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
	get_tree().change_scene_to_file("res://scenes/ui/campaign_map.tscn" if UnlockService.is_unlocked(GameState, DataDB, "campaign_map") else "res://scenes/ui/main_menu.tscn")

func _on_fortress_hub_requested() -> void:
	set_battle_paused(false)
	GameState.is_endless_mode = false
	get_tree().change_scene_to_file("res://scenes/ui/shop_screen.tscn")
