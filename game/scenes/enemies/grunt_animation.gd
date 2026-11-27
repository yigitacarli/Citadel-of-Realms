extends AnimatedSprite2D

const COLUMNS := 4
# Keep the rendered character size and ground contact consistent across sheets.
const REFERENCE_CELL_HEIGHT := 443.5
const POSE_SCALE := {"walk": 0.27, "attack": 0.39}
const BASELINE_RATIO := {"walk": 400.0 / 443.5, "attack": 427.0 / 443.5}
const DEATH_DISPLAY_HEIGHT := 256.0 * 0.51
const TEXTURES := {
	"walk": preload("res://assets/sprites/enemies/enemy_grunt_walk.png"),
	"attack": preload("res://assets/sprites/enemies/enemy_grunt_attack.png"),
	"death": preload("res://assets/sprites/enemies/enemy_grunt_death.png"),
}

var tint: Color = Color.WHITE:
	set(value):
		tint = value
		modulate = value

var _cell_sizes: Dictionary = {}


func _ready() -> void:
	# Each frame is centered horizontally with its bottom on the enemy's origin.
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for animation_name: String in TEXTURES:
		var texture: Texture2D = TEXTURES[animation_name]
		if texture == null:
			push_warning("Missing enemy animation: " + animation_name)
			continue
		var rows: int = 1 if animation_name == "death" else 2
		var cell_size: Vector2 = texture.get_size() / Vector2(float(COLUMNS), float(rows))
		if cell_size.x <= 0.0 or cell_size.y <= 0.0:
			push_warning("Invalid enemy animation dimensions: " + texture.resource_path)
			continue
		_cell_sizes[animation_name] = cell_size
		frames.add_animation(animation_name)
		frames.set_animation_loop(animation_name, animation_name == "walk")
		for index in COLUMNS * rows:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(
				float(index % COLUMNS) * cell_size.x,
				float(index / COLUMNS) * cell_size.y,
				cell_size.x, cell_size.y
			)
			frames.add_frame(animation_name, atlas)
	sprite_frames = frames
	stop()
	set_pose("walk", 0)


func set_pose(animation_name: String, frame_index: int) -> void:
	if sprite_frames == null or not sprite_frames.has_animation(animation_name):
		return
	var cell_size: Vector2 = _cell_sizes[animation_name]
	if animation_name == "death":
		scale = Vector2.ONE * (DEATH_DISPLAY_HEIGHT / cell_size.y)
		position = Vector2(0.0, -DEATH_DISPLAY_HEIGHT / 2.0)
	else:
		var pose_scale: float = float(POSE_SCALE[animation_name]) * REFERENCE_CELL_HEIGHT / cell_size.y
		var baseline: float = float(BASELINE_RATIO[animation_name]) * cell_size.y
		scale = Vector2.ONE * pose_scale
		position = Vector2(0.0, -(baseline - cell_size.y / 2.0) * pose_scale)
	animation = animation_name
	frame = clampi(frame_index, 0, sprite_frames.get_frame_count(animation_name) - 1)
	frame_progress = 0.0
