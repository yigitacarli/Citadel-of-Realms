extends RefCounted
class_name FortressStyle

const KIT := "res://assets/ui/kit/"

static func box(file: String, margin: float, padding: float = 20.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(KIT + file + ".png") as Texture2D
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, margin)
		style.set_content_margin(side, padding)
	return style

static func panel(node: PanelContainer, file: String = "panel_sub", margin: float = 32.0) -> void:
	node.add_theme_stylebox_override("panel", box(file, margin))

static func button(node: Button, gold: bool = false) -> void:
	var stem: String = "btn_gold_" if gold else "btn_stone_"
	node.add_theme_stylebox_override("normal", box(stem + "normal", 24, 12))
	node.add_theme_stylebox_override("hover", box(stem + "normal", 24, 12))
	node.add_theme_stylebox_override("pressed", box(stem + "pressed", 24, 12))
	node.add_theme_stylebox_override("disabled", box(stem + "pressed", 24, 12))
	node.add_theme_font_size_override("font_size", 20)
	node.custom_minimum_size.y = 54

static func card(rarity: String) -> PanelContainer:
	var p := PanelContainer.new()
	var valid: String = rarity if rarity in ["common", "rare", "epic", "legendary"] else "common"
	panel(p, "card_" + valid, 28)
	return p

static func icon(path: String, dimensions: Vector2 = Vector2(110, 110)) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = dimensions
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(path):
		t.texture = load(path) as Texture2D
	return t

static func label(value: String, font_size: int = 20) -> Label:
	var l := Label.new()
	l.text = value
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.add_theme_font_size_override("font_size", font_size)
	return l
