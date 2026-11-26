class_name LavaMoat
extends Node2D

@export var dps: int = 10
@export var tick_interval: float = 0.6
@export var moat_min_x: float = 294.0
@export var moat_max_x: float = 382.0

var entities_container: Node2D = null
var active: bool = true

var _tick_timer: float = 0.0
var _pulse: float = 0.0
var _lava_core: ColorRect = null


func _ready() -> void:
	z_index = -3
	var border := ColorRect.new()
	border.position = Vector2(moat_min_x - 6.0, 50.0)
	border.size = Vector2((moat_max_x - moat_min_x) + 12.0, 980.0)
	border.color = Color(0.18, 0.09, 0.05, 0.92)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(border)

	_lava_core = ColorRect.new()
	_lava_core.position = Vector2(moat_min_x, 60.0)
	_lava_core.size = Vector2(moat_max_x - moat_min_x, 960.0)
	_lava_core.color = Color(0.95, 0.36, 0.08, 0.88)
	_lava_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lava_core)


func _process(delta: float) -> void:
	_pulse += delta * 3.5
	if _lava_core != null:
		var glow: float = 0.84 + sin(_pulse) * 0.14
		_lava_core.color = Color(1.0 * glow, 0.38 * glow, 0.08, 0.88)

	if not active or entities_container == null:
		return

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
			if e.position.x <= moat_max_x + 12.0:
				e.take_hit(tick_dmg, 0.0, "fire")
				e.apply_burn(maxi(2, dps / 3), 1.2)
