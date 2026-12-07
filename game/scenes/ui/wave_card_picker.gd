class_name WaveCardPicker
extends Control

signal card_selected(card: Dictionary)
signal reroll_used

const EFFECT_ICONS := {
	"fire_rate_pct": "res://assets/sprites/weapons/steam_bow.png",
	"bow_dmg_pct": "res://assets/sprites/weapons/hunter_bow.png",
	"armor_pierce": "res://assets/sprites/weapons/sand_bow.png",
	"crit_chance": "res://assets/icons/relics/hawkeye_lens.png",
	"mana_surge": "res://assets/icons/relics/arcane_tome.png",
	"heal_wall_pct": "res://assets/icons/relics/iron_bulwark.png",
	"turret_speed_pct": "res://assets/sprites/turrets/arrow_turret.png",
	"storm_infuse": "res://assets/sprites/weapons/storm_bow.png",
	"extra_arrow": "res://assets/sprites/weapons/plasma_bow.png",
	"arrow_chill": "res://assets/sprites/weapons/frost_bow.png",
	"arrow_burn_crit": "res://assets/sprites/weapons/inferno_bow.png",
	"spell_cd_reduce": "res://assets/icons/skills/chain_tempest.png",
	"vampiric_wall": "res://assets/icons/relics/shadow_cloak.png",
	"boss_slayer_pct": "res://assets/icons/relics/void_eye.png",
	"crit_chain_spark": "res://assets/icons/skills/lightning_strike.png",
	"moat_boost_pct": "res://assets/icons/moats/lava_moat.png",
	"gold_fever_pct": "res://assets/icons/materials/currency_gold.png",
	"turret_dmg_pct": "res://assets/sprites/turrets/flame_turret.png",
}

const EFFECT_TAGS := {
	"fire_rate_pct": "ARBALET",
	"bow_dmg_pct": "ARBALET",
	"armor_pierce": "DELİCİ",
	"crit_chance": "KRİTİK",
	"mana_surge": "MANA",
	"heal_wall_pct": "KALE SURU",
	"turret_speed_pct": "KULE",
	"storm_infuse": "ELEMENT",
	"extra_arrow": "ÇOKLU OK",
	"arrow_chill": "BUZ SİNERJİ",
	"arrow_burn_crit": "ALEV SİNERJİ",
	"spell_cd_reduce": "BÜYÜ",
	"vampiric_wall": "SUR ONARIM",
	"boss_slayer_pct": "BOSS AVCI",
	"crit_chain_spark": "ZİNCİR KRİTİK",
	"moat_boost_pct": "HENDEK",
	"gold_fever_pct": "ALTIN",
	"turret_dmg_pct": "KULE",
}

var _cards_box: HBoxContainer = null
var _title_label: Label = null
var _reroll_btn: Button = null
var _current_choices: Array[Dictionary] = []
var _last_pool: Array[Dictionary] = []
var _rerolls_left: int = 0


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.03, 0.05, 0.76)
	add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame := PanelContainer.new()
	FortressStyle.sub_panel(frame, 48.0, 36.0)
	center.add_child(frame)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 16)
	root_box.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(root_box)

	_title_label = FortressStyle.label("DALGA TAMAMLANDI — 1 TAKTİK KART SEÇ", 30, Color(1.0, 0.88, 0.44, 1.0), false, true)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_box.add_child(_title_label)

	var sub := FortressStyle.label("Seçilen güçlendirme yalnızca bu bölüm boyunca geçerlidir.", 20, Color(0.88, 0.85, 0.78, 1.0), false, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_box.add_child(sub)

	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 26)
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	root_box.add_child(_cards_box)

	_reroll_btn = Button.new()
	_reroll_btn.name = "RerollButton"
	_reroll_btn.text = "🎲 Kartları Yenile (1)"
	FortressStyle.button(_reroll_btn, false, Vector2(320, 64), 22)
	_reroll_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll_btn.pressed.connect(func() -> void:
		if reroll_choices():
			AudioManager.play_sfx("card_reroll", -3.0, 0.05)
	)
	root_box.add_child(_reroll_btn)


func show_choices(completed_wave: int, total_waves: int, pool: Array[Dictionary], rerolls_left: int = 0) -> void:
	_last_pool = pool.duplicate(true)
	_rerolls_left = maxi(0, rerolls_left)
	_deal_cards([])
	_title_label.text = ("SONSUZ DALGA %d TAMAMLANDI — 1 KART SEÇ" % completed_wave) if total_waves <= 0 else ("DALGA %d / %d TAMAMLANDI — 1 KART SEÇ" % [completed_wave, total_waves])
	_sync_reroll_button()
	visible = true


func reroll_choices() -> bool:
	if not visible or _rerolls_left <= 0 or _last_pool.size() < 2:
		return false
	var prev_ids: Array[String] = []
	for c in _current_choices:
		prev_ids.append(str(c.get("id", "")))
	_rerolls_left -= 1
	_deal_cards(prev_ids)
	_sync_reroll_button()
	reroll_used.emit()
	return true


func select_index(idx: int) -> bool:
	if not visible or idx < 0 or idx >= _current_choices.size():
		return false
	var chosen: Dictionary = _current_choices[idx]
	visible = false
	card_selected.emit(chosen)
	return true


func _deal_cards(exclude_ids: Array[String]) -> void:
	_current_choices.clear()
	for child in _cards_box.get_children():
		child.queue_free()

	var preferred: Array[Dictionary] = []
	var fallback: Array[Dictionary] = []
	for c in _last_pool:
		if str(c.get("id", "")) in exclude_ids:
			fallback.append(c)
		else:
			preferred.append(c)
	preferred.shuffle()
	fallback.shuffle()
	var deck: Array[Dictionary] = preferred
	deck.append_array(fallback)
	var pick_count: int = mini(3, deck.size())
	for i in range(pick_count):
		var card: Dictionary = deck[i]
		_current_choices.append(card)
		_cards_box.add_child(_build_card_panel(card))


func _sync_reroll_button() -> void:
	if _reroll_btn == null:
		return
	_reroll_btn.visible = _last_pool.size() >= 4
	_reroll_btn.disabled = _rerolls_left <= 0
	_reroll_btn.text = ("🎲 Kartları Yenile (%d)" % _rerolls_left) if _rerolls_left > 0 else "Yenileme Kullanıldı"


func _build_card_panel(card: Dictionary) -> PanelContainer:
	var rarity: String = str(card.get("rarity", "common"))
	var effect: String = str(card.get("effect", ""))
	var accent: Color = Color(str(card.get("accent", "#e5c07b"))).lightened(0.18)

	var frame := FortressStyle.card_frame(rarity, false, Vector2(316, 404))
	var sb: StyleBoxTexture = (frame.get_theme_stylebox("panel") as StyleBoxTexture).duplicate() as StyleBoxTexture
	sb.content_margin_left = 34.0
	sb.content_margin_right = 34.0
	sb.content_margin_top = 36.0
	sb.content_margin_bottom = 34.0
	frame.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	frame.add_child(vb)

	var tag_lbl := FortressStyle.label(str(EFFECT_TAGS.get(effect, "TAKTİK")), 13, accent, false, true)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tag_lbl)

	var icon_path: String = str(EFFECT_ICONS.get(effect, "res://assets/sprites/weapons/hunter_bow.png"))
	var ic := FortressStyle.icon(icon_path, Vector2(96, 96))
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic)

	var name_lbl := FortressStyle.label(str(card.get("name", "Kart")), 21, accent, true, true)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.custom_minimum_size = Vector2(220, 42)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(name_lbl)

	var desc_lbl := FortressStyle.label(str(card.get("desc", "")), 17, Color(0.94, 0.92, 0.88, 1.0), true, false)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.custom_minimum_size = Vector2(220, 72)
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(desc_lbl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sp)

	var pick_btn := Button.new()
	pick_btn.text = "SEÇ"
	FortressStyle.button(pick_btn, true, Vector2(180, 46), 16)
	pick_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pick_btn.pressed.connect(func() -> void:
		if visible:
			visible = false
			card_selected.emit(card)
	)
	vb.add_child(pick_btn)

	return frame
