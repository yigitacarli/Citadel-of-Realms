class_name VfxHelper
extends RefCounted

static var _glow_tex: GradientTexture2D = null


static func _get_glow_tex() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(0.5, 0.0)
		_glow_tex.width = 24
		_glow_tex.height = 24
	return _glow_tex


static func spawn_damage_number(parent: Node2D, world_pos: Vector2, amount: int, is_crit: bool = false, custom_label: String = "") -> void:
	if parent == null:
		return
	var lbl := Label.new()
	lbl.text = custom_label if not custom_label.is_empty() else (("KRİTİK! %d" % amount) if is_crit else str(amount))
	lbl.position = world_pos + Vector2(randf_range(-26.0, 26.0), randf_range(-12.0, 12.0))
	lbl.z_index = 40
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", FortressStyle.title_font() if is_crit else FortressStyle.body_font())
	lbl.add_theme_font_size_override("font_size", 32 if is_crit else 24)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28, 1.0) if is_crit else Color(0.98, 0.94, 0.86, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.96))
	lbl.add_theme_constant_override("outline_size", 6 if is_crit else 5)
	parent.add_child(lbl)

	if is_crit:
		lbl.scale = Vector2(1.45, 1.45)
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	if is_crit:
		tw.tween_property(lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - (74.0 if is_crit else 48.0), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)


static func spawn_wall_impact(parent: Node2D, world_pos: Vector2, is_heavy: bool = false) -> void:
	if parent == null:
		return
	var debris := _make_glow_particles(
		world_pos,
		Color(0.72, 0.66, 0.56, 0.95),
		14 if is_heavy else 7,
		0.42,
		85.0,
		240.0 if is_heavy else 160.0,
		Vector2(0.0, 420.0),
		0.40,
		0.95 if is_heavy else 0.65
	)
	debris.direction = Vector2(1.0, -0.45)
	debris.spread = 58.0
	debris.z_index = 28
	parent.add_child(debris)
	var tw: Tween = debris.create_tween()
	tw.tween_interval(0.52)
	tw.tween_callback(debris.queue_free)


static func spawn_death_burst(parent: Node2D, world_pos: Vector2, is_boss: bool = false) -> void:
	if parent == null:
		return
	var puff := _make_glow_particles(
		world_pos + Vector2(0.0, -28.0),
		Color(1.0, 0.72, 0.28, 0.95) if is_boss else Color(0.84, 0.78, 0.66, 0.72),
		28 if is_boss else 10,
		0.55 if is_boss else 0.34,
		70.0,
		290.0 if is_boss else 145.0,
		Vector2(0.0, -40.0),
		0.65 if is_boss else 0.40,
		1.45 if is_boss else 0.85
	)
	puff.z_index = 29
	parent.add_child(puff)
	if is_boss:
		_spawn_ring(parent, world_pos + Vector2(0.0, -20.0), 220.0, Color(1.0, 0.68, 0.18, 0.25), Color(1.0, 0.90, 0.45, 0.95), 0.55)
	var tw: Tween = puff.create_tween()
	tw.tween_interval(0.65)
	tw.tween_callback(puff.queue_free)


static func spawn_hit_sparks(parent: Node2D, world_pos: Vector2, tint: Color = Color(1.0, 0.88, 0.42, 1.0), amount: int = 8) -> void:
	if parent == null:
		return
	var p := _make_glow_particles(world_pos, tint, amount, 0.28, 90.0, 240.0, Vector2(0.0, 280.0), 0.35, 0.72)
	p.z_index = 30
	parent.add_child(p)
	var tw: Tween = p.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)


static func spawn_skill_vfx(parent: Node2D, center: Vector2, radius: float, skill_id: String) -> void:
	if parent == null:
		return
	match skill_id:
		"lightning_strike":
			_spawn_ground_mark(parent, center, radius * 0.55, Color(0.10, 0.12, 0.16, 0.42), 1.4)
			_spawn_lightning_vfx(parent, center, radius, 4)
		"chain_tempest":
			_spawn_ground_mark(parent, center, radius * 0.65, Color(0.10, 0.12, 0.18, 0.46), 1.6)
			_spawn_lightning_vfx(parent, center, radius, 8)
		"fire_rain":
			_spawn_ground_mark(parent, center, radius * 0.82, Color(0.12, 0.06, 0.04, 0.46), 2.0)
			_spawn_fire_rain_vfx(parent, center, radius, 12, 1.0)
		"meteor_storm":
			_spawn_ground_mark(parent, center, radius * 0.95, Color(0.14, 0.05, 0.03, 0.52), 2.4)
			_spawn_fire_rain_vfx(parent, center, radius, 20, 1.45)
		"frost_nova":
			_spawn_ground_mark(parent, center, radius * 0.88, Color(0.62, 0.86, 0.98, 0.30), 2.2)
			_spawn_frost_nova_vfx(parent, center, radius, 10, 1.0)
		"glacial_wall":
			_spawn_ground_mark(parent, center, radius * 0.95, Color(0.58, 0.86, 1.0, 0.34), 2.5)
			_spawn_frost_nova_vfx(parent, center, radius, 18, 1.38)
		"wind_blade":
			_spawn_wind_blade_vfx(parent, center, radius)
		"earth_quake":
			_spawn_ground_mark(parent, center, radius * 0.85, Color(0.14, 0.10, 0.06, 0.45), 2.0)
			_spawn_earth_quake_vfx(parent, center, radius)
		"void_rift":
			_spawn_ground_mark(parent, center, radius * 0.78, Color(0.12, 0.05, 0.18, 0.44), 2.0)
			_spawn_void_rift_vfx(parent, center, radius)
		_:
			_spawn_lightning_vfx(parent, center, radius, 4)


static func _spawn_ground_mark(parent: Node2D, center: Vector2, radius: float, tint: Color, duration: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = _get_glow_tex()
	spr.global_position = center
	spr.z_index = -2
	var s: float = maxf(2.0, (radius * 2.0) / 24.0)
	spr.scale = Vector2(s, s * 0.62)
	spr.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	parent.add_child(spr)
	var tw: Tween = spr.create_tween()
	tw.tween_property(spr, "modulate:a", tint.a, 0.14)
	tw.tween_interval(maxf(0.2, duration * 0.45))
	tw.tween_property(spr, "modulate:a", 0.0, duration * 0.55)
	tw.tween_callback(spr.queue_free)


static func _make_glow_particles(pos: Vector2, tint: Color, amount: int, life: float, vmin: float, vmax: float, grav: Vector2, smin: float, smax: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _get_glow_tex()
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.90
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = grav
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.color = tint
	return p


static func _spawn_ring(parent: Node2D, center: Vector2, radius: float, fill: Color, border: Color, duration: float) -> void:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(32):
		var a: float = TAU * float(i) / 32.0
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.72))
	poly.polygon = pts
	poly.color = fill
	poly.position = center
	poly.scale = Vector2(0.28, 0.28)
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
	tw.tween_property(poly, "modulate:a", 0.0, duration).set_delay(0.14)
	tw.chain().tween_callback(poly.queue_free)


static func _spawn_lightning_vfx(parent: Node2D, center: Vector2, radius: float, bolt_count: int) -> void:
	_spawn_ring(parent, center, radius, Color(0.35, 0.78, 1.0, 0.34), Color(0.82, 0.97, 1.0, 0.95), 0.55)
	if bolt_count > 4:
		_spawn_ring(parent, center, radius * 0.62, Color(0.55, 0.88, 1.0, 0.28), Color(0.95, 1.0, 1.0, 0.95), 0.42)

	for b in range(bolt_count):
		var target_pt: Vector2 = center if b == 0 else center + Vector2(randf_range(-radius * 0.72, radius * 0.72), randf_range(-radius * 0.48, radius * 0.48))
		var glow := Line2D.new()
		glow.width = 24.0 if b == 0 else 14.0
		glow.default_color = Color(0.35, 0.78, 1.0, 0.55)
		glow.z_index = 34
		var core := Line2D.new()
		core.width = 7.0 if b == 0 else 4.0
		core.default_color = Color(0.96, 0.99, 1.0, 1.0)
		core.z_index = 35
		var bpts := PackedVector2Array()
		for i in range(9):
			var frac: float = float(i) / 8.0
			var jitter: float = 0.0 if (i == 0 or i == 8) else randf_range(-44.0, 44.0)
			bpts.append(Vector2(target_pt.x + jitter, lerpf(-40.0, target_pt.y, frac)))
		glow.points = bpts
		core.points = bpts
		parent.add_child(glow)
		parent.add_child(core)
		var delay: float = float(b) * 0.045
		var btw: Tween = glow.create_tween()
		btw.tween_interval(delay)
		btw.tween_property(glow, "modulate:a", 0.0, 0.34)
		btw.tween_callback(glow.queue_free)
		var ctw: Tween = core.create_tween()
		ctw.tween_interval(delay)
		ctw.tween_property(core, "modulate:a", 0.0, 0.26)
		ctw.tween_callback(core.queue_free)

	var sparks := _make_glow_particles(center, Color(0.65, 0.95, 1.0, 1.0), 28 + bolt_count * 3, 0.52, 160.0, 420.0, Vector2(0.0, 260.0), 0.45, 1.05)
	sparks.z_index = 36
	parent.add_child(sparks)
	var ptw: Tween = sparks.create_tween()
	ptw.tween_interval(0.75)
	ptw.tween_callback(sparks.queue_free)


static func _spawn_fire_rain_vfx(parent: Node2D, center: Vector2, radius: float, count: int, scale_mult: float) -> void:
	_spawn_ring(parent, center, radius, Color(1.0, 0.34, 0.08, 0.34), Color(1.0, 0.72, 0.22, 0.95), 0.95)
	for i in range(count):
		var angle: float = randf_range(0.0, TAU)
		var dist: float = sqrt(randf()) * radius * 0.85
		var hit_pt: Vector2 = center + Vector2(cos(angle) * dist, sin(angle) * dist * 0.68)
		var start_pt: Vector2 = hit_pt + Vector2(-280.0, -540.0)

		var meteor := Node2D.new()
		meteor.position = start_pt
		meteor.scale = Vector2.ONE * scale_mult
		meteor.z_index = 35
		var tail := Polygon2D.new()
		tail.color = Color(1.0, 0.42, 0.08, 0.82)
		tail.polygon = PackedVector2Array([Vector2(-40, -78), Vector2(-10, -24), Vector2(10, -16), Vector2(0, 12), Vector2(-16, 4)])
		meteor.add_child(tail)
		var head := Polygon2D.new()
		head.color = Color(1.0, 0.92, 0.45, 1.0)
		head.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(0, -12), Vector2(12, 0), Vector2(0, 12)])
		meteor.add_child(head)
		parent.add_child(meteor)

		var delay: float = float(i) * 0.04
		var mtw: Tween = meteor.create_tween()
		mtw.tween_interval(delay)
		mtw.tween_property(meteor, "position", hit_pt, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		mtw.tween_callback(func() -> void:
			spawn_hit_sparks(parent, hit_pt, Color(1.0, 0.52, 0.14, 1.0), 10)
			meteor.queue_free()
		)


static func _spawn_frost_nova_vfx(parent: Node2D, center: Vector2, radius: float, spikes: int, height_mult: float) -> void:
	_spawn_ring(parent, center, radius, Color(0.35, 0.82, 1.0, 0.38), Color(0.85, 0.98, 1.0, 0.95), 0.80)
	for i in range(spikes):
		var a: float = TAU * float(i) / float(spikes) + randf_range(-0.16, 0.16)
		var d: float = randf_range(radius * 0.22, radius * 0.86)
		var pos: Vector2 = center + Vector2(cos(a) * d, sin(a) * d * 0.68)
		var shard := Polygon2D.new()
		shard.position = pos
		shard.z_index = 33
		shard.color = Color(0.70, 0.95, 1.0, 0.92)
		var h: float = randf_range(38.0, 72.0) * height_mult
		shard.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(-5, -h * 0.7), Vector2(0, -h), Vector2(6, -h * 0.65), Vector2(13, 0)])
		shard.scale = Vector2(1.0, 0.1)
		parent.add_child(shard)
		var stw: Tween = shard.create_tween()
		stw.tween_property(shard, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stw.tween_interval(0.42)
		stw.tween_property(shard, "modulate:a", 0.0, 0.35)
		stw.tween_callback(shard.queue_free)

	var snow := _make_glow_particles(center, Color(0.82, 0.97, 1.0, 1.0), 32, 0.72, 80.0, 260.0, Vector2(0.0, 50.0), 0.45, 0.95)
	snow.z_index = 36
	parent.add_child(snow)
	var ptw: Tween = snow.create_tween()
	ptw.tween_interval(0.9)
	ptw.tween_callback(snow.queue_free)


static func _spawn_wind_blade_vfx(parent: Node2D, center: Vector2, radius: float) -> void:
	_spawn_ring(parent, center, radius, Color(0.32, 0.92, 0.66, 0.24), Color(0.74, 1.0, 0.88, 0.92), 0.62)
	var vortex := Node2D.new()
	vortex.position = center
	vortex.scale = Vector2(0.35, 0.35)
	vortex.z_index = 34
	parent.add_child(vortex)

	for arm in range(3):
		var arc := Line2D.new()
		arc.width = 11.0
		arc.default_color = Color(0.68, 1.0, 0.86, 0.92)
		var pts := PackedVector2Array()
		var base_a: float = TAU * float(arm) / 3.0
		for s in range(11):
			var frac: float = float(s) / 10.0
			var a: float = base_a + frac * 1.65
			var r: float = radius * (0.28 + frac * 0.68)
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.70))
		arc.points = pts
		vortex.add_child(arc)

	var tw: Tween = vortex.create_tween()
	tw.set_parallel(true)
	tw.tween_property(vortex, "rotation", TAU * 1.15, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(vortex, "scale", Vector2(1.08, 1.08), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(vortex, "modulate:a", 0.0, 0.42).set_delay(0.18)
	tw.chain().tween_callback(vortex.queue_free)

	var gusts := _make_glow_particles(center, Color(0.72, 1.0, 0.88, 0.95), 28, 0.55, 180.0, 420.0, Vector2(0.0, -40.0), 0.4, 0.85)
	gusts.z_index = 35
	parent.add_child(gusts)
	var gtw: Tween = gusts.create_tween()
	gtw.tween_interval(0.7)
	gtw.tween_callback(gusts.queue_free)


static func _spawn_earth_quake_vfx(parent: Node2D, center: Vector2, radius: float) -> void:
	_spawn_ring(parent, center, radius, Color(0.55, 0.36, 0.16, 0.36), Color(0.95, 0.68, 0.28, 0.95), 0.85)
	for i in range(6):
		var base_a: float = TAU * float(i) / 6.0 + randf_range(-0.2, 0.2)
		var chasm := Line2D.new()
		chasm.width = 14.0
		chasm.default_color = Color(0.12, 0.08, 0.05, 0.95)
		chasm.z_index = 26
		var glow := Line2D.new()
		glow.width = 5.0
		glow.default_color = Color(1.0, 0.58, 0.16, 0.92)
		glow.z_index = 27
		var pts := PackedVector2Array([center])
		for s in range(1, 5):
			var frac: float = float(s) / 4.0
			var a: float = base_a + randf_range(-0.18, 0.18)
			var r: float = radius * frac * 0.92
			pts.append(center + Vector2(cos(a) * r, sin(a) * r * 0.68))
		chasm.points = pts
		glow.points = pts
		parent.add_child(chasm)
		parent.add_child(glow)
		var tw1: Tween = chasm.create_tween()
		tw1.tween_interval(0.45)
		tw1.tween_property(chasm, "modulate:a", 0.0, 0.45)
		tw1.tween_callback(chasm.queue_free)
		var tw2: Tween = glow.create_tween()
		tw2.tween_interval(0.40)
		tw2.tween_property(glow, "modulate:a", 0.0, 0.42)
		tw2.tween_callback(glow.queue_free)

	var dust := _make_glow_particles(center, Color(0.94, 0.68, 0.34, 0.95), 34, 0.65, 130.0, 340.0, Vector2(0.0, 320.0), 0.55, 1.15)
	dust.z_index = 35
	parent.add_child(dust)
	var dtw: Tween = dust.create_tween()
	dtw.tween_interval(0.85)
	dtw.tween_callback(dust.queue_free)


static func _spawn_void_rift_vfx(parent: Node2D, center: Vector2, radius: float) -> void:
	_spawn_ring(parent, center, radius, Color(0.36, 0.12, 0.64, 0.38), Color(0.84, 0.52, 1.0, 0.96), 0.95)
	var hole := Node2D.new()
	hole.position = center
	hole.z_index = 34
	parent.add_child(hole)

	var core := Polygon2D.new()
	var cpts := PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		cpts.append(Vector2(cos(a) * 58.0, sin(a) * 42.0))
	core.polygon = cpts
	core.color = Color(0.06, 0.02, 0.12, 0.96)
	hole.add_child(core)

	var rim := Line2D.new()
	var rpts := PackedVector2Array(cpts)
	rpts.append(cpts[0])
	rim.points = rpts
	rim.width = 7.0
	rim.default_color = Color(0.82, 0.46, 1.0, 0.98)
	hole.add_child(rim)

	hole.scale = Vector2(0.2, 0.2)
	var htw: Tween = hole.create_tween()
	htw.tween_property(hole, "scale", Vector2(1.25, 1.25), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	htw.parallel().tween_property(hole, "rotation", -TAU * 0.85, 0.85)
	htw.tween_property(hole, "scale", Vector2(0.05, 0.05), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	htw.tween_callback(hole.queue_free)

	var stars := _make_glow_particles(center, Color(0.82, 0.48, 1.0, 1.0), 38, 0.72, 120.0, 340.0, Vector2.ZERO, 0.45, 1.0)
	stars.z_index = 36
	parent.add_child(stars)
	var stw: Tween = stars.create_tween()
	stw.tween_interval(0.95)
	stw.tween_callback(stars.queue_free)
