class_name LavaMoat
extends Node2D

@export var moat_id: String = "lava_moat"
@export var element: String = "fire"
@export var dps: int = 10
@export var slow_ratio: float = 0.35
@export var armor_shred: float = 0.0
@export var tick_interval: float = 0.6
@export var moat_min_x: float = 294.0
@export var moat_max_x: float = 382.0

var entities_container: Node2D = null
var active: bool = true

var _base_color: Color = Color(0.95, 0.36, 0.08, 0.88)
var _tick_timer: float = 0.0
var _pulse: float = 0.0
var _lava_core: ColorRect = null
var _moat_sprite: Sprite2D = null
var _bed_sprite: Sprite2D = null
var _bank_sprite: Sprite2D = null


func configure(cfg: Dictionary) -> void:
	moat_id = str(cfg.get("id", moat_id))
	element = str(cfg.get("element", element))
	dps = maxi(2, int(cfg.get("dps", dps)))
	slow_ratio = clampf(float(cfg.get("slow_ratio", slow_ratio)), 0.0, 0.75)
	armor_shred = clampf(float(cfg.get("armor_shred", armor_shred)), 0.0, 0.75)
	var col: Color = Color(str(cfg.get("icon_color", "#f05a28")))
	_base_color = Color(col.r, col.g, col.b, 0.86)
	_apply_visual()


func _ready() -> void:
	z_index = -3
	_apply_visual()


func set_center_x(cx: float) -> void:
	moat_min_x = cx - 44.0
	moat_max_x = cx + 44.0
	if _moat_sprite != null:
		_moat_sprite.position.x = cx
	if _bed_sprite != null:
		_bed_sprite.position.x = cx
	if _bank_sprite != null:
		_bank_sprite.position.x = cx


func _apply_visual() -> void:
	const PAINTED_BANK := "res://assets/sprites/v3_forest_painted/moat_forest_bank.png"
	const PAINTED_LAVA := "res://assets/sprites/v3_forest_painted/moat_lava_bed.png"
	var cx: float = (moat_min_x + moat_max_x) * 0.5
	if moat_id == "lava_moat" and ResourceLoader.exists(PAINTED_BANK) and ResourceLoader.exists(PAINTED_LAVA):
		if _bed_sprite == null:
			_bed_sprite = Sprite2D.new()
			_bed_sprite.name = "MoatBed"
			_bed_sprite.position = Vector2(cx, 540.0)
			_bed_sprite.z_index = 0
			_bed_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_bed_sprite)
		if _bank_sprite == null:
			_bank_sprite = Sprite2D.new()
			_bank_sprite.name = "MoatBank"
			_bank_sprite.position = Vector2(cx, 540.0)
			_bank_sprite.z_index = 1
			_bank_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_bank_sprite)
		_bed_sprite.texture = load(PAINTED_LAVA) as Texture2D
		_bank_sprite.texture = load(PAINTED_BANK) as Texture2D
		_bed_sprite.position = Vector2(cx, 540.0)
		_bank_sprite.position = Vector2(cx, 540.0)
		_bed_sprite.scale = Vector2.ONE
		_bank_sprite.scale = Vector2.ONE
		return

	const BANK_PATH := "res://assets/sprites/v3_pilot/moat_bank_trench.png"
	var bed_kind: String = "lava"
	if moat_id == "frost_moat":
		bed_kind = "frost"
	elif moat_id == "acid_moat":
		bed_kind = "acid"
	var bed_path: String = "res://assets/sprites/v3_pilot/moat_bed_%s.png" % bed_kind
	if ResourceLoader.exists(BANK_PATH) and ResourceLoader.exists(bed_path):
		if _bed_sprite == null:
			_bed_sprite = Sprite2D.new()
			_bed_sprite.name = "MoatBed"
			_bed_sprite.position = Vector2(cx, 540.0)
			_bed_sprite.z_index = 0
			_bed_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_bed_sprite)
		if _bank_sprite == null:
			_bank_sprite = Sprite2D.new()
			_bank_sprite.name = "MoatBank"
			_bank_sprite.position = Vector2(cx, 540.0)
			_bank_sprite.z_index = 1
			_bank_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_bank_sprite)
		_bed_sprite.texture = load(bed_path) as Texture2D
		_bank_sprite.texture = load(BANK_PATH) as Texture2D
		_bed_sprite.position = Vector2(cx, 540.0)
		_bank_sprite.position = Vector2(cx, 540.0)
		_bed_sprite.scale = Vector2.ONE
		_bank_sprite.scale = Vector2.ONE
		return

	var tex_path: String = "res://assets/sprites/fortress/%s.png" % moat_id
	if ResourceLoader.exists(tex_path):
		if _moat_sprite == null:
			_moat_sprite = Sprite2D.new()
			_moat_sprite.position = Vector2((moat_min_x + moat_max_x) * 0.5, 540.0)
			_moat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(_moat_sprite)
		_moat_sprite.texture = load(tex_path) as Texture2D
		_moat_sprite.scale = Vector2(1.75, 1.0) if moat_id == "lava_moat" else Vector2.ONE
		return

	if _lava_core == null:
		var border := ColorRect.new()
		border.position = Vector2(moat_min_x - 6.0, 50.0)
		border.size = Vector2((moat_max_x - moat_min_x) + 12.0, 980.0)
		border.color = Color(0.14, 0.10, 0.08, 0.92)
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(border)

		_lava_core = ColorRect.new()
		_lava_core.position = Vector2(moat_min_x, 60.0)
		_lava_core.size = Vector2(moat_max_x - moat_min_x, 960.0)
		_lava_core.color = _base_color
		_lava_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_lava_core)


func _process(delta: float) -> void:
	_pulse += delta * 2.6
	var glow: float = 0.92 + sin(_pulse) * 0.08
	if _bed_sprite != null:
		_bed_sprite.modulate = Color(glow, glow, glow, 1.0)
	elif _moat_sprite != null:
		_moat_sprite.modulate = Color(glow, glow, glow, 0.94)
	elif _lava_core != null:
		_lava_core.color = Color(_base_color.r * glow, _base_color.g * glow, _base_color.b * glow, _base_color.a)

	if not active or entities_container == null:
		return

	# Continuous zone slow while grounded enemies are inside the moat band
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD or e.flying:
				continue
			var in_zone: bool = e.position.x <= moat_max_x + 16.0 and e.position.x >= moat_min_x - 24.0
			e.set_moat_slow(slow_ratio if in_zone else 0.0)

	_tick_timer += delta
	if _tick_timer < tick_interval:
		return
	_tick_timer -= tick_interval

	var tick_dmg: int = maxi(1, int(round(float(dps) * tick_interval)))
	for child in entities_container.get_children():
		if child is EnemyBase:
			var e: EnemyBase = child as EnemyBase
			if e.state == EnemyBase.State.DEAD or e.flying:
				continue
			if e.position.x <= moat_max_x + 16.0:
				var is_armored_heavy: bool = e.is_heavy or e.def_val >= CombatFeel.MOAT_HEAVY_DEF_THRESHOLD
				var eff_dmg: int = int(round(float(tick_dmg) * CombatFeel.MOAT_ANTI_TANK_MULT)) if is_armored_heavy else tick_dmg
				var pierce: float = 0.25 if is_armored_heavy else 0.0
				e.set_meta("dmg_src", "moat")
				e.take_hit(eff_dmg, 0.0, element, false, pierce, Combat.CRIT_MULT, 0.0)
				if moat_id == "lava_moat":
					var b_dps: int = maxi(2, int(round(float(dps) * (0.48 if is_armored_heavy else 0.33))))
					e.apply_burn(b_dps, 1.4, "moat")
					if is_armored_heavy:
						e.apply_armor_shred(0.15, 1.6)
				elif moat_id == "frost_moat":
					var eff_chill: float = minf(0.75, slow_ratio + (0.10 if is_armored_heavy else 0.0))
					e.apply_chill(eff_chill, 1.6 if is_armored_heavy else 1.4)
					if is_armored_heavy:
						e.apply_armor_shred(0.15, 1.6)
				elif moat_id == "acid_moat" and armor_shred > 0.0:
					var eff_shred: float = minf(0.75, armor_shred + (0.20 if is_armored_heavy else 0.0))
					e.apply_armor_shred(eff_shred, 2.4)
