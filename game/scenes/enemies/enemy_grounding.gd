class_name EnemyGrounding
extends RefCounted

const SHADER: Shader = preload("res://assets/shaders/enemy_sprite_grounding.gdshader")

static var _material_cache: Dictionary = {}
static var _shadow_tex: GradientTexture2D = null
static var _dust_tex: GradientTexture2D = null


static func get_realm_tint() -> Color:
	var realm: Dictionary = DataDB.get_realm_for_stage(GameState.current_stage)
	var hex: String = str(realm.get("tint", "#ffffff"))
	return Color.html(hex) if not hex.is_empty() else Color.WHITE


static func apply_grounding_material(target: CanvasItem, realm_tint: Color) -> void:
	if target == null:
		return
	var key: String = realm_tint.to_html(false)
	var mat: ShaderMaterial = _material_cache.get(key) as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("realm_tint", realm_tint)
		mat.set_shader_parameter("realm_blend", 0.18)
		mat.set_shader_parameter("saturation", 0.88)
		mat.set_shader_parameter("highlight_compress", 0.15)
		mat.set_shader_parameter("outline_px", 1.1)
		_material_cache[key] = mat
	target.material = mat


static func create_soft_shadow(rx: float, ry: float) -> Sprite2D:
	if _shadow_tex == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		grad.colors = PackedColorArray([
			Color(0.02, 0.02, 0.03, 0.54),
			Color(0.02, 0.02, 0.03, 0.28),
			Color(0.02, 0.02, 0.03, 0.0),
		])
		_shadow_tex = GradientTexture2D.new()
		_shadow_tex.gradient = grad
		_shadow_tex.fill = GradientTexture2D.FILL_RADIAL
		_shadow_tex.fill_from = Vector2(0.5, 0.5)
		_shadow_tex.fill_to = Vector2(0.5, 0.0)
		_shadow_tex.width = 64
		_shadow_tex.height = 64
	var shadow := Sprite2D.new()
	shadow.name = "GroundShadow"
	shadow.texture = _shadow_tex
	shadow.z_index = -1
	shadow.position = Vector2(0.0, -2.0)
	shadow.scale = Vector2((rx * 2.15) / 64.0, (ry * 2.15) / 64.0)
	return shadow


static func spawn_footstep_dust(host: Node, world_pos: Vector2, realm_tint: Color, is_heavy: bool) -> void:
	if host == null or not host.is_inside_tree():
		return
	var parent: Node = host.get_parent()
	if parent == null:
		return
	if _dust_tex == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.36),
			Color(1.0, 1.0, 1.0, 0.14),
			Color(1.0, 1.0, 1.0, 0.0),
		])
		_dust_tex = GradientTexture2D.new()
		_dust_tex.gradient = grad
		_dust_tex.fill = GradientTexture2D.FILL_RADIAL
		_dust_tex.fill_from = Vector2(0.5, 0.5)
		_dust_tex.fill_to = Vector2(0.5, 0.0)
		_dust_tex.width = 32
		_dust_tex.height = 32
	var dust := Sprite2D.new()
	dust.texture = _dust_tex
	dust.z_index = -2
	dust.global_position = world_pos + Vector2(randf_range(4.0, 14.0), randf_range(-3.0, 3.0))
	var base_scale: float = 0.65 if is_heavy else 0.42
	dust.scale = Vector2(base_scale, base_scale * 0.55)
	var dust_col: Color = Color(0.76, 0.72, 0.64, 1.0).lerp(realm_tint, 0.45)
	dust.modulate = Color(dust_col.r, dust_col.g, dust_col.b, 0.75)
	parent.add_child(dust)
	var tw: Tween = dust.create_tween()
	tw.set_parallel(true)
	tw.tween_property(dust, "global_position", dust.global_position + Vector2(randf_range(8.0, 18.0), randf_range(-5.0, -1.0)), 0.34)
	tw.tween_property(dust, "scale", Vector2(base_scale * 1.85, base_scale * 0.95), 0.34)
	tw.tween_property(dust, "modulate:a", 0.0, 0.34)
	tw.chain().tween_callback(dust.queue_free)
