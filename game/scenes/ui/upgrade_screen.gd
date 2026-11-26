extends Control

const STAGE_SELECT_SCENE := "res://scenes/ui/stage_select.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var _back_btn: Button = $Margin/VBox/Header/BackButton
@onready var _menu_btn: Button = $Margin/VBox/Header/MenuButton
@onready var _currency_label: Label = $Margin/VBox/Header/CurrencyLabel
@onready var _list_box: VBoxContainer = $Margin/VBox/Scroll/ListBox


func _ready() -> void:
	_back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(STAGE_SELECT_SCENE))
	_menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_SCENE))
	_rebuild_ui()


func _rebuild_ui() -> void:
	_currency_label.text = "Altın: %d   •   Elmas: %d" % [GameState.gold, GameState.gems]
	for child in _list_box.get_children():
		child.queue_free()

	for upg in DataDB.get_all_upgrades():
		_list_box.add_child(_create_upgrade_row(upg))


func _create_upgrade_row(upg: Dictionary) -> PanelContainer:
	var uid: String = str(upg["id"])
	var max_lvl: int = int(upg.get("max_level", 5))
	var cur_lvl: int = GameState.get_upgrade_level(uid)
	var base_cost: float = float(upg.get("base_cost", 50))
	var cost_growth: float = float(upg.get("cost_growth", 1.5))
	var cost: int = maxi(1, int(round(base_cost * pow(cost_growth, float(cur_lvl)))))
	var currency: String = str(upg.get("currency", "gold"))
	var currency_label: String = "Elmas" if currency == "gems" else "Altın"

	var base_val: float = float(upg.get("base_value", 0.0))
	var val_growth: float = float(upg.get("value_growth", 1.0))
	var cur_val: float = base_val + val_growth * float(cur_lvl)
	var next_val: float = base_val + val_growth * float(cur_lvl + 1)
	var unit: String = str(upg.get("unit", ""))

	var panel := PanelContainer.new()
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	margin.add_child(hbox)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	hbox.add_child(info)

	var title := Label.new()
	title.add_theme_font_size_override("font_size", 28)
	title.text = "%s   (Seviye %d / %d)" % [str(upg.get("name", uid)), cur_lvl, max_lvl]
	info.add_child(title)

	var desc := Label.new()
	desc.add_theme_font_size_override("font_size", 20)
	var stat_line: String = _fmt_num(cur_val) + " " + unit
	if cur_lvl < max_lvl:
		stat_line += "  →  " + _fmt_num(next_val) + " " + unit
	desc.text = "%s   |   %s" % [str(upg.get("desc", "")), stat_line]
	info.add_child(desc)

	var buy_btn := Button.new()
	buy_btn.custom_minimum_size = Vector2(280, 74)
	buy_btn.add_theme_font_size_override("font_size", 24)
	if cur_lvl >= max_lvl:
		buy_btn.text = "MAKSİMUM"
		buy_btn.disabled = true
	else:
		buy_btn.text = "Yükselt (%d %s)" % [cost, currency_label]
		buy_btn.disabled = not GameState.can_afford(currency, cost)
		buy_btn.pressed.connect(_on_buy_pressed.bind(uid, cur_lvl + 1, currency, cost))
	hbox.add_child(buy_btn)

	return panel


func _fmt_num(v: float) -> String:
	if is_equal_approx(v, round(v)):
		return str(int(round(v)))
	return "%.2f" % v


func _on_buy_pressed(uid: String, new_level: int, currency: String, cost: int) -> void:
	if not GameState.spend_currency(currency, cost):
		return
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	GameState.set_upgrade_level(uid, new_level)
	SaveManager.save_game()
	_rebuild_ui()
