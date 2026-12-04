extends Control

const STAGE_SELECT_SCENE := "res://scenes/ui/stage_select.tscn"
const HUB_SCENE := "res://scenes/ui/fortress_hub.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const AchievementSvc = preload("res://scripts/achievement_service.gd")
const AchievementsOverlayScript = preload("res://scenes/ui/achievements_overlay.gd")
const SettingsOverlayScript = preload("res://scenes/ui/settings_overlay.gd")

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

var _endless_btn: Button = null
var _achievements_btn: Button = null
var _settings_btn: Button = null
var _achievements_overlay: CanvasLayer = null
var _settings_overlay: CanvasLayer = null


func _ready() -> void:
	_replace_left_shade_with_gradient()
	_title_label.add_theme_font_override("font", FortressStyle.title_font())
	FortressStyle.iron_strip(_currency_panel, 20.0, 10.0)
	_ribbon_slot.add_child(FortressStyle.ribbon_banner("KARANLIK DİYARLARIN SON KALESİ", 500.0, 17))

	FortressStyle.button(_play_btn, true, Vector2(330, 88), 26)
	FortressStyle.button(_hub_btn, false, Vector2(330, 76), 21)
	FortressStyle.button(_merchant_btn, false, Vector2(330, 72), 20)
	_dev_boost_btn.visible = false
	_reset_btn.visible = false

	_settings_btn = Button.new()
	_settings_btn.name = "SettingsButton"
	_settings_btn.text = "⚙ Ayarlar"
	FortressStyle.button(_settings_btn, false, Vector2(180, 52), 17)
	_settings_btn.pressed.connect(_on_settings_pressed)
	$BottomTools.add_child(_settings_btn)

	FortressStyle.attach_glow_pulse(_play_btn, Color(0.98, 0.98, 0.98), Color(1.10, 1.06, 0.96), 1.8)

	_play_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		GameState.is_endless_mode = false
		get_tree().change_scene_to_file(STAGE_SELECT_SCENE)
	)
	_hub_btn.pressed.connect(func() -> void: _open_hub(0))
	_merchant_btn.pressed.connect(func() -> void: _open_hub(3))
	_add_endless_and_achievements_buttons()
	AudioManager.play_music("music_menu", -14.0)
	_refresh()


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


func _refresh() -> void:
	FortressStyle.populate_currency_bar(_currency_row)
	if _endless_btn != null:
		_endless_btn.text = "Sonsuz Mod  (Rekor: %d)" % GameState.endless_best_wave if GameState.endless_best_wave > 0 else "Sonsuz Mod"
	if _achievements_btn != null:
		var claimable: int = AchievementSvc.get_claimable_count(GameState, DataDB)
		_achievements_btn.text = "Başarımlar  (%d Ödül!)" % claimable if claimable > 0 else "Başarımlar & Rekorlar"


func _add_endless_and_achievements_buttons() -> void:
	_endless_btn = Button.new()
	_endless_btn.name = "EndlessButton"
	FortressStyle.button(_endless_btn, false, Vector2(330, 68), 20)
	_endless_btn.pressed.connect(_start_endless_mode)
	_left_col.add_child(_endless_btn)

	_achievements_btn = Button.new()
	_achievements_btn.name = "AchievementsButton"
	FortressStyle.button(_achievements_btn, false, Vector2(330, 66), 19)
	_achievements_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		if _achievements_overlay == null:
			_achievements_overlay = AchievementsOverlayScript.new() as CanvasLayer
			_achievements_overlay.closed.connect(_refresh)
			_achievements_overlay.start_endless_requested.connect(_start_endless_mode)
			add_child(_achievements_overlay)
		_achievements_overlay.call("open_tab", 0)
	)
	_left_col.add_child(_achievements_btn)


func _start_endless_mode() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.is_endless_mode = true
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _open_hub(tab_idx: int) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.set_meta("hub_initial_tab", tab_idx)
	get_tree().change_scene_to_file(HUB_SCENE)


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	if _settings_overlay == null:
		_settings_overlay = SettingsOverlayScript.new() as CanvasLayer
		_settings_overlay.state_changed.connect(_refresh)
		_settings_overlay.jump_to_stage_requested.connect(_on_dev_jump_stage)
		add_child(_settings_overlay)
	_settings_overlay.call("open", OS.is_debug_build())


func _on_dev_jump_stage(_stage_id: int) -> void:
	GameState.is_endless_mode = false
	get_tree().change_scene_to_file(BATTLE_SCENE)
