class_name ShopTierArt
extends RefCounted

const GLOW_COLORS: Array[Color] = [Color("efad58"), Color("c39aff"), Color("8ceaff")]
const WALL_ICON_REGIONS := {
	"stone_wall": Rect2(91, 401, 257, 245),
	"thorn_wall": Rect2(78, 397, 260, 245),
	"runic_wall": Rect2(61, 379, 270, 250),
	"cyber_wall": Rect2(142, 415, 195, 188),
}


static func add_item_glow(card: PanelContainer, tier: int) -> void:
	if tier < 2:
		return
	var color: Color = GLOW_COLORS[mini(tier - 2, GLOW_COLORS.size() - 1)]
	var glow := Panel.new()
	glow.name = "ItemTierGlow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(mini(tier, 4))
	style.set_corner_radius_all(8)
	style.shadow_color = Color(color, 0.46)
	style.shadow_size = mini(tier * 2, 8)
	# Expand beyond the content padding so the rim stays clear of the labels.
	style.set_expand_margin_all(5.0)
	glow.add_theme_stylebox_override("panel", style)
	card.add_child(glow)


static func wall_icon_region(id: String) -> Rect2:
	return WALL_ICON_REGIONS.get(id, Rect2(40, 380, 270, 250))
