class_name SettingsOverlay
extends CanvasLayer

signal closed
signal state_changed
signal jump_to_stage_requested(stage_id: int)

const CONFIRM_KEYWORD := "SIFIRLA"

var _dev_tools_enabled: bool = false
var _allow_reset: bool = true
var _music_btn: Button = null
var _sfx_btn: Button = null
var _music_slider: HSlider = null
var _music_vol_lbl: Label = null
var _sfx_slider: HSlider = null
var _sfx_vol_lbl: Label = null
var _shake_btn: Button = null
var _lang_btn: Button = null
var _reset_frame: PanelContainer = null
var _reset_start_btn: Button = null
var _reset_step1_box: VBoxContainer = null
var _reset_step2_box: VBoxContainer = null
var _reset_input: LineEdit = null
var _reset_final_btn: Button = null
var _dev_section: VBoxContainer = null
var _jump_spin: SpinBox = null
var _status_lbl: Label = null


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_dev_tools_enabled = OS.is_debug_build()
	_build_ui()


func open(dev_enabled: bool = OS.is_debug_build(), allow_reset: bool = true) -> void:
	_dev_tools_enabled = dev_enabled
	_allow_reset = allow_reset
	_reset_confirm_flow()
	_sync_audio_buttons()
	_sync_dev_section()
	if _reset_frame != null:
		_reset_frame.visible = _allow_reset
	if _status_lbl != null:
		_status_lbl.text = ""
	visible = true


func close() -> void:
	visible = false
	_reset_confirm_flow()
	closed.emit()


func is_dev_section_visible() -> bool:
	return _dev_section != null and _dev_section.visible


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and k.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()


func _make_btn(node_name: String, text: String, primary: bool, sz: Vector2, font_sz: int, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = text
	FortressStyle.button(btn, primary, sz, font_sz)
	btn.pressed.connect(cb)
	return btn


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dimmer := ColorRect.new()
	dimmer.color = Color(0.02, 0.03, 0.06, 0.78)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	FortressStyle.sub_panel(panel, 40.0, 34.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := FortressStyle.label("AYARLAR", 32, Color(1.0, 0.90, 0.56), false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_make_btn("CloseButton", "✕ Kapat", false, Vector2(140, 50), 17, func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		close()
	))

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 16)
	vbox.add_child(audio_row)
	_music_btn = _make_btn("MusicToggleButton", "", false, Vector2(0, 58), 18, _on_toggle_music)
	_music_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_row.add_child(_music_btn)
	_sfx_btn = _make_btn("SfxToggleButton", "", false, Vector2(0, 58), 18, _on_toggle_sfx)
	_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_row.add_child(_sfx_btn)

	_build_volume_and_feel_controls(vbox)

	_build_reset_section(vbox)
	_build_dev_section(vbox)

	_status_lbl = FortressStyle.label("", 17, Color(0.62, 0.96, 0.68), true)
	vbox.add_child(_status_lbl)
	_sync_audio_buttons()
	_sync_dev_section()


func _build_volume_and_feel_controls(parent: VBoxContainer) -> void:
	var box := PanelContainer.new()
	FortressStyle.iron_strip(box, 18.0, 14.0)
	parent.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 14)
	_music_vol_lbl = FortressStyle.label("Müzik Ses: %100", 18, Color(0.92, 0.90, 0.84))
	_music_vol_lbl.custom_minimum_size = Vector2(180, 0)
	m_row.add_child(_music_vol_lbl)
	_music_slider = HSlider.new()
	_music_slider.name = "MusicVolumeSlider"
	_music_slider.min_value = 0.0
	_music_slider.max_value = 100.0
	_music_slider.step = 5.0
	_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_slider.custom_minimum_size = Vector2(0, 32)
	_music_slider.value_changed.connect(_on_music_volume_changed)
	m_row.add_child(_music_slider)
	vb.add_child(m_row)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 14)
	_sfx_vol_lbl = FortressStyle.label("Efekt Ses: %100", 18, Color(0.92, 0.90, 0.84))
	_sfx_vol_lbl.custom_minimum_size = Vector2(180, 0)
	s_row.add_child(_sfx_vol_lbl)
	_sfx_slider = HSlider.new()
	_sfx_slider.name = "SfxVolumeSlider"
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 100.0
	_sfx_slider.step = 5.0
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_slider.custom_minimum_size = Vector2(0, 32)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	s_row.add_child(_sfx_slider)
	vb.add_child(s_row)

	var pref_row := HBoxContainer.new()
	pref_row.add_theme_constant_override("separation", 12)
	_shake_btn = _make_btn("ScreenShakeToggleButton", "", false, Vector2(0, 54), 17, _on_toggle_screen_shake)
	_shake_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pref_row.add_child(_shake_btn)
	_lang_btn = _make_btn("LanguageToggleButton", "", false, Vector2(0, 54), 17, _on_toggle_language)
	_lang_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pref_row.add_child(_lang_btn)
	vb.add_child(pref_row)


func _build_reset_section(parent: VBoxContainer) -> void:
	_reset_frame = PanelContainer.new()
	FortressStyle.iron_strip(_reset_frame, 18.0, 14.0, Color(0.55, 0.24, 0.22, 0.85))
	parent.add_child(_reset_frame)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	_reset_frame.add_child(rv)

	_reset_start_btn = _make_btn("ResetStartButton", "Kaydı Sıfırla...", false, Vector2(0, 54), 17, _on_reset_step1_open)
	rv.add_child(_reset_start_btn)

	_reset_step1_box = VBoxContainer.new()
	_reset_step1_box.name = "ResetStep1Box"
	_reset_step1_box.visible = false
	_reset_step1_box.add_theme_constant_override("separation", 10)
	rv.add_child(_reset_step1_box)
	_reset_step1_box.add_child(FortressStyle.label("Tüm bölüm ilerlemen, altınların ve eşyaların silinecek. Emin misin?", 18, Color(1.0, 0.78, 0.64), true))
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 12)
	r1.add_child(_make_btn("ResetStep1Continue", "Devam Et", false, Vector2(180, 50), 16, _on_reset_step2_open))
	r1.add_child(_make_btn("ResetStep1Cancel", "Vazgeç", false, Vector2(160, 50), 16, _reset_confirm_flow))
	_reset_step1_box.add_child(r1)

	_reset_step2_box = VBoxContainer.new()
	_reset_step2_box.name = "ResetStep2Box"
	_reset_step2_box.visible = false
	_reset_step2_box.add_theme_constant_override("separation", 10)
	rv.add_child(_reset_step2_box)
	_reset_step2_box.add_child(FortressStyle.label("İkinci onay: devam etmek için aşağıya SIFIRLA yaz.", 18, Color(1.0, 0.56, 0.48), true))

	_reset_input = LineEdit.new()
	_reset_input.name = "ResetConfirmInput"
	_reset_input.placeholder_text = "SIFIRLA"
	_reset_input.custom_minimum_size = Vector2(0, 46)
	_reset_input.add_theme_font_size_override("font_size", 20)
	_reset_input.text_changed.connect(_on_reset_input_changed)
	_reset_step2_box.add_child(_reset_input)

	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 12)
	_reset_final_btn = _make_btn("ResetFinalConfirmButton", "Kalıcı Olarak Sıfırla", true, Vector2(260, 52), 16, _on_reset_confirmed)
	_reset_final_btn.disabled = true
	r2.add_child(_reset_final_btn)
	r2.add_child(_make_btn("ResetStep2Cancel", "Vazgeç", false, Vector2(150, 52), 16, _reset_confirm_flow))
	_reset_step2_box.add_child(r2)


func _build_dev_section(parent: VBoxContainer) -> void:
	_dev_section = VBoxContainer.new()
	_dev_section.name = "DevToolsSection"
	_dev_section.visible = false
	_dev_section.add_theme_constant_override("separation", 10)
	parent.add_child(_dev_section)
	_dev_section.add_child(FortressStyle.label("GELİŞTİRİCİ ARAÇLARI (DEBUG)", 16, Color(0.68, 0.86, 1.0), false, true))

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	var boost_btn := _make_btn("DevBoostButton", "Test Paketi (+Kaynak)", false, Vector2(0, 50), 15, _on_dev_boost)
	boost_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var unlock_btn := _make_btn("DevUnlockAllButton", "Tüm Bölümleri Aç", false, Vector2(0, 50), 15, _on_dev_unlock_all)
	unlock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(boost_btn)
	row1.add_child(unlock_btn)
	_dev_section.add_child(row1)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	var jump_lbl := FortressStyle.label("Bölüme Atla:", 18, Color(0.92, 0.90, 0.84))
	jump_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row2.add_child(jump_lbl)
	_jump_spin = SpinBox.new()
	_jump_spin.name = "DevJumpStageSpin"
	_jump_spin.min_value = 1
	_jump_spin.max_value = maxi(1, DataDB.get_stage_count())
	_jump_spin.value = GameState.current_stage
	_jump_spin.custom_minimum_size = Vector2(140, 48)
	row2.add_child(_jump_spin)
	row2.add_child(_make_btn("DevJumpStageButton", "Savaşa Git →", false, Vector2(180, 50), 15, _on_dev_jump))
	_dev_section.add_child(row2)


func _sync_audio_buttons() -> void:
	if _music_btn != null:
		_music_btn.text = "Müzik: Açık" if AudioManager.music_enabled else "Müzik: Kapalı"
	if _sfx_btn != null:
		_sfx_btn.text = "Ses Efektleri: Açık" if AudioManager.sfx_enabled else "Ses Efektleri: Kapalı"
	var m_pct: int = int(round(AudioManager.music_volume * 100.0))
	var s_pct: int = int(round(AudioManager.sfx_volume * 100.0))
	if _music_vol_lbl != null:
		_music_vol_lbl.text = "Müzik Ses: %%%d" % m_pct
	if _music_slider != null:
		_music_slider.set_value_no_signal(float(m_pct))
	if _sfx_vol_lbl != null:
		_sfx_vol_lbl.text = "Efekt Ses: %%%d" % s_pct
	if _sfx_slider != null:
		_sfx_slider.set_value_no_signal(float(s_pct))
	if _shake_btn != null:
		_shake_btn.text = "Ekran Sarsıntısı: Açık" if GameState.is_screen_shake_enabled() else "Ekran Sarsıntısı: Kapalı"
	if _lang_btn != null:
		_lang_btn.text = LocalizationService.tr_key("settings_language", "Dil: Türkçe")


func _sync_dev_section() -> void:
	if _dev_section != null:
		_dev_section.visible = _dev_tools_enabled
	if _jump_spin != null:
		_jump_spin.max_value = maxi(1, DataDB.get_stage_count())
		_jump_spin.value = clampi(GameState.current_stage, 1, int(_jump_spin.max_value))


func _reset_confirm_flow() -> void:
	if _reset_start_btn != null:
		_reset_start_btn.visible = true
	if _reset_step1_box != null:
		_reset_step1_box.visible = false
	if _reset_step2_box != null:
		_reset_step2_box.visible = false
	if _reset_input != null:
		_reset_input.text = ""
	if _reset_final_btn != null:
		_reset_final_btn.disabled = true


func _on_toggle_music() -> void:
	AudioManager.set_music_enabled(not AudioManager.music_enabled)
	GameState.set_setting("music_enabled", AudioManager.music_enabled)
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_sync_audio_buttons()


func _on_toggle_sfx() -> void:
	AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
	GameState.set_setting("sfx_enabled", AudioManager.sfx_enabled)
	SaveManager.save_game()
	if AudioManager.sfx_enabled:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_sync_audio_buttons()


func _on_music_volume_changed(val: float) -> void:
	AudioManager.set_music_volume(val / 100.0)
	GameState.set_setting("music_volume", AudioManager.music_volume)
	SaveManager.save_game()
	if _music_vol_lbl != null:
		_music_vol_lbl.text = "Müzik Ses: %%%d" % int(round(val))


func _on_sfx_volume_changed(val: float) -> void:
	AudioManager.set_sfx_volume(val / 100.0)
	GameState.set_setting("sfx_volume", AudioManager.sfx_volume)
	SaveManager.save_game()
	if _sfx_vol_lbl != null:
		_sfx_vol_lbl.text = "Efekt Ses: %%%d" % int(round(val))


func _on_toggle_screen_shake() -> void:
	GameState.set_setting("screen_shake", not GameState.is_screen_shake_enabled())
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_sync_audio_buttons()


func _on_toggle_language() -> void:
	var loc: String = LocalizationService.toggle_locale()
	GameState.set_setting("locale", loc)
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_sync_audio_buttons()


func _on_reset_step1_open() -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_reset_start_btn.visible = false
	_reset_step1_box.visible = true
	_reset_step2_box.visible = false


func _on_reset_step2_open() -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_reset_step1_box.visible = false
	_reset_step2_box.visible = true
	_reset_input.text = ""
	_reset_final_btn.disabled = true


func _on_reset_input_changed(new_text: String) -> void:
	var norm: String = new_text.strip_edges().replace("ı", "I").replace("İ", "I").to_upper()
	_reset_final_btn.disabled = (norm != CONFIRM_KEYWORD)


func _on_reset_confirmed() -> void:
	if _reset_final_btn.disabled:
		return
	SaveManager.delete_save()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	_reset_confirm_flow()
	_status_lbl.text = "Kayıt sıfırlandı (Bölüm 1)."
	state_changed.emit()


func _on_dev_boost() -> void:
	if not _dev_tools_enabled or not GameState.dev_grant_test_pack():
		return
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	_status_lbl.text = "Test paketi eklendi (+50.000 Altın, +200 Elmas)."
	state_changed.emit()


func _on_dev_unlock_all() -> void:
	if not _dev_tools_enabled or not GameState.dev_unlock_all_stages():
		return
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	_status_lbl.text = "Tüm bölümler açıldı."
	state_changed.emit()


func _on_dev_jump() -> void:
	if not _dev_tools_enabled:
		return
	var target: int = int(_jump_spin.value)
	if not GameState.dev_jump_to_stage(target):
		return
	SaveManager.save_game()
	AudioManager.play_sfx("ui_click", -3.0, 0.04)
	close()
	jump_to_stage_requested.emit(target)
