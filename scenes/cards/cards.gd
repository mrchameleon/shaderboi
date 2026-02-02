extends Node3D

const CardScene = preload("res://scenes/cards/card.tscn")

@onready var camera: Camera3D = $Camera3D
@onready var floor: StaticBody3D = $Floor
@onready var floor_collision: CollisionShape3D = $Floor/FloorCollision
@onready var card_container: Node3D = $CardContainer
@onready var float_spawn_btn: Button = $UI/ButtonContainer/FloatSpawnBtn
@onready var drop_spawn_btn: Button = $UI/ButtonContainer/DropSpawnBtn
@onready var clear_btn: Button = $UI/ButtonContainer/ClearBtn
@onready var emitter_btn: Button = $UI/ButtonContainer/EmitterBtn
@onready var drop_count_label: Label = $UI/DropCountLabel
@onready var card_label: Label = $UI/CardLabel

enum DropFaceMode { ALL_DOWN, ALL_UP, RANDOM }

var deck: Deck
var active_cards: Array[Card3D] = []

var drop_face_mode: DropFaceMode = DropFaceMode.RANDOM
var dropped_cards_count: int = 0

# Preview card (floating, centered)
var preview_card: Card3D = null

# Drop spawn settings
var drop_spawn_height: float = 2.5
var drop_spawn_area: Vector2 = Vector2(1.5, 1.0)  # X and Z spread (set from floor in _ready)

var _floor_rest_transform: Transform3D
var _table_flipping: bool = false

# Emitter mode
var emitter_active: bool = false
var emitter_timer: float = 0.0
var emitter_rate: float = 0.08  # Seconds between cards (lower = faster)

func _ready() -> void:
	deck = Deck.new()
	deck.shuffle()

	dropped_cards_count = 0
	_update_drop_count_label()

	_floor_rest_transform = floor.transform
	_update_spawn_area_from_floor()

	# Connect UI buttons
	float_spawn_btn.pressed.connect(_on_float_spawn_pressed)
	drop_spawn_btn.pressed.connect(_on_drop_spawn_pressed)
	clear_btn.pressed.connect(_on_clear_pressed)
	emitter_btn.pressed.connect(_on_emitter_toggle)
	emitter_btn.toggle_mode = true

func _process(delta: float) -> void:
	if emitter_active:
		emitter_timer -= delta
		if emitter_timer <= 0:
			emitter_timer = emitter_rate
			_spawn_emitter_card()

func _on_float_spawn_pressed() -> void:
	# Remove existing preview card
	if preview_card and is_instance_valid(preview_card):
		preview_card.queue_free()
		preview_card = null

	# Draw a random card
	if deck.is_empty():
		deck.reset()
		deck.shuffle()

	var card_data: Array = deck.draw()
	if card_data.is_empty():
		return

	# Create preview card
	preview_card = CardScene.instantiate()
	card_container.add_child(preview_card)
	preview_card.set_card_from_array(card_data)
	preview_card.set_face_up(true)

	# Position centered in front of camera, stood up vertically facing camera
	preview_card.position = Vector3(0, 1.5, 1.5)
	preview_card.rotation_degrees = Vector3(-90, 0, 0)  # Stand up vertically
	preview_card.freeze = true  # Freeze physics for preview

	# Update label
	card_label.text = preview_card.get_card_name()
	card_label.visible = true

func _on_drop_spawn_pressed() -> void:
	# Draw a random card
	if deck.is_empty():
		deck.reset()
		deck.shuffle()

	var card_data: Array = deck.draw()
	if card_data.is_empty():
		return

	# Create card instance
	var card: Card3D = CardScene.instantiate()
	card_container.add_child(card)
	card.set_card_from_array(card_data)

	match drop_face_mode:
		DropFaceMode.ALL_DOWN:
			card.set_face_up(false)
		DropFaceMode.ALL_UP:
			card.set_face_up(true)
		DropFaceMode.RANDOM:
			card.set_face_up(randf() > 0.5)

	# Random position above
	var start_x: float = randf_range(-drop_spawn_area.x, drop_spawn_area.x)
	var start_z: float = randf_range(-drop_spawn_area.y, drop_spawn_area.y)
	card.position = Vector3(start_x, drop_spawn_height, start_z)

	# Random initial rotation
	card.rotation_degrees = Vector3(
		randf_range(-15, 15),
		randf_range(0, 360),
		randf_range(-15, 15)
	)

	# Launch with slight horizontal velocity and gentle spin (radians for RigidBody3D)
	var velocity := Vector3(
		randf_range(-0.5, 0.5),
		0.0,
		randf_range(-0.5, 0.5)
	)

	var spin := Vector3(
		randf_range(-1.0, 1.0),
		randf_range(-0.5, 0.5),
		randf_range(-1.0, 1.0)
	)

	card.launch(velocity, spin)
	active_cards.append(card)

	dropped_cards_count += 1
	_update_drop_count_label()

	card_label.visible = false

func _on_clear_pressed() -> void:
	_clear_all_cards()
	deck.reset()
	deck.shuffle()
	card_label.visible = false
	emitter_active = false
	emitter_btn.button_pressed = false

	dropped_cards_count = 0
	_update_drop_count_label()

func _on_emitter_toggle() -> void:
	emitter_active = emitter_btn.button_pressed
	if emitter_active:
		emitter_timer = 0.0  # Start immediately
		card_label.visible = false

func _spawn_emitter_card() -> void:
	# Always have cards available
	if deck.is_empty():
		deck.reset()
		deck.shuffle()

	var card_data: Array = deck.draw()
	if card_data.is_empty():
		return

	var card: Card3D = CardScene.instantiate()
	card_container.add_child(card)
	card.set_card_from_array(card_data)
	card.set_face_up(randf() > 0.5)  # Random face up/down

	var half_extents := _get_floor_half_extents()
	var spawn_x: float = maxf(0.25, half_extents.x - 0.25)
	var spawn_z: float = maxf(0.25, half_extents.z - 0.25)

	# Spawn from higher, across the full table area
	var start_x: float = randf_range(-spawn_x, spawn_x)
	var start_z: float = randf_range(-spawn_z, spawn_z)
	card.position = Vector3(start_x, 5.0, start_z)

	# More dramatic initial rotation
	card.rotation_degrees = Vector3(
		randf_range(-45, 45),
		randf_range(0, 360),
		randf_range(-45, 45)
	)

	# Faster velocity and spin for emitter mode (radians for RigidBody3D)
	var velocity := Vector3(
		randf_range(-2.0, 2.0),
		randf_range(-1.0, 0.0),
		randf_range(-2.0, 2.0)
	)

	var spin := Vector3(
		randf_range(-3.0, 3.0),
		randf_range(-2.0, 2.0),
		randf_range(-3.0, 3.0)
	)

	card.launch(velocity, spin)
	active_cards.append(card)

func _clear_all_cards() -> void:
	for card in active_cards:
		if card and is_instance_valid(card):
			card.queue_free()
	active_cards.clear()

	if preview_card and is_instance_valid(preview_card):
		preview_card.queue_free()
		preview_card = null

func _get_floor_half_extents() -> Vector3:
	# FloorCollision uses a BoxShape3D sized to match the green table.
	if floor_collision and floor_collision.shape is BoxShape3D:
		var box: BoxShape3D = floor_collision.shape
		return box.size * 0.5
	return Vector3(6, 0.05, 4)

func _update_spawn_area_from_floor() -> void:
	var half_extents := _get_floor_half_extents()
	# Keep a small margin so we don't spawn exactly on the edges.
	drop_spawn_area = Vector2(max(0.25, half_extents.x - 0.25), max(0.25, half_extents.z - 0.25))

func _update_drop_count_label() -> void:
	if drop_count_label:
		drop_count_label.text = "Dropped: %d" % dropped_cards_count

func _apply_table_flip_impulse() -> void:
	# Throw all existing cards upward/outward a bit.
	for card in active_cards:
		if card and is_instance_valid(card):
			card.apply_impulse(Vector3(randf_range(-0.8, 0.8), randf_range(2.5, 5.0), randf_range(-0.8, 0.8)))
			card.apply_torque_impulse(Vector3(randf_range(-0.5, 0.5), randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)))

	if preview_card and is_instance_valid(preview_card):
		preview_card.freeze = false
		preview_card.apply_impulse(Vector3(randf_range(-0.6, 0.6), randf_range(2.0, 4.0), randf_range(-0.6, 0.6)))
		preview_card.apply_torque_impulse(Vector3(randf_range(-0.3, 0.3), randf_range(-0.8, 0.8), randf_range(-0.3, 0.3)))

func _flip_table_and_clear() -> void:
	if _table_flipping:
		return
	_table_flipping = true

	# Stop emitter during the flip.
	emitter_active = false
	emitter_btn.button_pressed = false

	_update_spawn_area_from_floor()

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	# Rapid rocking/flip motion.
	var base := _floor_rest_transform
	for i in range(8):
		var t := base
		t.basis = t.basis.rotated(Vector3.RIGHT, deg_to_rad(18.0 if i % 2 == 0 else -18.0))
		tween.tween_property(floor, "transform", t, 0.05)

	# Impulse burst mid-way through the shake.
	tween.tween_callback(_apply_table_flip_impulse)

	# Settle back to rest.
	tween.tween_property(floor, "transform", base, 0.12)

	# After a short delay, clear like the Clear button.
	tween.tween_interval(0.25)
	tween.tween_callback(_on_clear_pressed)
	tween.tween_callback(func(): _table_flipping = false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# T key to toggle face on preview card
		if event.keycode == KEY_T and preview_card and is_instance_valid(preview_card):
			preview_card.flip(0.3)

		# F key to flip the table and clear
		if event.keycode == KEY_F:
			_flip_table_and_clear()

		# 1/2/3 to set drop card face mode
		if event.keycode == KEY_1:
			drop_face_mode = DropFaceMode.ALL_DOWN
		if event.keycode == KEY_2:
			drop_face_mode = DropFaceMode.ALL_UP
		if event.keycode == KEY_3:
			drop_face_mode = DropFaceMode.RANDOM

		# Space to drop a card quickly
		if event.keycode == KEY_SPACE:
			_on_drop_spawn_pressed()

		# E to toggle emitter
		if event.keycode == KEY_E:
			emitter_btn.button_pressed = !emitter_btn.button_pressed
			_on_emitter_toggle()

		# Escape to clear
		if event.keycode == KEY_ESCAPE:
			_on_clear_pressed()
