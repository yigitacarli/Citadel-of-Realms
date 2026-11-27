extends RefCounted
class_name FortressStyle

const KIT := "res://assets/ui/kit/"
const MAT_DIR := "res://assets/icons/materials/"

const RARITY_COLORS := {
	"common": Color(0.76, 0.80, 0.86),
	"rare": Color(0.42, 0.80, 1.0),
	"epic": Color(0.84, 0.56, 1.0),
	"legendary": Color(1.0, 0.82, 0.34),
}

const RARITY_NAMES := {
	"common": "YAYGIN",
	"rare": "NADİR",
	"epic": "EPİK",
	"legendary": "EFSANEVİ",
}

const ELEMENT_NAMES := {
	"none": "Fiziksel",
	"wind": "Rüzgâr",
	"earth": "Toprak",
	"water": "Buz / Su",
	"fire": "Ateş",
}


static func nine_slice(file: String, margin: float, pad_h: float = 16.0, pad_v: float = 14.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(KIT + file + ".png") as Texture2D
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(side, margin)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


static func exact_box(file: String, pad_h: float = 14.0, pad_v: float = 12.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(KIT + file + ".png") as Texture2D
	s.modulate_color = tint
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


static func sub_panel(node: PanelContainer, pad_h: float = 18.0, pad_v: float = 16.0) -> void:
	node.add_theme_stylebox_override("panel", nine_slice("panel_sub", 42.0, pad_h, pad_v))


static func main_panel_square(node: PanelContainer, pad: float = 34.0) -> void:
	node.add_theme_stylebox_override("panel", exact_box("panel_main", pad, pad))


static func card_frame(rarity: String, selected: bool = false, size: Vector2 = Vector2(204, 255)) -> PanelContainer:
	var valid: String = rarity if rarity in ["common", "rare", "epic", "legendary"] else "common"
	var p := PanelContainer.new()
	p.custom_minimum_size = size
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tint: Color = Color(1.18, 1.15, 1.08, 1.0) if selected else Color.WHITE
	p.add_theme_stylebox_override("panel", exact_box("card_" + valid, 16.0, 22.0, tint))
	return p


static func button(node: Button, gold: bool = false, min_size: Vector2 = Vector2(180, 54), font_size: int = 18) -> void:
	var stem: String = "btn_gold_" if gold else "btn_stone_"
	node.custom_minimum_size = min_size
	node.add_theme_stylebox_override("normal", exact_box(stem + "normal", 14.0, 8.0, Color.WHITE))
	node.add_theme_stylebox_override("hover", exact_box(stem + "normal", 14.0, 8.0, Color(1.14, 1.12, 1.06)))
	node.add_theme_stylebox_override("pressed", exact_box(stem + "pressed", 14.0, 8.0, Color.WHITE))
	node.add_theme_stylebox_override("disabled", exact_box(stem + "pressed", 14.0, 8.0, Color(0.58, 0.58, 0.62, 0.85)))
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", Color(0.99, 0.96, 0.88))
	node.add_theme_color_override("font_hover_color", Color(1.0, 0.99, 0.94))
	node.add_theme_color_override("font_disabled_color", Color(0.60, 0.60, 0.64))


static func tab_button(node: Button, active: bool) -> void:
	var file: String = "tab_active" if active else "tab_inactive"
	node.custom_minimum_size = Vector2(216, 68)
	node.add_theme_stylebox_override("normal", exact_box(file, 14.0, 8.0, Color.WHITE))
	node.add_theme_stylebox_override("hover", exact_box(file, 14.0, 8.0, Color(1.12, 1.10, 1.05)))
	node.add_theme_stylebox_override("pressed", exact_box(file, 14.0, 8.0, Color(0.92, 0.92, 0.92)))
	node.add_theme_stylebox_override("disabled", exact_box(file, 14.0, 8.0, Color(0.7, 0.7, 0.7)))
	node.add_theme_font_size_override("font_size", 19)
	node.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78) if active else Color(0.78, 0.80, 0.86))


static func ribbon_banner(title_text: String, width: float = 480.0, font_size: int = 26) -> Control:
	var height: float = round(width * 0.2)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(width, height)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tex := TextureRect.new()
	tex.texture = load(KIT + "ribbon_header.png") as Texture2D
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(tex)
	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66))
	lbl.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.02, 0.9))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.offset_bottom = -4
	holder.add_child(lbl)
	return holder


static func icon(path: String, dimensions: Vector2 = Vector2(96, 96)) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = dimensions
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(path):
		t.texture = load(path) as Texture2D
	return t


static func currency_chip(icon_file: String, value_text: String, color: Color = Color(1.0, 0.90, 0.56)) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(icon(MAT_DIR + icon_file + ".png", Vector2(28, 28)))
	var lbl := label(value_text, 18, color)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	return row


static func label(value: String, font_size: int = 18, color: Color = Color(0.95, 0.93, 0.88), wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.clip_text = false
	else:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
	return l


static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS["common"]) as Color


static func rarity_name(rarity: String) -> String:
	return str(RARITY_NAMES.get(rarity, "YAYGIN"))


static func element_name(element: String) -> String:
	return str(ELEMENT_NAMES.get(element, "Fiziksel"))
