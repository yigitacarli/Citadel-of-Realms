class_name ShopCategoryBar
extends PanelContainer

signal category_selected(category_id: String)

const CATEGORIES: Array[Dictionary] = [
	{"id": "weapon", "label": "ARBALET", "unlock_id": "shop_weapons"},
	{"id": "skill", "label": "BÜYÜ", "unlock_id": "shop_skills"},
	{"id": "castle", "label": "KALE", "unlock_id": "turret_top"},
	{"id": "upgrade", "label": "GÜÇLENDİR", "unlock_id": "shop_upgrades"},
]

var _holders: Dictionary = {}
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
		holder.name = "CatHolder_%s" % cid
		holder.custom_minimum_size = Vector2(204, FortressStyle.TOUCH_TARGET_SIZE)
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(holder)
		_holders[cid] = holder

		var btn := Button.new()
		btn.name = "CatBtn_%s" % cid
		btn.text = str(entry["label"])
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		FortressStyle.touch_button(btn, false, 204.0, 24)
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


func get_visible_dot_count() -> int:
	var count: int = 0
	for cid in _dots.keys():
		var h: Control = _holders.get(cid) as Control
		var d: ColorRect = _dots.get(cid) as ColorRect
		if h != null and h.visible and d != null and d.visible:
			count += 1
	return count


func refresh(active_cat: String, gs: Node, db: Node) -> void:
	_active_cat = active_cat
	var unlocked_cats: Array[String] = UnlockService.get_unlocked_categories(gs, db)
	var dots_used: int = 0
	for entry in CATEGORIES:
		var cid: String = str(entry["id"])
		var uid: String = str(entry["unlock_id"])
		var is_vis: bool = cid in unlocked_cats
		var holder: Control = _holders.get(cid) as Control
		if holder != null:
			holder.visible = is_vis
		var btn: Button = _buttons.get(cid) as Button
		if btn != null:
			FortressStyle.touch_button(btn, cid == _active_cat, 204.0, 24)
			var is_new: bool = is_vis and cid != _active_cat and UnlockService.is_newly_unlocked_unseen(gs, db, uid)
			btn.set_meta("new_unlock_glow", is_new)
		var dot: ColorRect = _dots.get(cid) as ColorRect
		if dot != null:
			var show_dot: bool = is_vis and dots_used < 2 and _has_actionable(cid, gs, db)
			if show_dot:
				dots_used += 1
			dot.visible = show_dot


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
			if UnlockService.is_moat_unlocked(gs, db):
				for m in db.get_all_moats():
					var mid: String = str(m["id"])
					if ShopService.can_buy_item(gs, db, "moat", mid) or ShopService.can_upgrade_item(gs, db, "moat", mid):
						return true
		"upgrade":
			for u in db.get_all_upgrades():
				var upg_id: String = str(u["id"])
				if UnlockService.is_upgrade_unlocked(gs, db, upg_id) and ShopService.can_buy_stat_upgrade(gs, db, upg_id):
					return true
	return false
