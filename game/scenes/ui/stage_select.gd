extends Control

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const UPGRADE_SCENE := "res://scenes/ui/upgrade_screen.tscn"

var _realm_page: int = 0
var _max_page: int = 49

@onready var _back_btn: Button = $Margin/VBox/Header/BackButton
@onready var _title_label: Label = $Margin/VBox/Header/TitleLabel
@onready var _currency_label: Label = $Margin/VBox/Header/CurrencyLabel
@onready var _upgrade_btn: Button = $Margin/VBox/Header/UpgradeButton
@onready var _prev_btn: Button = $Margin/VBox/RealmNav/PrevRealm
@onready var _realm_label: Label = $Margin/VBox/RealmNav/RealmLabel
@onready var _next_btn: Button = $Margin/VBox/RealmNav/NextRealm
@onready var _jump500_btn: Button = $Margin/VBox/RealmNav/Jump500
@onready var _grid: GridContainer = $Margin/VBox/Center/StageGrid


func _ready() -> void:
	_back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_SCENE))
	_upgrade_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(UPGRADE_SCENE))
	_prev_btn.pressed.connect(_change_page.bind(-1))
	_next_btn.pressed.connect(_change_page.bind(1))
	_jump500_btn.pressed.connect(func() -> void:
		_realm_page = _max_page
		_populate_stages()
	)
	_max_page = maxi(0, (DataDB.get_stage_count() - 1) / 10)
	_realm_page = 0
	_currency_label.text = "Altın: %d  •  Elmas: %d" % [GameState.gold, GameState.gems]
	_populate_stages()


func _change_page(delta_page: int) -> void:
	_realm_page = clampi(_realm_page + delta_page, 0, _max_page)
	AudioManager.play_sfx("ui_click", -5.0, 0.05)
	_populate_stages()


func _populate_stages() -> void:
	for child in _grid.get_children():
		child.queue_free()

	var start_stage: int = _realm_page * 10 + 1
	var end_stage: int = mini(DataDB.get_stage_count(), start_stage + 9)
	var realm: Dictionary = DataDB.get_realm_for_stage(start_stage)
	var realm_name: String = str(realm.get("name", "Karanlık Orman"))
	var cycle: int = (_realm_page / maxi(1, DataDB.get_all_realms().size())) + 1
	var cycle_tag: String = (" (Yükseliş %d)" % cycle) if cycle > 1 else ""
	_title_label.text = "Bölüm Seçimi"
	_realm_label.text = "%s%s  •  Bölüm %d – %d" % [realm_name, cycle_tag, start_stage, end_stage]
	_prev_btn.disabled = (_realm_page <= 0)
	_next_btn.disabled = (_realm_page >= _max_page)

	for stage_id in range(start_stage, end_stage + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(260, 145)
		btn.add_theme_font_size_override("font_size", 26)
		var unlocked: bool = stage_id <= GameState.highest_unlocked_stage
		var stars: int = GameState.get_stage_stars(stage_id)
		if unlocked:
			var star_str: String = _format_stars(stars)
			var boss_tag: String = " (MEGA BOSS)" if stage_id % 50 == 0 else (" (BOSS)" if stage_id % 10 == 0 else "")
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
