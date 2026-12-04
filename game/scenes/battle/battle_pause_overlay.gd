class_name BattlePauseOverlay
extends CanvasLayer

signal resume_requested
signal restart_requested
signal quit_requested

var _info_lbl: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		resume_requested.emit()
		get_viewport().set_input_as_handled()


func open(session_gold: int) -> void:
	if _info_lbl != null:
		_info_lbl.text = "Oyun duraklatıldı • Bu savaşta toplanan 🪙 %s altın güvende." % FortressStyle.format_int(maxi(0, session_gold))
	visible = true


func close() -> void:
	visible = false


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "PausePanel"
	panel.custom_minimum_size = Vector2(540, 390)
	FortressStyle.sub_panel(panel, 36.0, 32.0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)

	var title := FortressStyle.label("DURAKLATILDI", 36, Color(1.0, 0.90, 0.56), false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	_info_lbl = FortressStyle.label("", 18, Color(0.86, 0.88, 0.94), true)
	_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info_lbl)

	var resume_btn := Button.new()
	resume_btn.name = "ResumeButton"
	resume_btn.text = "▶ DEVAM ET"
	FortressStyle.button(resume_btn, true, Vector2(360, 74), 22)
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		resume_requested.emit()
	)
	v.add_child(resume_btn)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)

	var restart_btn := Button.new()
	restart_btn.name = "PauseRestartButton"
	restart_btn.text = "Yeniden Başla"
	FortressStyle.button(restart_btn, false, Vector2(180, 58), 17)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		restart_requested.emit()
	)
	row.add_child(restart_btn)

	var quit_btn := Button.new()
	quit_btn.name = "PauseQuitButton"
	quit_btn.text = "Çık"
	FortressStyle.button(quit_btn, false, Vector2(160, 58), 17)
	quit_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -3.0, 0.04)
		quit_requested.emit()
	)
	row.add_child(quit_btn)
