extends Control

const STAGE_SELECT_SCENE := "res://scenes/ui/stage_select.tscn"
const UPGRADE_SCENE := "res://scenes/ui/upgrade_screen.tscn"

@onready var _currency_label: Label = $CenterBox/Card/VBox/CurrencyLabel
@onready var _play_btn: Button = $CenterBox/Card/VBox/PlayButton
@onready var _upgrade_btn: Button = $CenterBox/Card/VBox/UpgradeButton
@onready var _dev_boost_btn: Button = $CenterBox/Card/VBox/DevBoostButton
@onready var _reset_btn: Button = $CenterBox/Card/VBox/ResetButton


func _ready() -> void:
	_play_btn.pressed.connect(_on_play_pressed)
	_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	_dev_boost_btn.pressed.connect(_on_dev_boost_pressed)
	_reset_btn.pressed.connect(_on_reset_pressed)
	_upgrade_btn.disabled = not ResourceLoader.exists(UPGRADE_SCENE)
	_refresh_currency()


func _refresh_currency() -> void:
	_currency_label.text = "Altın: %d   •   Elmas: %d   •   Açık Bölüm: %d" % [
		GameState.gold,
		GameState.gems,
		GameState.highest_unlocked_stage,
	]


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(STAGE_SELECT_SCENE)


func _on_upgrade_pressed() -> void:
	if ResourceLoader.exists(UPGRADE_SCENE):
		get_tree().change_scene_to_file(UPGRADE_SCENE)


func _on_dev_boost_pressed() -> void:
	GameState.highest_unlocked_stage = DataDB.get_stage_count()
	GameState.add_currencies(50000, 200)
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	_refresh_currency()


func _on_reset_pressed() -> void:
	SaveManager.delete_save()
	_refresh_currency()
