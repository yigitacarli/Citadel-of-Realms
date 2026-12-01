class_name RealmAtmosphere
extends Node2D

static var _soft_dot_tex: GradientTexture2D = null
static var _wall_shadow_tex: GradientTexture2D = null


func setup(realm_id: String, wall_front_x: float) -> void:
	z_index = 15
	_add_wall_contact_shadow(wall_front_x)
	_add_realm_particles(realm_id)
	_add_arena_vignette(realm_id)


func _add_wall_contact_shadow(wall_front_x: float) -> void:
	if _wall_shadow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([
			Color(0.01, 0.01, 0.02, 0.52),
			Color(0.01, 0.01, 0.02, 0.22),
			Color(0.01, 0.01, 0.02, 0.0),
		])
		_wall_shadow_tex = GradientTexture2D.new()
		_wall_shadow_tex.gradient = g
		_wall_shadow_tex.width = 128
		_wall_shadow_tex.height = 4
		_wall_shadow_tex.fill_from = Vector2(0.0, 0.5)
		_wall_shadow_tex.fill_to = Vector2(1.0, 0.5)
	var spr := Sprite2D.new()
	spr.name = "WallGroundShadow"
	spr.texture = _wall_shadow_tex
	spr.centered = false
	spr.position = Vector2(wall_front_x - 36.0, 0.0)
	spr.scale = Vector2(1.15, 1080.0 / 4.0)
	spr.z_index = -18
	add_child(spr)


func _add_realm_particles(realm_id: String) -> void:
	var p := CPUParticles2D.new()
	p.name = "AmbientParticles"
	p.texture = _get_soft_dot()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(960.0, 540.0)
	p.position = Vector2(960.0, 540.0)
	p.preprocess = 3.0
	p.emitting = true
	p.z_index = 22

	match realm_id:
		"desert":
			p.amount = 42
			p.lifetime = 3.2
			p.direction = Vector2(-1.0, 0.14)
			p.spread = 10.0
			p.initial_velocity_min = 190.0
			p.initial_velocity_max = 340.0
			p.gravity = Vector2.ZERO
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.65
			p.color = Color(0.96, 0.78, 0.50, 0.34)
		"snow":
			p.amount = 64
			p.lifetime = 5.5
			p.direction = Vector2(-0.55, 1.0)
			p.spread = 22.0
			p.initial_velocity_min = 55.0
			p.initial_velocity_max = 125.0
			p.gravity = Vector2(-12.0, 22.0)
			p.scale_amount_min = 0.22
			p.scale_amount_max = 0.62
			p.color = Color(0.88, 0.96, 1.0, 0.55)
		"volcano":
			p.amount = 48
			p.lifetime = 3.4
			p.direction = Vector2(-0.35, -1.0)
			p.spread = 32.0
			p.initial_velocity_min = 60.0
			p.initial_velocity_max = 145.0
			p.gravity = Vector2(-10.0, -18.0)
			p.scale_amount_min = 0.18
			p.scale_amount_max = 0.48
			p.color = Color(1.0, 0.52, 0.14, 0.68)
		"shadow":
			p.amount = 36
			p.lifetime = 4.6
			p.direction = Vector2(-0.2, -1.0)
			p.spread = 45.0
			p.initial_velocity_min = 24.0
			p.initial_velocity_max = 58.0
			p.gravity = Vector2(0.0, -8.0)
			p.scale_amount_min = 0.30
			p.scale_amount_max = 0.78
			p.color = Color(0.72, 0.46, 1.0, 0.40)
		"steampunk":
			p.amount = 36
			p.lifetime = 3.8
			p.direction = Vector2(-0.4, -1.0)
			p.spread = 28.0
			p.initial_velocity_min = 45.0
			p.initial_velocity_max = 105.0
			p.gravity = Vector2(-8.0, -12.0)
			p.scale_amount_min = 0.28
			p.scale_amount_max = 0.72
			p.color = Color(0.95, 0.80, 0.54, 0.36)
		"cyberpunk":
			p.amount = 54
			p.lifetime = 1.9
			p.direction = Vector2(-0.28, 1.0)
			p.spread = 6.0
			p.initial_velocity_min = 320.0
			p.initial_velocity_max = 460.0
			p.gravity = Vector2.ZERO
			p.scale_amount_min = 0.16
			p.scale_amount_max = 0.36
			p.color = Color(0.32, 0.94, 1.0, 0.44)
		"cosmic":
			p.amount = 52
			p.lifetime = 5.2
			p.direction = Vector2(-1.0, -0.15)
			p.spread = 180.0
			p.initial_velocity_min = 12.0
			p.initial_velocity_max = 44.0
			p.gravity = Vector2.ZERO
			p.scale_amount_min = 0.20
			p.scale_amount_max = 0.58
			p.color = Color(0.84, 0.68, 1.0, 0.56)
		_:
			# Forest: floating warm sunlit pollen & fireflies
			p.amount = 38
			p.lifetime = 5.0
			p.direction = Vector2(-0.35, -0.45)
			p.spread = 65.0
			p.initial_velocity_min = 16.0
			p.initial_velocity_max = 46.0
			p.gravity = Vector2(0.0, -4.0)
			p.scale_amount_min = 0.22
			p.scale_amount_max = 0.56
			p.color = Color(1.0, 0.92, 0.52, 0.46)
	add_child(p)


func _add_arena_vignette(realm_id: String) -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.64, 1.0])
	var edge_col := Color(0.02, 0.02, 0.04, 0.40)
	match realm_id:
		"desert": edge_col = Color(0.10, 0.04, 0.01, 0.34)
		"snow": edge_col = Color(0.02, 0.06, 0.12, 0.34)
		"volcano": edge_col = Color(0.12, 0.02, 0.01, 0.42)
		"shadow": edge_col = Color(0.04, 0.01, 0.09, 0.46)
		"cosmic": edge_col = Color(0.03, 0.01, 0.08, 0.46)
	grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), edge_col])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.54, 0.50)
	tex.fill_to = Vector2(1.0, 0.50)
	tex.width = 256
	tex.height = 144
	var vig := Sprite2D.new()
	vig.name = "ArenaVignette"
	vig.texture = tex
	vig.position = Vector2(960.0, 540.0)
	vig.scale = Vector2(1920.0 / 256.0, 1080.0 / 144.0)
	vig.z_index = 26
	add_child(vig)


static func _get_soft_dot() -> Texture2D:
	if _soft_dot_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.45), Color(1.0, 1.0, 1.0, 0.0)])
		_soft_dot_tex = GradientTexture2D.new()
		_soft_dot_tex.gradient = g
		_soft_dot_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot_tex.fill_from = Vector2(0.5, 0.5)
		_soft_dot_tex.fill_to = Vector2(0.5, 0.0)
		_soft_dot_tex.width = 24
		_soft_dot_tex.height = 24
	return _soft_dot_tex
