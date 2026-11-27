extends Control

const STAGE_SELECT_SCENE := "res://scenes/ui/stage_select.tscn"
const HUB_SCENE := "res://scenes/ui/fortress_hub.tscn"

@onready var _title_label: Label = $LeftColumn/TitleLabel
@onready var _currency_panel: PanelContainer = $TopCurrencyPanel
@onready var _currency_row: HBoxContainer = $TopCurrencyPanel/CurrencyRow
@onready var _ribbon_slot: CenterContainer = $LeftColumn/RibbonSlot
@onready var _play_btn: Button = $LeftColumn/PlayButton
@onready var _hub_btn: Button = $LeftColumn/HubButton
@onready var _merchant_btn: Button = $LeftColumn/MerchantButton
@onready var _dev_boost_btn: Button = $BottomTools/DevBoostButton
@onready var _reset_btn: Button = $BottomTools/ResetButton


func _ready() -> void:
	_title_label.add_theme_font_override("font", FortressStyle.title_font())
	FortressStyle.iron_strip(_currency_panel, 20.0, 10.0)
	_ribbon_slot.add_child(FortressStyle.ribbon_banner("KARANLIK DİYARLARIN SON KALESİ", 500.0, 17))

	FortressStyle.button(_play_btn, true, Vector2(330, 88), 26)
	FortressStyle.button(_hub_btn, false, Vector2(330, 76), 21)
	FortressStyle.button(_merchant_btn, false, Vector2(330, 72), 20)
	FortressStyle.button(_dev_boost_btn, false, Vector2(360, 50), 14)
	FortressStyle.button(_reset_btn, false, Vector2(170, 50), 15)

	FortressStyle.attach_glow_pulse(_play_btn, Color(0.98, 0.98, 0.98), Color(1.12, 1.08, 0.96), 1.8)

	_play_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		get_tree().change_scene_to_file(STAGE_SELECT_SCENE)
	)
	_hub_btn.pressed.connect(func() -> void: _open_hub(0))
	_merchant_btn.pressed.connect(func() -> void: _open_hub(3))
	_dev_boost_btn.pressed.connect(_on_dev_boost_pressed)
	_reset_btn.pressed.connect(_on_reset_pressed)
	_refresh()


func _refresh() -> void:
	for c in _currency_row.get_children():
		c.queue_free()
	_currency_row.add_child(FortressStyle.currency_chip("currency_gold", str(GameState.gold), Color(1.0, 0.88, 0.44), "Altın — Silah, kule ve araştırma yükseltmelerinde kullanılır."))
	_currency_row.add_child(FortressStyle.currency_chip("currency_gems", str(GameState.gems), Color(0.56, 0.88, 1.0), "Elmas — Nadir ekipman, büyü ve sandık açmada kullanılır."))
	_currency_row.add_child(FortressStyle.currency_chip("evolve_rune", str(GameState.get_material_count("evolve_rune")), Color(1.0, 0.78, 0.36), "Evrim Rünü — Arbaletleri üst kademeye evrimleştirir."))
	_currency_row.add_child(FortressStyle.currency_chip("chest_key", str(GameState.get_material_count("chest_key")), Color(1.0, 0.68, 0.32), "Sandık Anahtarı — Efsanevi Kraliyet Sandığını ücretsiz açar."))


func _open_hub(tab_idx: int) -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.set_meta("hub_initial_tab", tab_idx)
	get_tree().change_scene_to_file(HUB_SCENE)


func _on_dev_boost_pressed() -> void:
	GameState.highest_unlocked_stage = DataDB.get_stage_count()
	GameState.add_currencies(50000, 200)
	for m in DataDB.get_all_materials():
		GameState.add_material(str(m["id"]), 15)
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	_refresh()


func _on_reset_pressed() -> void:
	SaveManager.delete_save()
	_refresh()
