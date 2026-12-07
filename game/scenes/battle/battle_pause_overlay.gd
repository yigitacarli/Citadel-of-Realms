class_name BattlePauseOverlay
extends CanvasLayer

signal resume_requested
signal restart_requested
signal settings_requested
signal quit_confirmed

var _session_gold: int = 0
var _main_box: VBoxContainer
var _confirm_box: VBoxContainer
var _info_lbl: Label
var _confirm_lbl: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		if _confirm_box != null and _confirm_box.visible:
			_show_main_view()
		else:
			resume_requested.emit()
		get_viewport().set_input_as_handled()


func open(session_gold: int, active_cards: Array = []) -> void:
	_session_gold = maxi(0, session_gold)
	if _info_lbl != null:
		var base_txt: String = "Bu savaşta toplanan altın: 🪙 %s" % FortressStyle.format_int(_session_gold)
		if not active_cards.is_empty():
			var names: PackedStringArray = PackedStringArray()
			for c in active_cards:
				if c is Dictionary:
					names.append(str((c as Dictionary).get("name", "Kart")))
			base_txt += "\nAktif Kartlar (%d): %s" % [names.size(), " • ".join(names)]
		_info_lbl.text = base_txt
	_show_main_view()
	visible = true


func close() -> void:
	_show_main_view()
	visible = false


func is_quit_confirm_visible() -> bool:
	return _confirm_box != null and _confirm_box.visible


func _show_main_view() -> void:
	if _main_box != null:
		_main_box.visible = true
	if _confirm_box != null:
		_confirm_box.visible = false


func _show_quit_confirm() -> void:
	if _confirm_lbl != null:
		_confirm_lbl.text = "Savaştan çıkılsın mı?\nŞu ana kadar toplanan 🪙 %s altın korunur." % FortressStyle.format_int(_session_gold)
	if _main_box != null:
		_main_box.visible = false
	if _confirm_box != null:
		_confirm_box.visible = true


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "PausePanel"
	panel.custom_minimum_size = Vector2(966, 588)
	FortressStyle.iron_strip(panel, 48.0, 42.0, Color("78604a"))
	center.add_child(panel)

	var outer := VBoxContainer.new()
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_theme_constant_override("separation", 18)
	panel.add_child(outer)

	var title := FortressStyle.label("DURAKLATILDI", 48, Color(1.0, 0.90, 0.56), false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(title)

	_main_box = VBoxContainer.new()
	_main_box.name = "PauseMainBox"
	_main_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_main_box.add_theme_constant_override("separation", 16)
	outer.add_child(_main_box)

	var info := PanelContainer.new()
	FortressStyle.iron_strip(info, 24.0, 18.0)
	_main_box.add_child(info)
	_info_lbl = FortressStyle.label("", 31, Color(0.88, 0.90, 0.96), true)
	_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(_info_lbl)

	var resume_btn := _make_btn("ResumeButton", "▶ DEVAM ET", true, 660.0, 38, func() -> void: resume_requested.emit())
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_main_box.add_child(resume_btn)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_main_box.add_child(row)
	row.add_child(_make_btn("PauseRestartButton", "Yeniden Başla", false, 272.0, 28, func() -> void: restart_requested.emit()))
	row.add_child(_make_btn("PauseSettingsButton", "⚙ Ayarlar", false, 228.0, 28, func() -> void: settings_requested.emit()))
	row.add_child(_make_btn("PauseQuitButton", "Çık", false, 190.0, 28, _show_quit_confirm))

	_confirm_box = VBoxContainer.new()
	_confirm_box.name = "PauseQuitConfirmBox"
	_confirm_box.visible = false
	_confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_box.add_theme_constant_override("separation", 20)
	outer.add_child(_confirm_box)

	_confirm_lbl = FortressStyle.label("", 28, Color(1.0, 0.88, 0.68), true, true)
	_confirm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_box.add_child(_confirm_lbl)

	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 18)
	_confirm_box.add_child(crow)
	crow.add_child(_make_btn("PauseQuitConfirmButton", "Evet, Çık", true, 262.0, 29, func() -> void: quit_confirmed.emit()))
	crow.add_child(_make_btn("PauseQuitCancelButton", "Vazgeç", false, 262.0, 29, _show_main_view))


func _make_btn(node_name: String, label: String, primary: bool, width: float, font_sz: int, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = label
	FortressStyle.touch_button(btn, primary, width, font_sz)
	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		cb.call()
	)
	return btn
