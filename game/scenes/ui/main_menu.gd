extends Control

const STAGE_SELECT_SCENE := "res://scenes/ui/stage_select.tscn"
const HUB_SCENE := "res://scenes/ui/fortress_hub.tscn"

@onready var _currency_label: Label = $CenterBox/Card/VBox/CurrencyLabel
@onready var _play_btn: Button = $CenterBox/Card/VBox/PlayButton
@onready var _upgrade_btn: Button = $CenterBox/Card/VBox/UpgradeButton
@onready var _dev_boost_btn: Button = $CenterBox/Card/VBox/DevBoostButton
@onready var _reset_btn: Button = $CenterBox/Card/VBox/ResetButton

func _ready() -> void:
	FortressStyle.panel($CenterBox/Card, "panel_main", 48)
	FortressStyle.button(_play_btn, true)
	for b in [_upgrade_btn, _dev_boost_btn, _reset_btn]:
		FortressStyle.button(b)
	_upgrade_btn.text = "Kale Karargâhı"
	_play_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(STAGE_SELECT_SCENE))
	_upgrade_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(HUB_SCENE))
	_dev_boost_btn.pressed.connect(_on_dev_boost_pressed)
	_reset_btn.pressed.connect(_on_reset_pressed)
	_refresh_currency()

func _refresh_currency() -> void:
	_currency_label.text = "Altın: %d   •   Elmas: %d   •   Açık Bölüm: %d" % [GameState.gold, GameState.gems, GameState.highest_unlocked_stage]

func _on_dev_boost_pressed() -> void:
	GameState.highest_unlocked_stage = DataDB.get_stage_count()
	GameState.add_currencies(50000, 200)
	SaveManager.save_game()
	_refresh_currency()

func _on_reset_pressed() -> void:
	SaveManager.delete_save()
	_refresh_currency()
