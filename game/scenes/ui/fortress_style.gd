extends RefCounted
class_name FortressStyle

const KIT := "res://assets/ui/kit/"
const V1_KIT := "res://assets/ui/v1_kit/"
const MAT_DIR := "res://assets/icons/materials/"
const TOUCH_TARGET_SIZE := 144.0
const PANEL_FRAME_MARGIN := 28.0
const PANEL_INSET_MARGIN := 22.0
const BUTTON_MARGIN := 24.0
const CARD_MARGIN := 26.0
const BAR_MARGIN := 16.0

static var _title_font: FontVariation = null
static var _body_font: FontVariation = null

const RARITY_COLORS := {
	"common": Color(0.78, 0.82, 0.88),
	"rare": Color(0.42, 0.84, 1.0),
	"epic": Color(0.86, 0.58, 1.0),
	"legendary": Color(1.0, 0.84, 0.34),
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


static func title_font() -> Font:
	if _title_font == null:
		_title_font = FontVariation.new()
		_title_font.base_font = load("res://assets/fonts/Cinzel.ttf") as FontFile
		_title_font.variation_opentype = {"wght": 900}
		_title_font.variation_embolden = 0.48
	return _title_font


static func body_font() -> Font:
	if _body_font == null:
		_body_font = FontVariation.new()
		_body_font.base_font = load("res://assets/fonts/Alegreya.ttf") as FontFile
		_body_font.variation_opentype = {"wght": 800}
		_body_font.variation_embolden = 0.30
	return _body_font


static func nine_slice(file: String, margin: float, pad_h: float = 38.0, pad_v: float = 34.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(V1_KIT + file + ".png") as Texture2D
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(side, margin)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


static func sub_panel(node: PanelContainer, pad_h: float = 38.0, pad_v: float = 34.0) -> void:
	node.add_theme_stylebox_override("panel", nine_slice("panel_frame", PANEL_FRAME_MARGIN, pad_h, pad_v))


static func iron_strip(node: PanelContainer, pad_h: float = 18.0, pad_v: float = 10.0, accent: Color = Color.WHITE) -> void:
	var sb := nine_slice("panel_inset", PANEL_INSET_MARGIN, pad_h, pad_v)
	if accent != Color.WHITE:
		sb.modulate_color = Color.WHITE.lerp(Color(accent, 1.0), 0.35)
	node.add_theme_stylebox_override("panel", sb)


static func main_panel_square(node: PanelContainer, pad: float = 48.0) -> void:
	sub_panel(node, pad, pad)


static func card_frame(rarity: String, selected: bool = false, size: Vector2 = Vector2(204, 255)) -> PanelContainer:
	var valid: String = rarity if rarity in ["common", "rare", "epic", "legendary"] else "common"
	var p := PanelContainer.new()
	p.custom_minimum_size = size
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_FILL
	var file: String = "card_selected" if selected else "card_" + valid
	p.add_theme_stylebox_override("panel", nine_slice(file, CARD_MARGIN, 24.0, 26.0))
	return p


static func button(node: Button, gold: bool = false, min_size: Vector2 = Vector2(180, 54), font_size: int = 18) -> void:
	node.custom_minimum_size = min_size
	node.add_theme_font_override("font", title_font())
	node.add_theme_font_size_override("font_size", font_size)
	_apply_button_styles(node, gold, 14.0, 8.0)


static func touch_button(node: Button, gold: bool, width: float, font_size: int) -> void:
	node.custom_minimum_size = Vector2(maxf(TOUCH_TARGET_SIZE, width), TOUCH_TARGET_SIZE)
	node.add_theme_font_override("font", body_font())
	node.add_theme_font_size_override("font_size", font_size + 2)
	_apply_button_styles(node, gold, 12.0, 0.0, 12.0)


static func _apply_button_styles(node: Button, primary: bool, pad_h: float, pad_v: float, inset: float = 0.0) -> void:
	var stem: String = "btn_primary_" if primary else "btn_secondary_"
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var file: String = "btn_disabled" if state == "disabled" else stem + state
		var style := nine_slice(file, BUTTON_MARGIN, pad_h, pad_v)
		style.expand_margin_top = -inset
		style.expand_margin_bottom = -inset
		node.add_theme_stylebox_override(state, style)
	node.add_theme_color_override("font_color", Color("f0e6d6"))
	node.add_theme_color_override("font_hover_color", Color("fff5e0"))
	node.add_theme_color_override("font_pressed_color", Color("f0e6d6"))
	node.add_theme_color_override("font_disabled_color", Color("a69d90"))
	node.add_theme_color_override("font_outline_color", Color("21170e"))
	node.add_theme_constant_override("outline_size", 2)


static func tab_button(node: Button, active: bool) -> void:
	button(node, active, Vector2(216, 66), 18)


static func ribbon_banner(title_text: String, width: float = 480.0, font_size: int = 24) -> Control:
	var height: float = round(width * 0.20)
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
	lbl.add_theme_font_override("font", title_font())
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.66))
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.03, 0.02, 0.96))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.offset_top = 4.0
	lbl.offset_bottom = -round(height * 0.12)
	holder.add_child(lbl)
	return holder


static func icon(path: String, dimensions: Vector2 = Vector2(96, 96), flip_x: bool = false) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = dimensions
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.flip_h = flip_x
	if ResourceLoader.exists(path):
		t.texture = load(path) as Texture2D
	return t


static func preview_icon(kind: String, id: String, dimensions: Vector2 = Vector2(120, 120)) -> Control:
	if kind == "moat":
		var mp: String = "res://assets/icons/moats/%s.png" % id
		if ResourceLoader.exists(mp):
			var mf := PanelContainer.new()
			mf.custom_minimum_size = dimensions
			mf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			mf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			iron_strip(mf, 4.0, 4.0, Color(0.68, 0.56, 0.34, 0.9))
			var mtr := TextureRect.new()
			mtr.texture = load(mp) as Texture2D
			mtr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mtr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			mtr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			mf.add_child(mtr)
			return mf
	if kind == "wall" or kind == "moat":
		var path: String = "res://assets/sprites/fortress/%s.png" % id
		var frame := PanelContainer.new()
		frame.custom_minimum_size = dimensions
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		iron_strip(frame, 4.0, 4.0, Color(0.62, 0.54, 0.36, 0.85))
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if ResourceLoader.exists(path):
			var base_tex: Texture2D = load(path) as Texture2D
			var atlas := AtlasTexture.new()
			atlas.atlas = base_tex
			atlas.filter_clip = true
			if kind == "wall":
				atlas.region = ShopTierArt.wall_icon_region(id)
			else:
				atlas.region = Rect2(32, 420, 76, 110)
			tr.texture = atlas
		frame.add_child(tr)
		return frame
	var p: String = "res://assets/sprites/weapons/%s.png" % id
	if kind == "turret":
		p = "res://assets/sprites/turrets/%s.png" % id
	elif kind == "skill":
		p = "res://assets/icons/skills/%s.png" % id
	elif kind == "relic":
		p = "res://assets/icons/relics/%s.png" % id
	return icon(p, dimensions)


static func format_int(n: int) -> String:
	var neg: bool = n < 0
	var s: String = str(absi(n))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = s[i] + out
		count += 1
	return ("-" + out) if neg else out


static func populate_currency_bar(row: HBoxContainer, value_font_size: int = 20) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	row.add_child(currency_chip("currency_gold", format_int(GameState.gold), Color(1.0, 0.88, 0.44), "Altın — Tüm yükseltmelerde kullanılır.", value_font_size))
	row.add_child(currency_chip("currency_gems", format_int(GameState.gems), Color(0.56, 0.88, 1.0), "Elmas — Yeni eşya açmada kullanılır.", value_font_size))


static func currency_chip(icon_file: String, value_text: String, color: Color = Color(1.0, 0.90, 0.56), tip: String = "", value_font_size: int = 20) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = tip
	var ic := icon(MAT_DIR + icon_file + ".png", Vector2.ONE * maxf(36.0, value_font_size * 1.4))
	if icon_file in ["evolve_rune", "chest_key"]:
		ic.modulate = Color(1.24, 1.18, 1.08)
	ic.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(ic)
	var lbl := label(value_text, value_font_size, color, false, true)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(lbl)
	return row


static func label(value: String, font_size: int = 18, color: Color = Color(0.96, 0.94, 0.88), wrap: bool = false, use_title_font: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font", title_font() if use_title_font else body_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.92))
	l.add_theme_constant_override("outline_size", 4 if use_title_font else 3)
	l.clip_text = false
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


static func attach_glow_pulse(node: CanvasItem, low: Color = Color(0.96, 0.96, 0.96), high: Color = Color(1.22, 1.16, 1.04), dur: float = 1.4) -> void:
	var tw := node.create_tween().set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "modulate", high, dur)
	tw.tween_property(node, "modulate", low, dur)


static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS["common"]) as Color


static func rarity_name(rarity: String) -> String:
	return str(RARITY_NAMES.get(rarity, "YAYGIN"))


static func element_name(element: String) -> String:
	return str(ELEMENT_NAMES.get(element, "Fiziksel"))
