extends Control

# Scene registry - add scenes here as they're created
const AVAILABLE_SCENES := {
	"Cards": "res://scenes/cards/cards.tscn",
}

@onready var back_btn: Button = $VBoxContainer/Toolbar/BtnBack
@onready var scene_list: ItemList = $VBoxContainer/HSplitContainer/SceneList
@onready var scene_container: SubViewportContainer = $VBoxContainer/HSplitContainer/ViewportContainer
@onready var sub_viewport: SubViewport = $VBoxContainer/HSplitContainer/ViewportContainer/SubViewport
@onready var placeholder_label: Label = $VBoxContainer/HSplitContainer/ViewportContainer/SubViewport/PlaceholderLabel

var current_scene: Node = null

func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	scene_list.item_selected.connect(_on_scene_selected)

	# Populate scene list
	for scene_name in AVAILABLE_SCENES.keys():
		scene_list.add_item(scene_name)

	# Show placeholder if no scenes
	if AVAILABLE_SCENES.is_empty():
		placeholder_label.text = "No scenes available yet.\n\nAdd scenes to the AVAILABLE_SCENES\ndictionary in scenes_browser.gd"
		placeholder_label.show()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_scene_selected(index: int) -> void:
	var scene_name := scene_list.get_item_text(index)
	var scene_path: String = AVAILABLE_SCENES[scene_name]

	_load_scene(scene_path)

func _load_scene(scene_path: String) -> void:
	# Clear existing scene
	if current_scene:
		current_scene.queue_free()
		current_scene = null

	placeholder_label.hide()

	# Load and instance the new scene
	var packed_scene := load(scene_path) as PackedScene
	if packed_scene:
		current_scene = packed_scene.instantiate()
		sub_viewport.add_child(current_scene)

func _unload_current_scene() -> void:
	if current_scene:
		current_scene.queue_free()
		current_scene = null
		placeholder_label.show()
