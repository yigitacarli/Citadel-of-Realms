class_name ResultScreen
extends Control

signal restart_requested
signal next_stage_requested
signal stage_select_requested
signal fortress_hub_requested

@onready var _panel: PanelContainer = $CenterBox/Panel
@onready var _vbox: VBoxContainer = $CenterBox/Panel/VBox
@onready var _title_label: Label = $CenterBox/Panel/VBox/TitleLabel
@onready var _stars_label: Label = $CenterBox/Panel/VBox/StarsLabel
@onready var _stats_label: Label = $CenterBox/Panel/VBox/StatsLabel
@onready var _next_btn: Button = $CenterBox/Panel/VBox/Buttons/NextButton
@onready var _restart_btn: Button = $CenterBox/Panel/VBox/Buttons/RestartButton
@onready var _menu_btn: Button = $CenterBox/Panel/VBox/Buttons/MenuButton
@onready var _buttons_box: HBoxContainer = $CenterBox/Panel/VBox/Buttons

var _hub_btn: Button = null
var _loot_box: PanelContainer = null
var _loot_label: Label = null
var last_shown_gold: int = 0
var last_shown_gems: int = 0
var last_card_title: String = ""
var last_card_text: String = ""


func _ready() -> void:
	visible = false
	_apply_fortress_style()
	_next_btn.pressed.connect(func() -> void: next_stage_requested.emit())
	_restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	_menu_btn.pressed.connect(func() -> void: stage_select_requested.emit())


func _apply_fortress_style() -> void:
	var dimmer: ColorRect = get_node_or_null("Dimmer") as ColorRect
	if dimmer != null:
		dimmer.color = Color(0.02, 0.03, 0.05, 0.76)

	_panel.custom_minimum_size = Vector2(880, 480)
	FortressStyle.sub_panel(_panel, 48.0, 42.0)
	_vbox.add_theme_constant_override("separation", 18)

	_title_label.add_theme_font_override("font", FortressStyle.title_font())
	_title_label.add_theme_font_size_override("font_size", 52)
	_title_label.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.01, 0.96))
	_title_label.add_theme_constant_override("outline_size", 6)

	_stars_label.add_theme_font_override("font", FortressStyle.title_font())
	_stars_label.add_theme_font_size_override("font_size", 46)
	_stars_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28, 1.0))
	_stars_label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01, 0.96))
	_stars_label.add_theme_constant_override("outline_size", 5)

	_stats_label.add_theme_font_override("font", FortressStyle.body_font())
	_stats_label.add_theme_font_size_override("font_size", 24)
	_stats_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88, 1.0))
	_stats_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.92))
	_stats_label.add_theme_constant_override("outline_size", 3)
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_loot_box = PanelContainer.new()
	_loot_box.name = "NewUnlockCard"
	_loot_box.visible = false
	FortressStyle.iron_strip(_loot_box, 20.0, 12.0, Color(0.76, 0.60, 0.28, 0.94))
	_loot_label = FortressStyle.label("", 20, Color(1.0, 0.92, 0.68), true, true)
	_loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loot_label.custom_minimum_size = Vector2(720, 0)
	_loot_box.add_child(_loot_label)
	var btn_idx: int = _buttons_box.get_index()
	_vbox.add_child(_loot_box)
	_vbox.move_child(_loot_box, btn_idx)

	_buttons_box.add_theme_constant_override("separation", 16)
	FortressStyle.button(_next_btn, true, Vector2(210, 62), 18)
	FortressStyle.button(_restart_btn, false, Vector2(182, 62), 17)
	FortressStyle.button(_menu_btn, false, Vector2(170, 62), 17)

	_hub_btn = Button.new()
	_hub_btn.name = "HubButton"
	_hub_btn.text = "Mağaza"
	FortressStyle.button(_hub_btn, false, Vector2(176, 62), 17)
	_hub_btn.pressed.connect(func() -> void: fortress_hub_requested.emit())
	_buttons_box.add_child(_hub_btn)


func show_result(
	won: bool,
	stars: int,
	kills: int,
	gold: int,
	has_next_stage: bool = false,
	gems: int = 0,
	loot: Dictionary = {}
) -> void:
	visible = true
	last_shown_gold = gold
	last_shown_gems = gems
	_next_btn.visible = won and has_next_stage
	if won:
		_title_label.text = "ZAFER!"
		_title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
		var filled: int = clampi(stars, 1, 3)
		var star_text: String = ""
		for i in range(3):
			star_text += "★ " if i < filled else "☆ "
		_stars_label.text = star_text.strip_edges()
		_stars_label.visible = true
	else:
		_title_label.text = "YENİLGİ"
		_title_label.add_theme_color_override("font_color", Color(0.96, 0.36, 0.32, 1.0))
		_stars_label.visible = false

	var lines: PackedStringArray = [
		"Öldürülen Düşman: %s" % FortressStyle.format_int(kills),
		"Kazanılan Altın: +%s" % FortressStyle.format_int(gold),
	]
	if gems > 0:
		lines.append("Kazanılan Elmas: +%s" % FortressStyle.format_int(gems))
	_stats_label.text = "\n".join(lines)

	var shop_open: bool = UnlockService.is_unlocked(GameState, DataDB, "shop_upgrades")
	if _hub_btn != null:
		_hub_btn.visible = shop_open
	var map_open: bool = UnlockService.is_unlocked(GameState, DataDB, "campaign_map")
	_menu_btn.text = "Harita" if map_open else "Ana Menü"

	# Max 1 feature card (UX_FLOW §3.5): Trophy takes priority over "YENİ AÇILDI!"
	last_card_title = ""
	last_card_text = ""
	var trophy_id: String = str(loot.get("trophy_id", ""))
	var unlock_entry: Dictionary = loot.get("unlock", {}) as Dictionary if loot.get("unlock") is Dictionary else {}
	if not trophy_id.is_empty():
		var tdef: Dictionary = DataDB.get_trophy(trophy_id)
		last_card_title = "YENİ KUPA"
		last_card_text = "🏆 YENİ KUPA: %s — %s" % [str(tdef.get("name", trophy_id)), str(tdef.get("desc", ""))]
		_loot_label.text = last_card_text
		_loot_box.visible = true
	elif not unlock_entry.is_empty():
		last_card_title = "YENİ AÇILDI"
		last_card_text = "✨ YENİ AÇILDI: %s" % str(unlock_entry.get("label", ""))
		_loot_label.text = last_card_text
		_loot_box.visible = true
	else:
		_loot_box.visible = false


func has_new_unlock_card() -> bool:
	return _loot_box != null and _loot_box.visible and not last_card_title.is_empty()
