class_name SpellAimRing
extends Node2D

var radius: float = 230.0
var ring_color: Color = Color(0.4, 0.85, 1.0, 0.9)
var fill_color: Color = Color(0.4, 0.85, 1.0, 0.22)
var _pulse: float = 0.0


func configure(new_radius: float, element: String) -> void:
	radius = new_radius
	match element:
		"fire":
			ring_color = Color(1.0, 0.52, 0.18, 0.95)
			fill_color = Color(1.0, 0.38, 0.12, 0.24)
		"water":
			ring_color = Color(0.55, 0.92, 1.0, 0.95)
			fill_color = Color(0.35, 0.8, 1.0, 0.24)
		_:
			ring_color = Color(0.55, 0.88, 1.0, 0.95)
			fill_color = Color(0.35, 0.72, 1.0, 0.22)
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_pulse += delta * 5.0
		queue_redraw()


func _draw() -> void:
	var r: float = radius + sin(_pulse) * 5.0
	draw_circle(Vector2.ZERO, r, fill_color)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, ring_color, 4.0, true)
	draw_arc(Vector2.ZERO, r * 0.45, 0.0, TAU, 32, Color(ring_color.r, ring_color.g, ring_color.b, 0.55), 2.0, true)
	draw_line(Vector2(-24, 0), Vector2(24, 0), ring_color, 3.0)
	draw_line(Vector2(0, -24), Vector2(0, 24), ring_color, 3.0)
