class_name SkillSlotButton
extends Button

const FRAME_TEX_PATH := "res://assets/ui/v2_hud/hud_skill_slot.png"
const LEGACY_FRAME_TEX_PATH := "res://assets/ui/hud/hud_skill_slot.png"

var _skill_id: String = ""
var _skill_element: String = "wind"
var _mana_cost: int = 30
var _cd_left: float = 0.0
var _cd_total: float = 8.0
var _has_enough_mana: bool = true
var _can_cast: bool = true
var _is_aiming: bool = false
var _icon_tex: Texture2D = null
var _frame_tex: Texture2D = null
var _pulse_time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(128, 128)
	flat = true
	text = ""
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ResourceLoader.exists(FRAME_TEX_PATH):
		_frame_tex = load(FRAME_TEX_PATH) as Texture2D
	elif ResourceLoader.exists(LEGACY_FRAME_TEX_PATH):
		_frame_tex = load(LEGACY_FRAME_TEX_PATH) as Texture2D


func configure_skill(skill: Dictionary) -> void:
	_skill_id = str(skill.get("id", ""))
	_skill_element = str(skill.get("element", "wind"))
	_mana_cost = int(round(float(skill.get("mana", 30.0))))
	_cd_total = maxf(0.1, float(skill.get("cooldown", 8.0)))
	var v2_icon_path: String = "res://assets/ui/v2_hud/%s.png" % _skill_id
	var icon_path: String = v2_icon_path if ResourceLoader.exists(v2_icon_path) else ("res://assets/icons/skills/%s.png" % _skill_id)
	_icon_tex = load(icon_path) as Texture2D if ResourceLoader.exists(icon_path) else null
	tooltip_text = "%s (%d Mana)" % [str(skill.get("name", _skill_id)), _mana_cost]
	queue_redraw()


func update_slot_state(cd_left: float, cd_total: float, current_mana: float, enabled: bool, aiming: bool = false) -> void:
	_cd_left = maxf(0.0, cd_left)
	_cd_total = maxf(0.1, cd_total)
	_is_aiming = aiming
	_has_enough_mana = current_mana >= float(_mana_cost)
	var on_cd: bool = _cd_left > 0.05
	_can_cast = enabled and not on_cd and _has_enough_mana
	disabled = not _can_cast
	queue_redraw()


func get_cooldown_ratio() -> float:
	return clampf(_cd_left / maxf(0.1, _cd_total), 0.0, 1.0)


func is_mana_starved() -> bool:
	return not _has_enough_mana


func has_text_countdown() -> bool:
	return false


func _process(delta: float) -> void:
	if _can_cast or _is_aiming:
		_pulse_time += delta * 3.0
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var outer_r: float = minf(size.x, size.y) * 0.46
	var inner_r: float = outer_r * 0.78
	var elem_col: Color = _element_color(_skill_element)

	draw_circle(center + Vector2(0.0, 5.0), outer_r + 2.0, Color(0.0, 0.0, 0.0, 0.55))

	if _is_aiming:
		draw_circle(center, outer_r + 6.0, Color(elem_col.r, elem_col.g, elem_col.b, 0.44))
	elif _can_cast:
		var glow_a: float = 0.14 + 0.09 * sin(_pulse_time)
		draw_circle(center, outer_r + 3.0, Color(elem_col.r, elem_col.g, elem_col.b, glow_a))

	var grey_frame: Color = Color(0.48, 0.50, 0.54, 0.92) if not _has_enough_mana else Color(0.72, 0.72, 0.76, 1.0)
	if _frame_tex != null:
		draw_texture_rect(_frame_tex, Rect2(Vector2.ZERO, size), false, Color.WHITE if _can_cast else grey_frame)
	else:
		draw_circle(center, inner_r + 2.0, Color(0.07, 0.06, 0.08, 0.96))
		var rim_col: Color = Color(0.76, 0.60, 0.30, 1.0) if _can_cast else Color(0.42, 0.42, 0.46, 1.0)
		draw_arc(center, outer_r, 0.0, TAU, 48, Color(0.12, 0.09, 0.07, 1.0), 8.0, true)
		draw_arc(center, outer_r, 0.0, TAU, 48, rim_col, 4.0, true)
		draw_arc(center, inner_r + 1.0, 0.0, TAU, 40, Color(0.24, 0.19, 0.14, 0.95), 2.0, true)

	if _icon_tex != null:
		var icon_sz: float = inner_r * 1.42
		var icon_rect := Rect2(center - Vector2(icon_sz, icon_sz) * 0.5, Vector2(icon_sz, icon_sz))
		var icon_mod: Color = Color.WHITE if _can_cast else (Color(0.32, 0.33, 0.38, 0.85) if not _has_enough_mana else Color(0.62, 0.64, 0.70, 0.92))
		draw_texture_rect(_icon_tex, icon_rect, false, icon_mod)
	else:
		draw_circle(center, inner_r * 0.62, elem_col if _can_cast else Color(0.35, 0.36, 0.40, 0.90))

	# UX_FLOW §3.2: Radial pie sweep cooldown fill (no numeric text countdown)
	if _cd_left > 0.05:
		var remaining: float = get_cooldown_ratio()
		var ready_frac: float = 1.0 - remaining
		var sweep_start: float = -PI * 0.5 + TAU * ready_frac
		var sweep_end: float = -PI * 0.5 + TAU
		_draw_radial_wedge(center, inner_r * 0.96, sweep_start, sweep_end, Color(0.02, 0.02, 0.05, 0.76))
		draw_arc(center, outer_r - 5.0, -PI * 0.5, sweep_start, 40, Color(0.98, 0.82, 0.32, 0.98), 4.8, true)
	elif not _has_enough_mana:
		draw_circle(center, inner_r * 0.95, Color(0.14, 0.16, 0.22, 0.52))
	elif _can_cast:
		draw_arc(center, outer_r - 5.0, 0.0, TAU, 40, Color(0.95, 0.78, 0.34, 0.48), 2.4, true)

	# Compact bottom mana cost pill
	var font: Font = ThemeDB.fallback_font
	var pill_w: float = 58.0
	var pill_h: float = 32.0
	var pill_rect := Rect2(center.x - pill_w * 0.5, size.y - pill_h - 1.0, pill_w, pill_h)
	var pill_bg: Color = Color(0.08, 0.24, 0.48, 0.96) if _has_enough_mana else Color(0.45, 0.12, 0.14, 0.96)
	draw_rect(pill_rect, pill_bg, true)
	draw_rect(pill_rect, Color(0.82, 0.68, 0.34, 0.95), false, 1.8)
	var mana_txt: String = str(_mana_cost)
	var msize: Vector2 = font.get_string_size(mana_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
	var mpos := Vector2(center.x - msize.x * 0.5, pill_rect.end.y - 7.0)
	draw_string_outline(font, mpos, mana_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 3, Color(0.02, 0.02, 0.05, 0.95))
	draw_string(font, mpos, mana_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.82, 0.95, 1.0, 1.0) if _has_enough_mana else Color(1.0, 0.65, 0.65, 1.0))


func _draw_radial_wedge(center: Vector2, radius: float, start_ang: float, end_ang: float, col: Color) -> void:
	var span: float = end_ang - start_ang
	if span <= 0.01:
		return
	var steps: int = clampi(int(ceil(span / (TAU / 36.0))), 3, 40)
	var pts := PackedVector2Array()
	pts.append(center)
	for i in range(steps + 1):
		var a: float = lerpf(start_ang, end_ang, float(i) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, col)


func _element_color(elem: String) -> Color:
	match elem:
		"fire": return Color(1.0, 0.48, 0.16, 1.0)
		"water": return Color(0.36, 0.80, 1.0, 1.0)
		"earth": return Color(0.48, 0.88, 0.40, 1.0)
		"wind": return Color(0.45, 0.94, 1.0, 1.0)
		_: return Color(0.85, 0.55, 1.0, 1.0)
