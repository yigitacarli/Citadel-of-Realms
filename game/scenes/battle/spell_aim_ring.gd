class_name SpellAimRing
extends Node2D

var radius: float = 230.0
var aim_type: String = "circle"
var tier: int = 0
var ring_color: Color = Color(0.4, 0.85, 1.0, 0.9)
var fill_color: Color = Color(0.4, 0.85, 1.0, 0.22)
var _pulse: float = 0.0


func configure(new_radius: float, element: String, new_aim_type: String = "circle", new_tier: int = 0) -> void:
	radius = new_radius
	aim_type = new_aim_type
	tier = clampi(new_tier, 0, 3)
	match element:
		"fire":
			ring_color = Color(1.0, 0.52, 0.18, 0.95)
			fill_color = Color(1.0, 0.38, 0.12, 0.24)
		"water":
			ring_color = Color(0.55, 0.92, 1.0, 0.95)
			fill_color = Color(0.35, 0.8, 1.0, 0.24)
		"earth":
			ring_color = Color(0.92, 0.72, 0.32, 0.95)
			fill_color = Color(0.84, 0.56, 0.20, 0.24)
		_:
			ring_color = Color(0.55, 0.88, 1.0, 0.95)
			fill_color = Color(0.35, 0.72, 1.0, 0.22)
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_pulse += delta * 5.0
		queue_redraw()


func _draw() -> void:
	var r: float = radius + sin(_pulse) * 4.5
	var outline_w: float = 4.0 + float(tier) * 0.7
	match aim_type:
		"point":
			_draw_point_guide(r, outline_w)
		"lane":
			_draw_lane_guide(r, outline_w)
		"cone":
			_draw_cone_guide(r, outline_w)
		_:
			_draw_circle_guide(r, outline_w)


func _draw_circle_guide(r: float, outline_w: float) -> void:
	draw_circle(Vector2.ZERO, r, fill_color)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, ring_color, outline_w, true)
	draw_arc(Vector2.ZERO, r * 0.45, 0.0, TAU, 32, Color(ring_color.r, ring_color.g, ring_color.b, 0.55), 2.0, true)
	draw_line(Vector2(-24, 0), Vector2(24, 0), ring_color, 3.0)
	draw_line(Vector2(0, -24), Vector2(0, 24), ring_color, 3.0)
	for sat in SpellGeometry.get_satellite_offsets(tier, radius):
		draw_arc(sat, radius * 0.26, 0.0, TAU, 20, Color(ring_color.r, ring_color.g, ring_color.b, 0.72), 2.5, true)


func _draw_point_guide(r: float, outline_w: float) -> void:
	draw_circle(Vector2.ZERO, r, Color(fill_color.r, fill_color.g, fill_color.b, fill_color.a * 0.72))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(ring_color.r, ring_color.g, ring_color.b, 0.72), 2.8, true)
	var core_r: float = r * 0.48
	draw_circle(Vector2.ZERO, core_r, Color(fill_color.r, fill_color.g, fill_color.b, 0.34))
	draw_arc(Vector2.ZERO, core_r, 0.0, TAU, 32, ring_color, outline_w, true)
	var rot: float = _pulse * 0.35
	for i in range(4):
		var a: float = rot + float(i) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		draw_line(dir * (core_r + 12.0), dir * (core_r - 12.0), ring_color, 3.5)
	draw_line(Vector2(0.0, -r * 0.9), Vector2(0.0, -14.0), Color(1.0, 0.96, 0.75, 0.85), 3.0)


func _draw_lane_guide(r: float, outline_w: float) -> void:
	var half_w: float = r * 1.35
	var half_h: float = r * 0.58
	var rect := Rect2(-half_w, -half_h, half_w * 2.0, half_h * 2.0)
	draw_rect(rect, fill_color, true)
	draw_rect(rect, ring_color, false, outline_w)
	# Directional lane chevrons showing sweep across the corridor
	for x_off in [-half_w * 0.55, 0.0, half_w * 0.55]:
		var cx: float = x_off + sin(_pulse) * 6.0
		var chev := PackedVector2Array([
			Vector2(cx - 18.0, -half_h * 0.48),
			Vector2(cx + 16.0, 0.0),
			Vector2(cx - 18.0, half_h * 0.48),
		])
		draw_polyline(chev, Color(ring_color.r, ring_color.g, ring_color.b, 0.80), 3.2, true)


func _draw_cone_guide(r: float, outline_w: float) -> void:
	var origin := Vector2(-r * 0.45, 0.0)
	var reach: float = r * 1.65
	var half_a: float = SpellGeometry.CONE_HALF_ANGLE_RAD
	var pts := PackedVector2Array([origin])
	for i in range(19):
		var a: float = lerpf(-half_a, half_a, float(i) / 18.0)
		pts.append(origin + Vector2(cos(a), sin(a)) * reach)
	draw_colored_polygon(pts, fill_color)
	pts.append(origin)
	draw_polyline(pts, ring_color, outline_w, true)
	draw_arc(origin, reach * 0.58, -half_a, half_a, 18, Color(ring_color.r, ring_color.g, ring_color.b, 0.62), 2.4, true)
	draw_circle(Vector2.ZERO, 10.0, ring_color)
