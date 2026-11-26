extends Control

const MAIN_MENU_SCENE_PATH := "res://scenes/ui/main_menu.tscn"


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred(MAIN_MENU_SCENE_PATH)
