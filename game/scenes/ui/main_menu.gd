extends Control

const STAGE_SELECT_SCENE := "res://scenes/ui/stage_select.tscn"
const HUB_SCENE := "res://scenes/ui/fortress_hub.tscn"

@onready var _currency_panel: PanelContainer = $TopCurrencyPanel
@onready var _currency_row: HBoxContainer = $TopCurrencyPanel/CurrencyRow
@onready var _ribbon_slot: CenterContainer = $LeftColumn/RibbonSlot
@onready var _loadout_panel: PanelContainer = $LeftColumn/LoadoutPanel
@onready var _loadout_row: HBoxContainer = $LeftColumn/LoadoutPanel/LoadoutRow
@onready var _play_btn: Button = $LeftColumn/PlayButton
@onready var _hub_btn: Button = $LeftColumn/HubButton
@onready var _merchant_btn: Button = $LeftColumn/MerchantButton
@onready var _dev_boost_btn: Button = $BottomTools/DevBoostButton
@onready var _reset_btn: Button = $BottomTools/ResetButton


func _ready() -> void:
	FortressStyle.sub_panel(_currency_panel, 16.0, 10.0)
	FortressStyle.sub_panel(_loadout_panel, 16.0, 12.0)
	_ribbon_slot.add_child(FortressStyle.ribbon_banner("KARANLIK DİYARLARIN SON KALESİ", 480.0, 18))

	FortressStyle.button(_play_btn, true, Vector2(320, 86), 28)
	FortressStyle.button(_hub_btn, false, Vector2(320, 74), 23)
	FortressStyle.button(_merchant_btn, false, Vector2(320, 70), 21)
	FortressStyle.button(_dev_boost_btn, false, Vector2(340, 50), 15)
	FortressStyle.button(_reset_btn, false, Vector2(165, 50), 16)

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
	_currency_row.add_child(FortressStyle.currency_chip("currency_gold", str(GameState.gold), Color(1.0, 0.86, 0.42)))
	_currency_row.add_child(FortressStyle.currency_chip("currency_gems", str(GameState.gems), Color(0.55, 0.88, 1.0)))
	_currency_row.add_child(FortressStyle.currency_chip("evolve_rune", str(GameState.get_material_count("evolve_rune")), Color(1.0, 0.78, 0.36)))
	_currency_row.add_child(FortressStyle.currency_chip("chest_key", str(GameState.get_material_count("chest_key")), Color(1.0, 0.68, 0.32)))

	for c in _loadout_row.get_children():
		c.queue_free()
	var w: Dictionary = DataDB.get_weapon(GameState.equipped_weapon)
	var ws: Dictionary = GameState.owned_weapons.get(GameState.equipped_weapon, {"level": 1, "tier": 1}) as Dictionary
	_loadout_row.add_child(FortressStyle.icon("res://assets/sprites/weapons/%s.png" % GameState.equipped_weapon, Vector2(56, 56)))
	var info := FortressStyle.label("%s  •  Sv.%d (K%d)  •  Açık Bölüm: %d" % [
		str(w.get("name", "Arbalet")),
		int(ws.get("level", 1)),
		int(ws.get("tier", 1)),
		GameState.highest_unlocked_stage,
	], 17, Color(0.95, 0.92, 0.84))
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loadout_row.add_child(info)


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
