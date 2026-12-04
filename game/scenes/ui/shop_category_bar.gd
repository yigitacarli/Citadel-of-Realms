class_name ShopCategoryBar
extends PanelContainer

signal category_selected(category_id: String)

const CATEGORIES: Array[Dictionary] = [
	{"id": "weapon", "label": "ARBALET"},
	{"id": "skill", "label": "BÜYÜ"},
	{"id": "castle", "label": "KALE"},
	{"id": "upgrade", "label": "GÜÇLENDİR"},
]

var _buttons: Dictionary = {}
var _dots: Dictionary = {}
var _active_cat: String = "weapon"


func _ready() -> void:
	custom_minimum_size = Vector2(236, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	FortressStyle.iron_strip(self, 14.0, 16.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(vbox)

	for entry in CATEGORIES:
		var cid: String = str(entry["id"])
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(204, 98)
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(holder)

		var btn := Button.new()
		btn.name = "CatBtn_%s" % cid
		btn.text = str(entry["label"])
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		FortressStyle.button(btn, false, Vector2(204, 98), 21)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
			category_selected.emit(cid)
		)
		holder.add_child(btn)
		_buttons[cid] = btn

		var dot := ColorRect.new()
		dot.name = "Dot_%s" % cid
		dot.color = Color(0.96, 0.24, 0.22, 1.0)
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size = Vector2(14, 14)
		dot.position = Vector2(182, 12)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.visible = false
		holder.add_child(dot)
		_dots[cid] = dot


func refresh(active_cat: String, gs: Node, db: Node) -> void:
	_active_cat = active_cat
	for entry in CATEGORIES:
		var cid: String = str(entry["id"])
		var btn: Button = _buttons.get(cid) as Button
		if btn != null:
			FortressStyle.button(btn, cid == _active_cat, Vector2(204, 98), 21)
		var dot: ColorRect = _dots.get(cid) as ColorRect
		if dot != null:
			dot.visible = _has_actionable(cid, gs, db)


func _has_actionable(cid: String, gs: Node, db: Node) -> bool:
	match cid:
		"weapon":
			for w in db.get_all_weapons():
				var wid: String = str(w["id"])
				if ShopService.can_buy_item(gs, db, "weapon", wid) or ShopService.can_upgrade_item(gs, db, "weapon", wid):
					return true
		"skill":
			for s in db.get_all_skills():
				var sid: String = str(s["id"])
				if ShopService.can_buy_item(gs, db, "skill", sid) or ShopService.can_upgrade_item(gs, db, "skill", sid):
					return true
		"castle":
			for t in db.get_all_turrets():
				var tid: String = str(t["id"])
				if ShopService.can_buy_item(gs, db, "turret", tid) or ShopService.can_upgrade_item(gs, db, "turret", tid):
					return true
			for m in db.get_all_moats():
				var mid: String = str(m["id"])
				if ShopService.can_buy_item(gs, db, "moat", mid) or ShopService.can_upgrade_item(gs, db, "moat", mid):
					return true
		"upgrade":
			for u in db.get_all_upgrades():
				if ShopService.can_buy_stat_upgrade(gs, db, str(u["id"])):
					return true
	return false
