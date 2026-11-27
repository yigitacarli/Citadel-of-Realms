extends AnimatedSprite2D

const COLUMNS := 4
const TEXTURES := {
	"walk": preload("res://assets/sprites/enemies/enemy_flyer_walk.png"),
	"attack": preload("res://assets/sprites/enemies/enemy_flyer_attack.png"),
	"death": preload("res://assets/sprites/enemies/enemy_flyer_death.png"),
}
# Calibrated per sheet to keep the creature size and position consistent.
const POSE_SCALE := {"walk": 0.41, "attack": 0.41, "death": 0.29}
const REFERENCE_HEIGHT := {"walk": 443.5, "attack": 443.5, "death": 724.0}
const BASELINE_RATIO := {"walk": 350.0 / 443.5, "attack": 340.0 / 443.5, "death": 498.0 / 724.0}
const HOVER_BASELINE := -35.0
const GROUND_BASELINE := 46.0
var _cell_sizes: Dictionary = {}


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for animation_name: String in TEXTURES:
		var texture: Texture2D = TEXTURES[animation_name]
		var rows: int = 1 if animation_name == "death" else 2
		var cell_size: Vector2 = texture.get_size() / Vector2(float(COLUMNS), float(rows))
		_cell_sizes[animation_name] = cell_size
		frames.add_animation(animation_name)
		frames.set_animation_loop(animation_name, animation_name == "walk")
		for index in COLUMNS * rows:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(float(index % COLUMNS) * cell_size.x,
				float(index / COLUMNS) * cell_size.y, cell_size.x, cell_size.y)
			frames.add_frame(animation_name, atlas)
	sprite_frames = frames
	stop()
	set_pose("walk", 0)


func set_pose(animation_name: String, frame_index: int) -> void:
	if sprite_frames == null or not sprite_frames.has_animation(animation_name):
		return
	var cell_size: Vector2 = _cell_sizes[animation_name]
	var pose_scale: float = float(POSE_SCALE[animation_name]) * float(REFERENCE_HEIGHT[animation_name]) / cell_size.y
	var ground_y: float = HOVER_BASELINE
	if animation_name == "death":
		ground_y = lerpf(HOVER_BASELINE, GROUND_BASELINE, clampf(float(frame_index) / 3.0, 0.0, 1.0))
	scale = Vector2.ONE * pose_scale
	var baseline: float = float(BASELINE_RATIO[animation_name]) * cell_size.y
	position = Vector2(0.0, ground_y - (baseline - cell_size.y / 2.0) * pose_scale)
	animation = animation_name
	frame = clampi(frame_index, 0, sprite_frames.get_frame_count(animation_name) - 1)
	frame_progress = 0.0
