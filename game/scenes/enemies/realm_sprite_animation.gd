extends AnimatedSprite2D

const COLUMNS: int = 4

var _asset_id: String = ""
var _target_height: float = 112.0
var _is_flyer: bool = false
var _cell_sizes: Dictionary = {}


func configure(asset_id: String, is_flying: bool, is_heavy: bool) -> void:
	_asset_id = asset_id
	_is_flyer = is_flying or asset_id.ends_with("_flyer")
	if asset_id.begins_with("boss_"):
		_target_height = 235.0
	elif is_heavy or asset_id.ends_with("_tank"):
		_target_height = 175.0
	elif _is_flyer:
		_target_height = 130.0
	elif asset_id.ends_with("_runner"):
		_target_height = 95.0
	else:
		_target_height = 112.0


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for animation_name: String in ["walk", "attack", "death"]:
		var path: String = "res://assets/sprites/enemies/%s_%s.png" % [_asset_id, animation_name]
		if not ResourceLoader.exists(path):
			continue
		var texture: Texture2D = load(path) as Texture2D
		if texture == null:
			continue
		var rows: int = 1 if animation_name == "death" else 2
		var cell_size: Vector2 = texture.get_size() / Vector2(float(COLUMNS), float(rows))
		_cell_sizes[animation_name] = cell_size
		frames.add_animation(animation_name)
		frames.set_animation_loop(animation_name, animation_name == "walk")
		for index: int in COLUMNS * rows:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(
				float(index % COLUMNS) * cell_size.x,
				float(index / COLUMNS) * cell_size.y,
				cell_size.x,
				cell_size.y
			)
			frames.add_frame(animation_name, atlas)
	sprite_frames = frames
	stop()
	set_pose("walk", 0)


func set_pose(animation_name: String, frame_index: int) -> void:
	if sprite_frames == null or not sprite_frames.has_animation(animation_name):
		return
	var cell_size: Vector2 = _cell_sizes[animation_name]
	var pose_scale: float = _target_height / cell_size.y
	scale = Vector2.ONE * pose_scale
	var baseline: float = cell_size.y * 0.86
	var ground_y: float = -35.0 if _is_flyer else 0.0
	if _is_flyer and animation_name == "death":
		ground_y = lerpf(-35.0, 46.0, clampf(float(frame_index) / 3.0, 0.0, 1.0))
	position = Vector2(0.0, ground_y - (baseline - cell_size.y / 2.0) * pose_scale)
	animation = animation_name
	frame = clampi(frame_index, 0, sprite_frames.get_frame_count(animation_name) - 1)
	frame_progress = 0.0
