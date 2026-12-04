class_name BattleTipBanner
extends CanvasLayer

const TIPS: Dictionary = {
	"tip_aim": "💡 İPUCU: Savaş alanına basılı tut, nişan al ve otomatik ok at!",
	"tip_spell": "💡 İPUCU: Büyü simgesini savaş alanına sürükleyip bırak! İptal için aşağı çek.",
	"tip_cards": "💡 İPUCU: Dalga bitti! Bu bölüm için 3 güçlendirme kartından 1'ini seç.",
}

var active_tip_id: String = ""

var _panel: PanelContainer
var _label: Label


func _ready() -> void:
	layer = 18
	visible = false
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.name = "BattleTipPanel"
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.offset_left = -570
	_panel.offset_right = 570
	_panel.offset_top = 140
	_panel.offset_bottom = 250
	FortressStyle.iron_strip(_panel, 22.0, 12.0, Color(0.84, 0.68, 0.30, 0.96))
	root.add_child(_panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)

	_label = FortressStyle.label("", 28, Color(1.0, 0.94, 0.76), true)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_label)

	var ok_btn := Button.new()
	ok_btn.name = "DismissTipButton"
	ok_btn.text = "Anladım"
	FortressStyle.button(ok_btn, true, Vector2(182, 90), 25)
	ok_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0, 0.04)
		dismiss()
	)
	row.add_child(ok_btn)


func try_show_tip(tip_id: String, gs: Node) -> bool:
	if tip_id.is_empty() or not TIPS.has(tip_id):
		return false
	if gs.has_seen(tip_id):
		return false
	gs.mark_seen(tip_id)
	SaveManager.save_game()
	active_tip_id = tip_id
	if _label != null:
		_label.text = str(TIPS[tip_id])
	visible = true
	return true


func dismiss() -> void:
	active_tip_id = ""
	visible = false
