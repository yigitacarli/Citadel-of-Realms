extends Control

const MENU := "res://scenes/ui/main_menu.tscn"
const ItemCards = preload("res://scenes/ui/fortress_cards.gd")
var active_tab: int = 0
var category: String = "weapon"
var body: VBoxContainer
var currency: Label
var tabs: Array[Button] = []
var message: Label
var scroll: ScrollContainer

func _ready() -> void:
	_build_shell()
	_refresh()

func _build_shell() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/hub_bg.png") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	add_child(margin)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	margin.add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	frame.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var back := Button.new()
	back.text = "Ana Menü"
	FortressStyle.button(back)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU))
	header.add_child(back)
	var title := FortressStyle.label("KALE KARARGÂHI", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	currency = FortressStyle.label("", 23)
	currency.custom_minimum_size.x = 340
	currency.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(currency)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root.add_child(tab_row)
	for i in range(4):
		var btn := Button.new()
		btn.text = ["Cephanelik", "Araştırma", "Çanta & Tılsımlar", "Tüccar"][i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 65
		btn.add_theme_font_size_override("font_size", 23)
		btn.pressed.connect(_select_tab.bind(i))
		tab_row.add_child(btn)
		tabs.append(btn)
	message = FortressStyle.label("", 19)
	message.custom_minimum_size.y = 28
	root.add_child(message)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

func _select_tab(index: int) -> void:
	active_tab = index
	scroll.scroll_vertical = 0
	message.text = ""
	_refresh()

func _set_category(value: String) -> void:
	category = value
	scroll.scroll_vertical = 0
	_refresh()

func _refresh() -> void:
	currency.text = "Altın: %d     Elmas: %d" % [GameState.gold, GameState.gems]
	for i in range(tabs.size()):
		var name: String = "tab_active" if i == active_tab else "tab_inactive"
		for state in ["normal", "hover", "pressed", "disabled"]:
			tabs[i].add_theme_stylebox_override(state, FortressStyle.box(name, 18, 10))
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	match active_tab:
		0: _armory()
		1: _research()
		2: _bag()
		3: _merchant()

func _armory() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	for pair in [["weapon", "Arbalet"], ["turret", "Kule"], ["wall", "Sur"], ["moat", "Hendek"], ["skill", "Büyü"]]:
		var btn := Button.new()
		btn.text = pair[1]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		FortressStyle.button(btn, category == pair[0])
		btn.pressed.connect(_set_category.bind(pair[0]))
		row.add_child(btn)
	var entries: Array[Dictionary] = []
	match category:
		"weapon": entries = DataDB.get_all_weapons()
		"turret": entries = DataDB.get_all_turrets()
		"wall": entries = DataDB.get_all_walls()
		"moat": entries = DataDB.get_all_moats()
		"skill": entries = DataDB.get_all_skills()
	var grid := _grid()
	for entry in entries:
		grid.add_child(ItemCards.equipment(entry, category, _act))

func _research() -> void:
	var grid := _grid()
	for entry in DataDB.get_all_upgrades():
		grid.add_child(ItemCards.research(entry, _act))

func _bag() -> void:
	body.add_child(FortressStyle.label("Malzemeler", 28))
	var materials := HFlowContainer.new()
	materials.add_theme_constant_override("h_separation", 8)
	materials.add_theme_constant_override("v_separation", 8)
	body.add_child(materials)
	for entry in DataDB.get_all_materials():
		materials.add_child(ItemCards.material(entry))
	body.add_child(FortressStyle.label("Etkin Tılsımlar - yuvayı temizlemek için dokun", 28))
	var slots := HBoxContainer.new()
	body.add_child(slots)
	for i in range(4):
		var rid: String = GameState.equipped_relics[i]
		var rel: Dictionary = DataDB.get_relic(rid) if not rid.is_empty() else {}
		var slot_button := Button.new()
		slot_button.text = "%d: %s" % [i + 1, str(rel.get("name", "Boş"))]
		slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		FortressStyle.button(slot_button)
		slot_button.disabled = rid.is_empty()
		slot_button.pressed.connect(_act.bind("equip_relic", "", i))
		slots.add_child(slot_button)
	var grid := _grid()
	for entry in DataDB.get_all_relics():
		grid.add_child(ItemCards.relic(entry, _act))

func _merchant() -> void:
	body.add_child(FortressStyle.label("Sandıklar", 28))
	var chest_grid := _grid()
	for entry in DataDB.get_all_chests():
		chest_grid.add_child(ItemCards.chest(entry, _open_chest))
	body.add_child(FortressStyle.label("Pazar", 28))
	var market_grid := _grid()
	for entry in DataDB.get_all_market_items():
		market_grid.add_child(ItemCards.market(entry, _act))

func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	return grid

func _act(action: String, id: String, slot: int = -1) -> void:
	var ok: bool = FortressActions.run(action, id, slot)
	message.text = "İşlem tamamlandı." if ok else "İşlem yapılamadı: koşulları ve kaynaklarını kontrol et."
	if ok:
		SaveManager.save_game()
	_refresh()

func _open_chest(id: String, use_key: bool, picture: TextureRect) -> void:
	var result: Dictionary = InventoryService.open_chest(GameState, DataDB, id, use_key)
	if not bool(result.get("ok", false)):
		message.text = "Sandık açılamadı: yeterli kaynak yok."
		return
	SaveManager.save_game()
	picture.texture = load("res://assets/icons/chests/%s_open.png" % id) as Texture2D
	var tween := create_tween()
	tween.tween_property(picture, "modulate", Color(2, 2, 2), 0.18)
	tween.tween_property(picture, "modulate", Color.WHITE, 0.35)
	var rewards: Array[String] = []
	for reward in result.get("rewards", []):
		var data: Dictionary = DataDB.get_relic(str(reward.id)) if reward.type == "relic" else DataDB.get_material(str(reward.id))
		var display: String = str(data.get("name", "Elmas" if reward.type == "gems" else reward.id))
		rewards.append("%s ×%d" % [display, int(reward.amount)])
	message.text = "Sandık açıldı: " + ", ".join(rewards)
	currency.text = "Altın: %d     Elmas: %d" % [GameState.gold, GameState.gems]
