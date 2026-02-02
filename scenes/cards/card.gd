class_name Card3D
extends RigidBody3D

signal flip_started
signal flip_completed
signal animation_completed

@export var suit: CardData.Suit = CardData.Suit.SPADES
@export var rank: CardData.Rank = CardData.Rank.ACE
@export var face_up: bool = true

@onready var mesh_front: MeshInstance3D = $CardMesh/Front
@onready var mesh_back: MeshInstance3D = $CardMesh/Back
@onready var card_mesh: Node3D = $CardMesh
@onready var card_face_viewport: SubViewport = $CardFaceViewport

var front_material: StandardMaterial3D
var back_material: ShaderMaterial

var _is_animating: bool = false

func _ready() -> void:
	_setup_materials()
	_update_card_display()

func _setup_materials() -> void:
	# Create front material using viewport texture
	front_material = StandardMaterial3D.new()
	front_material.albedo_texture = card_face_viewport.get_texture()
	front_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Back uses the shader (already set in scene)
	var back_shader = preload("res://scenes/cards/card_back.gdshader")
	back_material = ShaderMaterial.new()
	back_material.shader = back_shader

	if mesh_front:
		mesh_front.material_override = front_material
	if mesh_back:
		mesh_back.material_override = back_material

func _update_card_display() -> void:
	if card_face_viewport:
		card_face_viewport.set_card(suit, rank)

func set_card(new_suit: CardData.Suit, new_rank: CardData.Rank) -> void:
	suit = new_suit
	rank = new_rank
	_update_card_display()

func set_card_from_array(card_data: Array) -> void:
	if card_data.size() >= 2:
		set_card(card_data[0], card_data[1])

func get_card_name() -> String:
	return CardData.get_card_name(suit, rank)

# Flip the card with animation
func flip(duration: float = 0.3) -> void:
	if _is_animating:
		return

	_is_animating = true
	flip_started.emit()

	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)

	# First half - rotate to edge (around X axis to show front/back)
	tween.tween_property(card_mesh, "rotation_degrees:x", 90.0, duration / 2.0)
	tween.tween_callback(_toggle_face)
	# Second half - rotate to other side
	tween.tween_property(card_mesh, "rotation_degrees:x", 0.0 if face_up else 180.0, duration / 2.0)
	tween.tween_callback(_on_flip_complete)

func _toggle_face() -> void:
	face_up = !face_up

func _on_flip_complete() -> void:
	_is_animating = false
	flip_completed.emit()

# Instant flip without animation
func set_face_up(is_face_up: bool) -> void:
	face_up = is_face_up
	card_mesh.rotation_degrees.x = 0.0 if face_up else 180.0

# Launch card with velocity (for solitaire win animation)
func launch(initial_velocity: Vector3, initial_angular_velocity: Vector3 = Vector3.ZERO) -> void:
	linear_velocity = initial_velocity
	angular_velocity = initial_angular_velocity

# Stack offset - for creating piles
func get_stack_offset(index: int, spacing: float = 0.003) -> Vector3:
	return Vector3(0, index * spacing, 0)
