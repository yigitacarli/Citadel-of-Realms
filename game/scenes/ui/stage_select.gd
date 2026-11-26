extends Control

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const UPGRADE_SCENE := "res://scenes/ui/upgrade_screen.tscn"

@onready var _back_btn: Button = $Margin/VBox/Header/BackButton
@onready var _currency_label: Label = $Margin/VBox/Header/CurrencyLabel
@onready var _upgrade_btn: Button = $Margin/VBox/Header/UpgradeButton
@onready var _grid: GridContainer = $Margin/VBox/Center/StageGrid


func _ready() -> void:
	_back_btn.pressed.connect(_on_back_pressed)
	_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	_upgrade_btn.visible = ResourceLoader.exists(UPGRADE_SCENE)
	_currency_label.text = "Altın: %d  •  Elmas: %d" % [GameState.gold, GameState.gems]
	_populate_stages()


func _populate_stages() -> void:
	for child in _grid.get_children():
		child.queue_free()

	var total_stages: int = maxi(10, DataDB.get_stage_count())
	for stage_id in range(1, total_stages + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(260, 150)
		btn.add_theme_font_size_override("font_size", 28)
		var unlocked: bool = stage_id <= GameState.highest_unlocked_stage
		var stars: int = GameState.get_stage_stars(stage_id)
		if unlocked:
			var star_str: String = _format_stars(stars)
			var boss_tag: String = " (BOSS)" if stage_id % 10 == 0 else ""
			btn.text = "Bölüm %d%s\n%s" % [stage_id, boss_tag, star_str]
			btn.pressed.connect(_on_stage_selected.bind(stage_id))
		else:
			btn.text = "Bölüm %d\nKilitli" % stage_id
			btn.disabled = true
		_grid.add_child(btn)


func _format_stars(stars: int) -> String:
	var s: String = ""
	for i in range(3):
		s += "★ " if i < stars else "☆ "
	return s.strip_edges()


func _on_stage_selected(stage_id: int) -> void:
	GameState.current_stage = stage_id
	SaveManager.save_game()
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_upgrade_pressed() -> void:
	if ResourceLoader.exists(UPGRADE_SCENE):
		get_tree().change_scene_to_file(UPGRADE_SCENE)
