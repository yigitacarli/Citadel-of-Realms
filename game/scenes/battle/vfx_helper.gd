class_name VfxHelper
extends RefCounted


static func spawn_damage_number(parent: Node2D, world_pos: Vector2, amount: int, is_crit: bool = false) -> void:
	if parent == null:
		return
	var lbl := Label.new()
	lbl.text = ("%d!" % amount) if is_crit else str(amount)
	lbl.position = world_pos + Vector2(randf_range(-18.0, 18.0), randf_range(-10.0, 10.0))
	lbl.z_index = 40
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 34 if is_crit else 24)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.2, 1.0) if is_crit else Color(1.0, 0.96, 0.9, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	parent.add_child(lbl)

	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - (64.0 if is_crit else 46.0), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.62).set_delay(0.16)
	tw.chain().tween_callback(lbl.queue_free)


static func spawn_hit_sparks(parent: Node2D, world_pos: Vector2, tint: Color = Color(1.0, 0.88, 0.42, 1.0)) -> void:
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.position = world_pos
	p.z_index = 30
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 8
	p.lifetime = 0.28
	p.spread = 180.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 230.0
	p.gravity = Vector2(0.0, 320.0)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = tint
	parent.add_child(p)
	var tw: Tween = p.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)


static func spawn_skill_vfx(parent: Node2D, center: Vector2, radius: float, skill_id: String) -> void:
	if parent == null:
		return
	var is_lightning: bool = skill_id == "lightning_strike"
	var ring_color: Color = Color(0.45, 0.85, 1.0, 0.62) if is_lightning else Color(1.0, 0.42, 0.14, 0.56)

	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	poly.polygon = pts
	poly.color = ring_color
	poly.position = center
	poly.z_index = 20
	parent.add_child(poly)
	var tw: Tween = poly.create_tween()
	tw.tween_property(poly, "modulate:a", 0.0, 0.42)
	tw.tween_callback(poly.queue_free)

	if is_lightning:
		var bolt := Line2D.new()
		bolt.width = 10.0
		bolt.default_color = Color(0.85, 0.96, 1.0, 1.0)
		bolt.z_index = 35
		var bpts := PackedVector2Array()
		var top_y: float = 0.0
		var steps: int = 7
		for i in range(steps + 1):
			var frac: float = float(i) / float(steps)
			var jitter: float = 0.0 if (i == 0 or i == steps) else randf_range(-34.0, 34.0)
			bpts.append(Vector2(center.x + jitter, lerpf(top_y, center.y, frac)))
		bolt.points = bpts
		parent.add_child(bolt)
		var btw: Tween = bolt.create_tween()
		btw.tween_property(bolt, "modulate:a", 0.0, 0.28)
		btw.tween_callback(bolt.queue_free)

	var burst := CPUParticles2D.new()
	burst.position = center + (Vector2.ZERO if is_lightning else Vector2(0.0, -180.0))
	burst.z_index = 32
	burst.emitting = true
	burst.one_shot = true
	burst.explosiveness = 0.85 if is_lightning else 0.45
	burst.amount = 24
	burst.lifetime = 0.55
	burst.spread = 180.0 if is_lightning else 65.0
	burst.direction = Vector2(0.0, 1.0)
	burst.initial_velocity_min = 140.0
	burst.initial_velocity_max = 360.0
	burst.gravity = Vector2(0.0, 260.0)
	burst.scale_amount_min = 6.0
	burst.scale_amount_max = 13.0
	burst.color = Color(0.65, 0.92, 1.0, 1.0) if is_lightning else Color(1.0, 0.52, 0.14, 1.0)
	parent.add_child(burst)
	var ptw: Tween = burst.create_tween()
	ptw.tween_interval(0.75)
	ptw.tween_callback(burst.queue_free)
