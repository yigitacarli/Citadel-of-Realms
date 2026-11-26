class_name VfxHelper
extends RefCounted


static func spawn_damage_number(parent: Node2D, world_pos: Vector2, amount: int, is_crit: bool = false, custom_label: String = "") -> void:
	if parent == null:
		return
	var lbl := Label.new()
	if not custom_label.is_empty():
		lbl.text = custom_label
	else:
		lbl.text = ("%d!" % amount) if is_crit else str(amount)
	lbl.position = world_pos + Vector2(randf_range(-18.0, 18.0), randf_range(-10.0, 10.0))
	lbl.z_index = 40
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 32 if is_crit else 24)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.2, 1.0) if is_crit else Color(1.0, 0.96, 0.9, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	parent.add_child(lbl)

	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - (68.0 if is_crit else 46.0), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.16)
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
	match skill_id:
		"lightning_strike":
			_spawn_lightning_vfx(parent, center, radius)
		"fire_rain":
			_spawn_fire_rain_vfx(parent, center, radius)
		"frost_nova":
			_spawn_frost_nova_vfx(parent, center, radius)


static func _spawn_ring(parent: Node2D, center: Vector2, radius: float, fill: Color, border: Color, duration: float) -> void:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(32):
		var a: float = TAU * float(i) / 32.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	poly.polygon = pts
	poly.color = fill
	poly.position = center
	poly.scale = Vector2(0.3, 0.3)
	poly.z_index = 18
	parent.add_child(poly)

	var outline := Line2D.new()
	var lpts := PackedVector2Array(pts)
	lpts.append(pts[0])
	outline.points = lpts
	outline.width = 5.0
	outline.default_color = border
	poly.add_child(outline)

	var tw: Tween = poly.create_tween()
	tw.set_parallel(true)
	tw.tween_property(poly, "scale", Vector2(1.05, 1.05), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(poly, "modulate:a", 0.0, duration).set_delay(0.12)
	tw.chain().tween_callback(poly.queue_free)


static func _spawn_lightning_vfx(parent: Node2D, center: Vector2, radius: float) -> void:
	_spawn_ring(parent, center, radius, Color(0.35, 0.78, 1.0, 0.35), Color(0.8, 0.96, 1.0, 0.95), 0.5)

	# 4 branching lightning bolts slamming down into the AoE
	for b in range(4):
		var target_pt: Vector2 = center if b == 0 else center + Vector2(randf_range(-radius * 0.65, radius * 0.65), randf_range(-radius * 0.45, radius * 0.45))
		var glow := Line2D.new()
		glow.width = 22.0 if b == 0 else 14.0
		glow.default_color = Color(0.35, 0.75, 1.0, 0.55)
		glow.z_index = 34
		var core := Line2D.new()
		core.width = 7.0 if b == 0 else 4.0
		core.default_color = Color(0.95, 0.99, 1.0, 1.0)
		core.z_index = 35
		var bpts := PackedVector2Array()
		var steps: int = 8
		for i in range(steps + 1):
			var frac: float = float(i) / float(steps)
			var jitter: float = 0.0 if (i == 0 or i == steps) else randf_range(-42.0, 42.0)
			bpts.append(Vector2(target_pt.x + jitter, lerpf(-40.0, target_pt.y, frac)))
		glow.points = bpts
		core.points = bpts
		parent.add_child(glow)
		parent.add_child(core)
		var delay: float = float(b) * 0.05
		var btw: Tween = glow.create_tween()
		btw.tween_interval(delay)
		btw.tween_property(glow, "modulate:a", 0.0, 0.32)
		btw.tween_callback(glow.queue_free)
		var ctw: Tween = core.create_tween()
		ctw.tween_interval(delay)
		ctw.tween_property(core, "modulate:a", 0.0, 0.26)
		ctw.tween_callback(core.queue_free)

	var sparks := CPUParticles2D.new()
	sparks.position = center
	sparks.z_index = 36
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = 34
	sparks.lifetime = 0.5
	sparks.spread = 180.0
	sparks.initial_velocity_min = 160.0
	sparks.initial_velocity_max = 420.0
	sparks.gravity = Vector2(0.0, 280.0)
	sparks.scale_amount_min = 5.0
	sparks.scale_amount_max = 11.0
	sparks.color = Color(0.65, 0.95, 1.0, 1.0)
	parent.add_child(sparks)
	var ptw: Tween = sparks.create_tween()
	ptw.tween_interval(0.7)
	ptw.tween_callback(sparks.queue_free)


static func _spawn_fire_rain_vfx(parent: Node2D, center: Vector2, radius: float) -> void:
	_spawn_ring(parent, center, radius, Color(1.0, 0.36, 0.08, 0.32), Color(1.0, 0.72, 0.2, 0.95), 0.9)

	# 12 diagonal flaming meteors slamming into the target area
	for i in range(12):
		var angle: float = randf_range(0.0, TAU)
		var dist: float = sqrt(randf()) * radius * 0.85
		var hit_pt: Vector2 = center + Vector2(cos(angle) * dist, sin(angle) * dist * 0.7)
		var start_pt: Vector2 = hit_pt + Vector2(-260.0, -520.0)

		var meteor := Node2D.new()
		meteor.position = start_pt
		meteor.z_index = 35
		var tail := Polygon2D.new()
		tail.color = Color(1.0, 0.45, 0.1, 0.8)
		tail.polygon = PackedVector2Array([Vector2(-38, -76), Vector2(-10, -24), Vector2(10, -16), Vector2(0, 12), Vector2(-16, 4)])
		meteor.add_child(tail)
		var head := Polygon2D.new()
		head.color = Color(1.0, 0.92, 0.45, 1.0)
		head.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(0, -12), Vector2(12, 0), Vector2(0, 12)])
		meteor.add_child(head)
		parent.add_child(meteor)

		var delay: float = float(i) * 0.045
		var mtw: Tween = meteor.create_tween()
		mtw.tween_interval(delay)
		mtw.tween_property(meteor, "position", hit_pt, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		mtw.tween_callback(func() -> void:
			spawn_hit_sparks(parent, hit_pt, Color(1.0, 0.55, 0.15, 1.0))
			meteor.queue_free()
		)


static func _spawn_frost_nova_vfx(parent: Node2D, center: Vector2, radius: float) -> void:
	_spawn_ring(parent, center, radius, Color(0.35, 0.82, 1.0, 0.38), Color(0.85, 0.98, 1.0, 0.95), 0.75)

	# 10 jagged ice crystals erupting around the freeze zone
	for i in range(10):
		var a: float = TAU * float(i) / 10.0 + randf_range(-0.18, 0.18)
		var d: float = randf_range(radius * 0.25, radius * 0.85)
		var pos: Vector2 = center + Vector2(cos(a) * d, sin(a) * d * 0.75)
		var shard := Polygon2D.new()
		shard.position = pos
		shard.z_index = 33
		shard.color = Color(0.68, 0.94, 1.0, 0.92)
		var h: float = randf_range(38.0, 68.0)
		shard.polygon = PackedVector2Array([Vector2(-11, 0), Vector2(-4, -h * 0.7), Vector2(0, -h), Vector2(6, -h * 0.65), Vector2(12, 0)])
		shard.scale = Vector2(1.0, 0.1)
		parent.add_child(shard)
		var stw: Tween = shard.create_tween()
		stw.tween_property(shard, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stw.tween_interval(0.38)
		stw.tween_property(shard, "modulate:a", 0.0, 0.35)
		stw.tween_callback(shard.queue_free)

	var snow := CPUParticles2D.new()
	snow.position = center
	snow.z_index = 36
	snow.emitting = true
	snow.one_shot = true
	snow.explosiveness = 0.75
	snow.amount = 30
	snow.lifetime = 0.7
	snow.spread = 180.0
	snow.initial_velocity_min = 80.0
	snow.initial_velocity_max = 260.0
	snow.gravity = Vector2(0.0, 60.0)
	snow.scale_amount_min = 5.0
	snow.scale_amount_max = 10.0
	snow.color = Color(0.82, 0.97, 1.0, 1.0)
	parent.add_child(snow)
	var ptw: Tween = snow.create_tween()
	ptw.tween_interval(0.9)
	ptw.tween_callback(snow.queue_free)
