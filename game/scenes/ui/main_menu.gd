extends Control

const MAP_SCENE := "res://scenes/ui/campaign_map.tscn"
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const AchievementSvc = preload("res://scripts/achievement_service.gd")
const AchievementsOverlayScript = preload("res://scenes/ui/achievements_overlay.gd")
const SettingsOverlayScript = preload("res://scenes/ui/settings_overlay.gd")

@onready var _bg_art: TextureRect = $BgArt
@onready var _left_col: VBoxContainer = $LeftColumn
@onready var _title_label: Label = $LeftColumn/TitleLabel
@onready var _currency_panel: PanelContainer = $TopCurrencyPanel
@onready var _currency_row: HBoxContainer = $TopCurrencyPanel/CurrencyRow
@onready var _ribbon_slot: CenterContainer = $LeftColumn/RibbonSlot
@onready var _play_btn: Button = $LeftColumn/PlayButton
@onready var _hub_btn: Button = $LeftColumn/HubButton
@onready var _merchant_btn: Button = $LeftColumn/MerchantButton
@onready var _dev_boost_btn: Button = $BottomTools/DevBoostButton
@onready var _reset_btn: Button = $BottomTools/ResetButton

var _secondary_row: HBoxContainer = null
var _map_btn: Button = null
var _achievements_btn: Button = null
var _settings_btn: Button = null
var _shop_dot: ColorRect = null
var _ach_dot: ColorRect = null
var _achievements_overlay: CanvasLayer = null
var _settings_overlay: CanvasLayer = null


func _ready() -> void:
	_replace_left_shade_with_gradient()
	_title_label.add_theme_font_override("font", FortressStyle.title_font())
	FortressStyle.iron_strip(_currency_panel, 20.0, 10.0)
	_ribbon_slot.add_child(FortressStyle.ribbon_banner("SADE KALE  •  SONSUZ SEFER", 500.0, 17))

	_merchant_btn.visible = false
	_dev_boost_btn.visible = false
	_reset_btn.visible = false

	# Giant primary OYNA button -> launches next stage directly (2 taps from launch)
	FortressStyle.button(_play_btn, true, Vector2(400, 108), 24)
	FortressStyle.attach_glow_pulse(_play_btn, Color(0.98, 0.98, 0.98), Color(1.10, 1.06, 0.96), 1.8)
	_play_btn.pressed.connect(_on_play_pressed)

	# Secondary row: [ Mağaza ]  [ Harita ]
	_secondary_row = HBoxContainer.new()
	_secondary_row.name = "SecondaryButtonsRow"
	_secondary_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_secondary_row.add_theme_constant_override("separation", 16)
	_left_col.add_child(_secondary_row)

	_left_col.remove_child(_hub_btn)
	_hub_btn.text = "Mağaza"
	FortressStyle.button(_hub_btn, false, Vector2(192, 74), 20)
	_hub_btn.pressed.connect(func() -> void: _open_shop("upgrade"))
	_shop_dot = _attach_red_dot(_hub_btn, Vector2(170, 10))
	_secondary_row.add_child(_hub_btn)

	_map_btn = Button.new()
	_map_btn.name = "MapButton"
	_map_btn.text = "Harita"
	FortressStyle.button(_map_btn, false, Vector2(192, 74), 20)
	_map_btn.pressed.connect(_on_map_pressed)
	_secondary_row.add_child(_map_btn)

	# Bottom-right 2 compact icon buttons: Achievements & Trophies + Settings
	_achievements_btn = Button.new()
	_achievements_btn.name = "AchievementsButton"
	_achievements_btn.text = "🏆 Kupalar"
	FortressStyle.button(_achievements_btn, false, Vector2(168, 60), 17)
	_achievements_btn.pressed.connect(_on_achievements_pressed)
	_ach_dot = _attach_red_dot(_achievements_btn, Vector2(146, 8))
	$BottomTools.add_child(_achievements_btn)

	_settings_btn = Button.new()
	_settings_btn.name = "SettingsButton"
	_settings_btn.text = "⚙ Ayarlar"
	FortressStyle.button(_settings_btn, false, Vector2(156, 60), 17)
	_settings_btn.pressed.connect(_on_settings_pressed)
	$BottomTools.add_child(_settings_btn)

	AudioManager.play_music("music_menu", -14.0)
	_refresh()


func get_next_stage_target() -> int:
	return maxi(1, GameState.highest_unlocked_stage)


func _on_play_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.is_endless_mode = false
	GameState.current_stage = get_next_stage_target()
	SaveManager.save_game()
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_map_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	if UnlockService.is_newly_unlocked_unseen(GameState, DataDB, "campaign_map"):
		UnlockService.mark_unlock_seen(GameState, "campaign_map")
		SaveManager.save_game()
	GameState.is_endless_mode = false
	get_tree().change_scene_to_file(MAP_SCENE)


func _open_shop(initial_cat: String = "upgrade") -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	if UnlockService.is_newly_unlocked_unseen(GameState, DataDB, "shop_upgrades"):
		UnlockService.mark_unlock_seen(GameState, "shop_upgrades")
		SaveManager.save_game()
	GameState.set_meta("shop_initial_category", initial_cat)
	get_tree().change_scene_to_file(SHOP_SCENE)


func _on_achievements_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	if _achievements_overlay == null:
		_achievements_overlay = AchievementsOverlayScript.new() as CanvasLayer
		_achievements_overlay.closed.connect(_refresh)
		_achievements_overlay.start_endless_requested.connect(_start_endless_mode)
		add_child(_achievements_overlay)
	_achievements_overlay.call("open_tab", 0)


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	if _settings_overlay == null:
		_settings_overlay = SettingsOverlayScript.new() as CanvasLayer
		_settings_overlay.state_changed.connect(_refresh)
		_settings_overlay.jump_to_stage_requested.connect(_on_dev_jump_stage)
		add_child(_settings_overlay)
	_settings_overlay.call("open", OS.is_debug_build())


func _start_endless_mode() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.is_endless_mode = true
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_dev_jump_stage(_stage_id: int) -> void:
	GameState.is_endless_mode = false
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _refresh() -> void:
	FortressStyle.populate_currency_bar(_currency_row)
	var next_st: int = get_next_stage_target()
	var realm: Dictionary = DataDB.get_realm_for_stage(next_st)
	var realm_id: String = str(realm.get("id", "forest"))
	var realm_name: String = str(realm.get("name", "Karanlık Orman"))
	var addr: Dictionary = StageGenerator.get_stage_address(next_st)
	var cycle: int = int(addr.get("cycle", 1))
	var sub_line: String = ("Bölüm %d • %s" % [next_st, realm_name]) if cycle <= 1 else ("Döngü %d • Bölüm %d • %s" % [cycle, next_st, realm_name])
	_play_btn.text = "OYNA\n%s" % sub_line

	CampaignArt.set_backdrop(_bg_art, CampaignArt.vista(realm_id))

	# Progressive unlock visibility (UX_FLOW §3.1 & GDD §8)
	var shop_open: bool = UnlockService.is_unlocked(GameState, DataDB, "shop_upgrades")
	var map_open: bool = UnlockService.is_unlocked(GameState, DataDB, "campaign_map")
	var ach_open: bool = UnlockService.get_max_cleared_stage(GameState) >= 1
	_hub_btn.visible = shop_open
	if _map_btn != null:
		_map_btn.visible = map_open
	if _secondary_row != null:
		_secondary_row.visible = shop_open or map_open
	if _achievements_btn != null:
		_achievements_btn.visible = ach_open

	# One-time glow highlight for newly unlocked systems (UX_FLOW §4)
	_apply_new_unlock_glow(_hub_btn, shop_open and UnlockService.is_newly_unlocked_unseen(GameState, DataDB, "shop_upgrades"))
	if _map_btn != null:
		_apply_new_unlock_glow(_map_btn, map_open and UnlockService.is_newly_unlocked_unseen(GameState, DataDB, "campaign_map"))

	# Red dots: actionable only, max 2 visible at once (UX_FLOW §4)
	var dots_used: int = 0
	var show_shop_dot: bool = shop_open and _has_affordable_shop_action() and dots_used < 2
	if show_shop_dot:
		dots_used += 1
	if _shop_dot != null:
		_shop_dot.visible = show_shop_dot

	var claimable: int = AchievementSvc.get_claimable_count(GameState, DataDB)
	var show_ach_dot: bool = ach_open and claimable > 0 and dots_used < 2
	if show_ach_dot:
		dots_used += 1
	if _ach_dot != null:
		_ach_dot.visible = show_ach_dot


func _apply_new_unlock_glow(btn: Button, active: bool) -> void:
	if btn == null:
		return
	btn.set_meta("new_unlock_glow", active)
	if active and not bool(btn.get_meta("glow_attached", false)):
		btn.set_meta("glow_attached", true)
		FortressStyle.attach_glow_pulse(btn, Color(0.98, 0.98, 0.98), Color(1.18, 1.10, 0.86), 1.4)


func _has_affordable_shop_action() -> bool:
	for u in DataDB.get_all_upgrades():
		var uid: String = str(u["id"])
		if UnlockService.is_upgrade_unlocked(GameState, DataDB, uid) and ShopService.can_buy_stat_upgrade(GameState, DataDB, uid):
			return true
	if UnlockService.is_category_unlocked(GameState, DataDB, "weapon"):
		for w in DataDB.get_all_weapons():
			if ShopService.can_buy_item(GameState, DataDB, "weapon", str(w["id"])):
				return true
	if UnlockService.is_category_unlocked(GameState, DataDB, "skill"):
		for s in DataDB.get_all_skills():
			if ShopService.can_buy_item(GameState, DataDB, "skill", str(s["id"])):
				return true
	return false


func _attach_red_dot(parent_btn: Button, pos: Vector2) -> ColorRect:
	var dot := ColorRect.new()
	dot.color = Color(0.96, 0.24, 0.22, 1.0)
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size = Vector2(14, 14)
	dot.position = pos
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	parent_btn.add_child(dot)
	return dot


func _replace_left_shade_with_gradient() -> void:
	var old_shade: Node = get_node_or_null("LeftShade")
	if old_shade != null:
		old_shade.visible = false
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.02, 0.03, 0.06, 0.68),
		Color(0.02, 0.03, 0.06, 0.42),
		Color(0.02, 0.03, 0.06, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.34, 0.62])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 4
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var shade := TextureRect.new()
	shade.name = "LeftGradientShade"
	shade.texture = gtex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	move_child(shade, 1)
