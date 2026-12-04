class_name CampaignArt
extends RefCounted

const ART_DIR := "res://assets/ui/campaign/"
const FOREST_VISTA := preload("res://assets/ui/menu_bg.png")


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
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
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
	var icon := stage_icon(stage_id, unlocked, size.y - 32.0)
	icon.name = "Medallion"
	content.add_child(icon)
	if selected:
		_highlight_medallion(icon)
	var number_color := Color("ffdf8f") if selected else Color("f7e9cf")
	var number := FortressStyle.label(str(stage_id), 24, number_color, false, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(number)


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
