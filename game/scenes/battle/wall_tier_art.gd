class_name WallTierArt
extends Node2D

const THORN := preload("res://assets/sprites/fortress/tiers/thorn.png")
const RUNE := preload("res://assets/sprites/fortress/tiers/rune.png")
const SHIELD := preload("res://assets/sprites/fortress/tiers/shield.png")

# The eight realm paintings share this parapet and leave the mounts clear.
const THORN_MOUNTS: Array[Vector2] = [
	Vector2(224, 119), Vector2(205, 218), Vector2(232, 414),
	Vector2(230, 570), Vector2(221, 848), Vector2(207, 963),
]
const RUNE_MOUNTS: Array[Vector2] = [
	Vector2(167, 285), Vector2(196, 440), Vector2(195, 614), Vector2(151, 766),
]

var _shield: Sprite2D


func show_tier(overlay: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_shield = null
	if overlay not in ["thorns", "runes", "energy_shield"]:
		return

	for i in range(THORN_MOUNTS.size()):
		var thorn := _place(THORN, THORN_MOUNTS[i], Vector2(57, 58))
		thorn.rotation = -0.12 if i % 2 == 0 else 0.12
	if overlay == "thorns":
		return

	for point in RUNE_MOUNTS:
		_place(RUNE, point, Vector2(48, 61))
	if overlay == "energy_shield":
		_shield = _place(SHIELD, Vector2(265, 539), Vector2(151, 842))


func set_shield_charge(charge: int, capacity: int) -> void:
	if _shield == null:
		return
	var ratio: float = clampf(float(charge) / float(maxi(1, capacity)), 0.0, 1.0)
	_shield.modulate.a = lerpf(0.18, 0.90, ratio)


func _place(texture: Texture2D, at: Vector2, size: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = size / texture.get_size()
	add_child(sprite)
	return sprite
