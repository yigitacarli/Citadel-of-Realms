extends Control

const BATTLE_SCENE_PATH := "res://scenes/battle/battle.tscn"


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE_PATH)
