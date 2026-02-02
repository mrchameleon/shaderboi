extends Control

func _ready() -> void:
	$VBoxContainer/ButtonsContainer/BtnShaders.pressed.connect(_on_shaders_pressed)
	$VBoxContainer/ButtonsContainer/BtnScenes.pressed.connect(_on_scenes_pressed)

func _on_shaders_pressed() -> void:
	get_tree().change_scene_to_file("res://shaders.tscn")

func _on_scenes_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/scenes_browser.tscn")
