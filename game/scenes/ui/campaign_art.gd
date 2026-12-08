class_name CampaignArt
extends RefCounted

const ART_DIR := "res://assets/ui/campaign/"
const FOREST_VISTA := preload("res://assets/ui/menu_bg.png")
const RULE_LABELS := {
	"elites_in_pool": "Elit düşmanlar",
	"cross_realm_mix": "Diğer diyarlardan düşmanlar",
	"boss_phase2_all": "Bosslar ikinci aşamaya geçer",
	"shielded_variants": "Kalkanlı düşmanlar",
	"fog": "Sınırlı görüş",
	"haste": "Hızlı düşmanlar",
	"regen_aura": "Can yenileyen düşmanlar",
	"long_range": "Uzun menzilli düşmanlar",
}


static func vista(realm_id: String) -> Texture2D:
	var path: String = ART_DIR + "vistas/%s.webp" % realm_id
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return FOREST_VISTA


static func realm_panel(realm_id: String) -> Texture2D:
	var path: String = ART_DIR + "panels/%s.webp" % realm_id
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return vista(realm_id)


static func set_backdrop(backdrop: TextureRect, texture: Texture2D) -> void:
	backdrop.texture = texture
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func decorate_stage_button(button: Button, stage_id: int, unlocked: bool, selected: bool, size: Vector2) -> void:
	FortressStyle.button(button, selected, size)
	button.flat = true
	button.tooltip_text = "Bölüm %d" % stage_id if unlocked else "Bölüm %d • Kilitli" % stage_id
	if not unlocked:
		button.modulate = Color(0.70, 0.73, 0.79, 0.90)

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 0)
	button.add_child(content)
	var icon := stage_icon(stage_id, unlocked, size.y - 40.0)
	icon.name = "Medallion"
	content.add_child(icon)
	if selected:
		_highlight_medallion(icon)
	var number_color := Color("ffdf8f") if selected else Color("f7e9cf")
	var number := FortressStyle.label(str(stage_id), 34, number_color)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(number)


static func style_cycle_picker(picker: OptionButton) -> void:
	FortressStyle.touch_button(picker, false, 310.0, 26)
	var choices: PopupMenu = picker.get_popup()
	choices.add_theme_stylebox_override("panel", FortressStyle.nine_slice("panel_inset", FortressStyle.PANEL_INSET_MARGIN, 22.0, 16.0))
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.23, 0.17, 0.10)
	hover.border_color = Color(0.70, 0.51, 0.27)
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(6)
	choices.add_theme_stylebox_override("hover", hover)
	choices.add_theme_constant_override("v_separation", 120)
	choices.add_theme_font_override("font", FortressStyle.body_font())
	choices.add_theme_font_size_override("font_size", 29)


static func cycle_rule_text(rules: Array) -> String:
	var names: PackedStringArray = []
	for rule in rules:
		if RULE_LABELS.has(rule):
			names.append(RULE_LABELS[rule])
	return "Her diyarın son bölümünde bir boss var." if names.is_empty() else "  •  ".join(names)


static func stage_icon(stage_id: int, unlocked: bool, size: float) -> TextureRect:
	return _icon(_stage_icon_id(stage_id, unlocked), size)


static func stars(earned: int, size: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(3):
		var star := _icon("star", size)
		if i >= earned:
			star.self_modulate = Color(0.56, 0.59, 0.68, 0.46)
		row.add_child(star)
	return row


static func _highlight_medallion(icon: TextureRect) -> void:
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(2)
	style.set_corner_radius_all(int(icon.custom_minimum_size.x * 0.5))
	style.border_color = Color("ffd68b")
	style.shadow_color = Color(1.0, 0.64, 0.21, 0.42)
	style.shadow_size = 7
	ring.add_theme_stylebox_override("panel", style)
	icon.add_child(ring)
	FortressStyle.attach_glow_pulse(ring, Color(0.88, 0.84, 0.75), Color(1.09, 1.04, 0.95), 1.4)


static func _stage_icon_id(stage_id: int, unlocked: bool) -> String:
	if not unlocked:
		return "locked"
	var address: Dictionary = StageGenerator.get_stage_address(stage_id)
	if bool(address.get("is_siege", false)):
		return "siege"
	if bool(address.get("is_big_boss", false)):
		return "big_boss"
	if bool(address.get("is_boss", false)):
		return "boss"
	return "normal"


static func _icon(id: String, size: float) -> TextureRect:
	var icon: TextureRect = FortressStyle.icon(ART_DIR + "icons/%s.png" % id, Vector2(size, size))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
