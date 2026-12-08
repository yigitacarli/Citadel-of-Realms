class_name BattleHud
extends Control

signal menu_requested
signal audio_toggled(enabled: bool)
signal speed_toggled(speed_mult: float)

const GOLD_ICON_PATH := "res://assets/icons/materials/currency_gold.png"
const GEM_ICON_PATH := "res://assets/icons/materials/currency_gems.png"
const MEDALLION_NORMAL := preload("res://assets/ui/v1_kit/hud_medallion_normal.png")
const MEDALLION_ACTIVE := preload("res://assets/ui/v1_kit/hud_medallion_active.png")
const MEDALLION_INSET := 22.0
const MEDALLION_INK := Color("efd7a3")
const CREST_ORB_PATH := "res://assets/ui/hud/hud_crest_orb.png"
const BOSS_EMBLEM_PATH := "res://assets/ui/hud/hud_wave_boss_emblem.png"

const SkillSlotScript = preload("res://scenes/battle/skill_slot_button.gd")

var skill_buttons: Array[Button] = []
var displayed_gold: int = 0
var displayed_gems: int = 0

var _gold_lbl: Label = null
var _gem_lbl: Label = null
var _stage_lbl: Label = null
var _wave_sub_lbl: Label = null
var _wave_progress_ratio: float = 0.0
var _display_wave_ratio: float = 0.0
var _wave_bar_node: Control = null

var _hp_cur: float = 200.0
var _hp_display: float = 200.0
var _hp_trail: float = 200.0
var _hp_max: float = 200.0
var _mana_cur: float = 100.0
var _mana_display: float = 100.0
var _mana_max: float = 100.0
var _bars_canvas: Control = null
var _bar_frame: StyleBoxTexture = FortressStyle.nine_slice("bar_frame", FortressStyle.BAR_MARGIN, 0.0, 0.0)

var _sound_btn: Button = null
var _speed_btn: Button = null
var _speed_mult: float = 1.0
var _boss_emblem_tex: Texture2D = null
var _crest_orb_tex: Texture2D = null
var _boss_bar_canvas: Control = null
var _boss_bar_visible: bool = false
var _boss_bar_name: String = ""
var _boss_bar_hp: float = 0.0
var _boss_bar_max: float = 1.0
var _boss_bar_phase: int = 1
var _boss_bar_charging: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(BOSS_EMBLEM_PATH):
		_boss_emblem_tex = load(BOSS_EMBLEM_PATH) as Texture2D
	if ResourceLoader.exists(CREST_ORB_PATH):
		_crest_orb_tex = load(CREST_ORB_PATH) as Texture2D
	_build_top_bar()
	_build_boss_bar()
	_build_bottom_left_status()
	_build_bottom_right_skills()


func _process(delta: float) -> void:
	var bars_dirty: bool = false
	if absf(_hp_display - _hp_cur) > 0.15:
		_hp_display = lerpf(_hp_display, _hp_cur, minf(1.0, delta * 12.0))
		bars_dirty = true
	else:
		_hp_display = _hp_cur
	if _hp_trail > _hp_cur:
		_hp_trail = move_toward(_hp_trail, _hp_cur, maxf(45.0, (_hp_trail - _hp_cur) * 3.2) * delta)
		bars_dirty = true
	elif _hp_trail < _hp_cur:
		_hp_trail = _hp_cur
	if absf(_mana_display - _mana_cur) > 0.15:
		_mana_display = lerpf(_mana_display, _mana_cur, minf(1.0, delta * 10.0))
		bars_dirty = true
	else:
		_mana_display = _mana_cur
	if bars_dirty and _bars_canvas != null:
		_bars_canvas.queue_redraw()
	if absf(_display_wave_ratio - _wave_progress_ratio) > 0.001:
		_display_wave_ratio = lerpf(_display_wave_ratio, _wave_progress_ratio, minf(1.0, delta * 7.5))
		if _wave_bar_node != null:
			_wave_bar_node.queue_redraw()
	else:
		_display_wave_ratio = _wave_progress_ratio


func set_currencies(gold_val: int, gem_val: int) -> void:
	displayed_gold = gold_val
	displayed_gems = gem_val
	if _gold_lbl != null:
		_gold_lbl.text = FortressStyle.format_int(gold_val)
	if _gem_lbl != null:
		_gem_lbl.text = FortressStyle.format_int(gem_val)


func set_stage_title(title_text: String, sub_text: String = "") -> void:
	if _stage_lbl != null:
		_stage_lbl.text = title_text
	if _wave_sub_lbl != null and not sub_text.is_empty():
		_wave_sub_lbl.text = sub_text


func set_wave_progress(ratio_0_to_1: float) -> void:
	_wave_progress_ratio = clampf(ratio_0_to_1, 0.0, 1.0)
	if _wave_bar_node != null:
		_wave_bar_node.queue_redraw()


func set_boss_bar(boss_name: String, cur_hp: int, max_hp_val: int, phase_num: int = 1, charging: bool = false) -> void:
	_boss_bar_visible = max_hp_val > 0 and cur_hp > 0
	_boss_bar_name = boss_name
	_boss_bar_hp = float(maxi(0, cur_hp))
	_boss_bar_max = float(maxi(1, max_hp_val))
	_boss_bar_phase = maxi(1, phase_num)
	_boss_bar_charging = charging
	if _stage_lbl != null:
		_stage_lbl.visible = not _boss_bar_visible
	if _boss_bar_canvas != null:
		_boss_bar_canvas.visible = _boss_bar_visible
		_boss_bar_canvas.queue_redraw()


func hide_boss_bar() -> void:
	_boss_bar_visible = false
	if _stage_lbl != null:
		_stage_lbl.visible = true
	if _boss_bar_canvas != null:
		_boss_bar_canvas.visible = false


func is_boss_bar_visible() -> bool:
	return _boss_bar_visible


func _build_boss_bar() -> void:
	_boss_bar_canvas = Control.new()
	_boss_bar_canvas.name = "BossHpBarCanvas"
	_boss_bar_canvas.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar_canvas.offset_left = -280
	_boss_bar_canvas.offset_right = 280
	_boss_bar_canvas.offset_top = 8
	_boss_bar_canvas.offset_bottom = 90
	_boss_bar_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar_canvas.visible = false
	_boss_bar_canvas.draw.connect(_draw_boss_hp_bar)
	add_child(_boss_bar_canvas)


func _draw_boss_hp_bar() -> void:
	if not _boss_bar_visible or _boss_bar_canvas == null:
		return
	var c: Control = _boss_bar_canvas
	var r := Rect2(8.0, 38.0, 544.0, 36.0)
	var ratio: float = clampf(_boss_bar_hp / _boss_bar_max, 0.0, 1.0)
	var fill_col: Color = Color(0.86, 0.24, 0.14, 1.0) if _boss_bar_phase >= 2 else Color(0.72, 0.13, 0.20, 1.0)
	var hi_col: Color = Color(1.0, 0.58, 0.28, 0.85) if _boss_bar_phase >= 2 else Color(0.96, 0.40, 0.42, 0.80)
	var title: String = _boss_bar_name
	if _boss_bar_phase >= 2:
		title += " · AŞAMA 2"
	if _boss_bar_charging:
		title += " · ⚠ SALDIRI"
	var font: Font = FortressStyle.title_font()
	var tsize: Vector2 = font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
	var tx: float = (560.0 - tsize.x) * 0.5
	c.draw_string_outline(font, Vector2(tx, 28.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 5, Color(0.04, 0.02, 0.01, 0.96))
	c.draw_string(font, Vector2(tx, 28.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.78, 0.34) if _boss_bar_charging else Color(0.98, 0.91, 0.74))
	_draw_sleek_bar(c, r, ratio, ratio, fill_col, hi_col, "%d / %d" % [int(round(_boss_bar_hp)), int(round(_boss_bar_max))], 24)


func set_speed_indicator(mult: float) -> void:
	_speed_mult = 2.0 if mult >= 1.5 else 1.0
	if _speed_btn != null:
		_speed_btn.text = "2×" if _speed_mult >= 1.5 else "1×"
		var active_2x: bool = _speed_mult >= 1.5
		_speed_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if active_2x else Color(0.95, 0.90, 0.78))
		_apply_medallion_style(_speed_btn, active_2x)


func _apply_medallion_style(btn: Button, active: bool) -> void:
	var normal := StyleBoxTexture.new()
	normal.texture = MEDALLION_ACTIVE if active else MEDALLION_NORMAL
	normal.set_expand_margin_all(-MEDALLION_INSET)
	var hover := normal.duplicate() as StyleBoxTexture
	hover.modulate_color = Color(1.10, 1.10, 1.10)
	var pressed := normal.duplicate() as StyleBoxTexture
	pressed.texture = MEDALLION_ACTIVE
	pressed.modulate_color = Color(0.88, 0.88, 0.88)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func set_hp_values(cur_hp: float, max_hp_val: float) -> void:
	var first_sync: bool = not is_equal_approx(_hp_max, maxf(1.0, max_hp_val))
	_hp_max = maxf(1.0, max_hp_val)
	if cur_hp > _hp_cur or first_sync:
		_hp_trail = cur_hp
	if first_sync:
		_hp_display = clampf(cur_hp, 0.0, _hp_max)
	_hp_cur = clampf(cur_hp, 0.0, _hp_max)
	if _bars_canvas != null:
		_bars_canvas.queue_redraw()


func set_mana_values(cur_mana: float, max_mana_val: float) -> void:
	var first_sync: bool = not is_equal_approx(_mana_max, maxf(1.0, max_mana_val))
	_mana_max = maxf(1.0, max_mana_val)
	_mana_cur = clampf(cur_mana, 0.0, _mana_max)
	if first_sync:
		_mana_display = _mana_cur
	if _bars_canvas != null:
		_bars_canvas.queue_redraw()


func _build_top_bar() -> void:
	var left_row := HBoxContainer.new()
	left_row.position = Vector2(22, 16)
	left_row.add_theme_constant_override("separation", 14)
	left_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_row)

	var pause_btn := _make_medallion_button()
	pause_btn.name = "BattlePauseButton"
	_apply_medallion_style(pause_btn, false)
	pause_btn.draw.connect(func() -> void:
		var center: Vector2 = pause_btn.size * 0.5
		pause_btn.draw_rect(Rect2(center + Vector2(-14, -16), Vector2(9, 32)), MEDALLION_INK)
		pause_btn.draw_rect(Rect2(center + Vector2(5, -16), Vector2(9, 32)), MEDALLION_INK)
	)
	pause_btn.tooltip_text = "Duraklat"
	pause_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		menu_requested.emit()
	)
	left_row.add_child(pause_btn)

	_sound_btn = _make_medallion_button()
	_sound_btn.name = "BattleSoundButton"
	_sound_btn.draw.connect(_draw_sound_icon)
	_refresh_sound_btn(AudioManager.sfx_enabled)
	_sound_btn.tooltip_text = "Sesi aç veya kapat"
	_sound_btn.pressed.connect(func() -> void:
		var next_state: bool = not AudioManager.sfx_enabled
		AudioManager.set_audio_enabled(next_state)
		_refresh_sound_btn(next_state)
		audio_toggled.emit(next_state)
		if next_state:
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
	)
	left_row.add_child(_sound_btn)

	var currency_row := HBoxContainer.new()
	currency_row.position = left_row.position + Vector2(FortressStyle.TOUCH_TARGET_SIZE * 2.0 + 28.0, 48.0)
	currency_row.add_theme_constant_override("separation", 14)
	currency_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(currency_row)
	var gold_pair := _make_currency_pill(GOLD_ICON_PATH, Color(1.0, 0.88, 0.36))
	_gold_lbl = gold_pair["label"] as Label
	currency_row.add_child(gold_pair["node"] as Control)

	var gem_pair := _make_currency_pill(GEM_ICON_PATH, Color(0.55, 0.88, 1.0))
	_gem_lbl = gem_pair["label"] as Label
	currency_row.add_child(gem_pair["node"] as Control)

	# Centered top stage title
	_stage_lbl = Label.new()
	_stage_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_stage_lbl.offset_left = 480
	_stage_lbl.offset_right = -480
	_stage_lbl.offset_top = 12
	_stage_lbl.offset_bottom = 60
	_stage_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_lbl.add_theme_font_override("font", FortressStyle.title_font())
	_stage_lbl.add_theme_font_size_override("font_size", 36)
	_stage_lbl.add_theme_color_override("font_color", Color(0.98, 0.91, 0.72))
	_stage_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.96))
	_stage_lbl.add_theme_constant_override("outline_size", 7)
	add_child(_stage_lbl)

	# Top-right sword wave progress bar
	var right_box := VBoxContainer.new()
	right_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_box.offset_left = -430
	right_box.offset_right = -24
	right_box.offset_top = 14
	right_box.offset_bottom = 86
	right_box.add_theme_constant_override("separation", 2)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_box)

	_wave_bar_node = Control.new()
	_wave_bar_node.custom_minimum_size = Vector2(400, 44)
	_wave_bar_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_bar_node.draw.connect(_draw_sword_wave_bar)
	right_box.add_child(_wave_bar_node)

	_wave_sub_lbl = Label.new()
	_wave_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_sub_lbl.add_theme_font_override("font", FortressStyle.body_font())
	_wave_sub_lbl.add_theme_font_size_override("font_size", 28)
	_wave_sub_lbl.add_theme_color_override("font_color", Color(0.94, 0.88, 0.72))
	_wave_sub_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	_wave_sub_lbl.add_theme_constant_override("outline_size", 5)
	right_box.add_child(_wave_sub_lbl)

	# Battle speed toggle retired from HUD per owner design decision (kept hidden for optional future use).
	_speed_btn = _make_medallion_button()
	_speed_btn.name = "SpeedButton"
	_speed_btn.visible = false
	_speed_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_speed_btn.offset_left = -24.0 - FortressStyle.TOUCH_TARGET_SIZE
	_speed_btn.offset_right = -24
	_speed_btn.offset_top = 108
	_speed_btn.offset_bottom = 108.0 + FortressStyle.TOUCH_TARGET_SIZE
	set_speed_indicator(_speed_mult)
	add_child(_speed_btn)


func _build_bottom_left_status() -> void:
	_bars_canvas = Control.new()
	_bars_canvas.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bars_canvas.offset_left = 20
	_bars_canvas.offset_right = 500
	_bars_canvas.offset_top = -132
	_bars_canvas.offset_bottom = -14
	_bars_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars_canvas.draw.connect(_draw_bottom_left_bars)
	add_child(_bars_canvas)


func _build_bottom_right_skills() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	row.offset_left = -456
	row.offset_right = -24
	row.offset_top = -148
	row.offset_bottom = -14
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	skill_buttons.clear()
	for i in range(3):
		var slot: Button = SkillSlotScript.new() as Button
		slot.name = "SkillSlot%d" % i
		row.add_child(slot)
		skill_buttons.append(slot)


func _draw_sword_wave_bar() -> void:
	var c: Control = _wave_bar_node
	var bar_rect := Rect2(14.0, 10.0, 338.0, 26.0)
	c.draw_style_box(_bar_frame, bar_rect)
	var fill_area: Rect2 = bar_rect.grow(-5.0)
	var fill_w: float = fill_area.size.x * clampf(_display_wave_ratio, 0.0, 1.0)
	if fill_w > 1.0:
		_draw_shaded_bar_fill(c, Rect2(fill_area.position, Vector2(fill_w, fill_area.size.y)), Color(0.76, 0.52, 0.18, 1.0), Color(0.96, 0.80, 0.42, 0.92), Color(0.46, 0.28, 0.08, 0.85))

	# Boss crest anchoring right end of unified stone-and-bronze wave bar
	var gx: float = bar_rect.end.x + 2.0
	var cy: float = bar_rect.get_center().y
	if _boss_emblem_tex != null:
		c.draw_texture_rect(_boss_emblem_tex, Rect2(gx - 18.0, cy - 22.0, 44.0, 44.0), false)
	else:
		c.draw_circle(Vector2(gx + 14.0, cy), 16.0, Color(0.14, 0.10, 0.09, 0.96))
		c.draw_arc(Vector2(gx + 14.0, cy), 16.0, 0.0, TAU, 24, Color(0.80, 0.62, 0.34, 1.0), 2.5, true)


func _draw_bottom_left_bars() -> void:
	var c: Control = _bars_canvas
	var orb_center := Vector2(54.0, 56.0)
	var orb_r: float = 48.0
	var bar_x: float = 94.0

	# HP and mana share the recessed HUD frame with smooth painterly shaded fills.
	var hp_w: float = 330.0
	var hp_h: float = 37.0
	var hp_y: float = 19.0
	_draw_sleek_bar(c, Rect2(bar_x, hp_y, hp_w, hp_h), _hp_display / _hp_max, _hp_trail / _hp_max, Color(0.68, 0.14, 0.15, 1.0), Color(0.92, 0.38, 0.26, 0.88), "Sur %d / %d" % [int(round(_hp_cur)), int(round(_hp_max))], 26)

	# Mana bar tucked directly underneath
	var mp_w: float = 286.0
	var mp_h: float = 32.0
	var mp_y: float = hp_y + hp_h + 7.0
	_draw_sleek_bar(c, Rect2(bar_x, mp_y, mp_w, mp_h), _mana_display / _mana_max, _mana_display / _mana_max, Color(0.16, 0.42, 0.72, 1.0), Color(0.42, 0.72, 0.96, 0.82), "Mana %d / %d" % [int(floor(_mana_cur)), int(round(_mana_max))], 24)

	# Circular Fortress Crest / Crystal Medallion anchoring left side
	c.draw_circle(orb_center + Vector2(0.0, 4.0), orb_r + 2.0, Color(0.0, 0.0, 0.0, 0.55))
	if _crest_orb_tex != null:
		c.draw_texture_rect(_crest_orb_tex, Rect2(orb_center - Vector2(orb_r, orb_r), Vector2(orb_r * 2.0, orb_r * 2.0)), false)
	else:
		c.draw_circle(orb_center, orb_r, Color(0.09, 0.10, 0.15, 0.98))
		c.draw_circle(orb_center, orb_r * 0.68, Color(0.16, 0.46, 0.88, 0.95))
		c.draw_circle(orb_center + Vector2(-6.0, -7.0), orb_r * 0.28, Color(0.65, 0.92, 1.0, 0.82))
		c.draw_arc(orb_center, orb_r, 0.0, TAU, 36, Color(0.12, 0.09, 0.07, 1.0), 7.0, true)
		c.draw_arc(orb_center, orb_r, 0.0, TAU, 36, Color(0.82, 0.66, 0.32, 1.0), 3.4, true)


func _draw_shaded_bar_fill(c: Control, r: Rect2, mid_col: Color, top_hi: Color, bot_shadow: Color) -> void:
	if r.size.x <= 1.0 or r.size.y <= 1.0:
		return
	var bands: int = 5
	var band_h: float = r.size.y / float(bands)
	for i in range(bands):
		var t: float = float(i) / float(bands - 1)
		var col: Color = top_hi.lerp(mid_col, t * 2.0) if t < 0.5 else mid_col.lerp(bot_shadow, (t - 0.5) * 2.0)
		c.draw_rect(Rect2(r.position.x, r.position.y + float(i) * band_h, r.size.x, band_h + 0.6), col)
	# Crisp soft warm lip on top edge + subtle glow on leading right edge
	c.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color(top_hi.r, top_hi.g, top_hi.b, 0.55))
	c.draw_rect(Rect2(r.end.x - 3.0, r.position.y + 1.0, 3.0, maxf(1.0, r.size.y - 2.0)), Color(1.0, 0.95, 0.82, 0.42))


func _draw_sleek_bar(c: Control, r: Rect2, ratio: float, trail_ratio: float, fill_col: Color, hi_col: Color, label_txt: String, font_sz: int) -> void:
	c.draw_style_box(_bar_frame, r)
	var fill_area: Rect2 = r.grow(-6.0)
	if trail_ratio > ratio + 0.005:
		c.draw_rect(Rect2(fill_area.position, Vector2(fill_area.size.x * clampf(trail_ratio, 0.0, 1.0), fill_area.size.y)), Color(0.96, 0.80, 0.46, 0.80))
	var fw: float = fill_area.size.x * clampf(ratio, 0.0, 1.0)
	if fw > 1.0:
		_draw_shaded_bar_fill(c, Rect2(fill_area.position, Vector2(fw, fill_area.size.y)), fill_col, hi_col, fill_col.darkened(0.38))
	var font: Font = FortressStyle.body_font()
	var tsize: Vector2 = font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, font_sz)
	var baseline: float = (font.get_ascent(font_sz) - font.get_descent(font_sz)) * 0.5
	var tpos := Vector2(r.position.x + (r.size.x - tsize.x) * 0.5, r.get_center().y + baseline)
	c.draw_string_outline(font, tpos, label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 4, Color(0.02, 0.02, 0.04, 0.96))
	c.draw_string(font, tpos, label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color(0.98, 0.96, 0.90, 1.0))


func _make_medallion_button() -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2.ONE * FortressStyle.TOUCH_TARGET_SIZE
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FortressStyle.title_font())
	btn.add_theme_font_size_override("font_size", 32)
	btn.add_theme_color_override("font_hover_color", MEDALLION_INK)
	btn.add_theme_color_override("font_pressed_color", MEDALLION_INK)
	return btn


func _refresh_sound_btn(enabled: bool) -> void:
	if _sound_btn == null:
		return
	_apply_medallion_style(_sound_btn, enabled)
	_sound_btn.queue_redraw()


func _draw_sound_icon() -> void:
	var center: Vector2 = _sound_btn.size * 0.5
	var speaker := PackedVector2Array([
		center + Vector2(-19, -7), center + Vector2(-11, -7), center + Vector2(0, -15),
		center + Vector2(0, 15), center + Vector2(-11, 7), center + Vector2(-19, 7),
	])
	_sound_btn.draw_colored_polygon(speaker, MEDALLION_INK)
	if AudioManager.sfx_enabled:
		_sound_btn.draw_arc(center, 10.0, -0.85, 0.85, 12, MEDALLION_INK, 3.0, true)
		_sound_btn.draw_arc(center, 18.0, -0.85, 0.85, 12, MEDALLION_INK, 3.0, true)
	else:
		_sound_btn.draw_line(center + Vector2(7, -6), center + Vector2(19, 6), MEDALLION_INK, 3.0, true)
		_sound_btn.draw_line(center + Vector2(19, -6), center + Vector2(7, 6), MEDALLION_INK, 3.0, true)


func _make_currency_pill(icon_path: String, text_col: Color) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path) as Texture2D
		icon.custom_minimum_size = Vector2(42, 42)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(icon)
	var lbl := Label.new()
	lbl.text = "0"
	lbl.add_theme_font_override("font", FortressStyle.body_font())
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.96))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)
	return {"node": hbox, "label": lbl}
