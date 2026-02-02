extends Control

# Shader presets configuration
const PRESETS := {
	"Smoke": preload("res://shaders/smoke.gdshader"),
	"Fire": preload("res://shaders/fire.gdshader"),
	"Water": preload("res://shaders/water.gdshader"),
	"Cards": preload("res://shaders/cards.gdshader"),
}

enum DisplayMode { WINDOWED, SCALED, FULLSCREEN }

@onready var preset_dropdown: OptionButton = $VBoxContainer/Toolbar/PresetDropdown
@onready var viewport_container: SubViewportContainer = $VBoxContainer/ViewportContainer
@onready var sub_viewport: SubViewport = $VBoxContainer/ViewportContainer/SubViewport
@onready var shader_rect: ColorRect = $VBoxContainer/ViewportContainer/SubViewport/ShaderRect
@onready var controls_window: Window = $ControlsWindow
@onready var controls_container: VBoxContainer = $ControlsWindow/ScrollContainer/ControlsContainer

@onready var btn_back: Button = $VBoxContainer/Toolbar/BtnBack
@onready var btn_windowed: Button = $VBoxContainer/Toolbar/BtnWindowed
@onready var btn_scaled: Button = $VBoxContainer/Toolbar/BtnScaled
@onready var btn_fullscreen: Button = $VBoxContainer/Toolbar/BtnFullscreen
@onready var btn_controls: Button = $VBoxContainer/Toolbar/BtnControls

var current_material: ShaderMaterial
var current_display_mode: DisplayMode = DisplayMode.SCALED

func _ready() -> void:
	# Populate preset dropdown
	for preset_name in PRESETS.keys():
		preset_dropdown.add_item(preset_name)

	# Connect signals
	btn_back.pressed.connect(_on_back_pressed)
	preset_dropdown.item_selected.connect(_on_preset_selected)
	btn_windowed.pressed.connect(_on_windowed_pressed)
	btn_scaled.pressed.connect(_on_scaled_pressed)
	btn_fullscreen.pressed.connect(_on_fullscreen_pressed)
	btn_controls.toggled.connect(_on_controls_toggled)
	controls_window.close_requested.connect(_on_controls_window_closed)

	# Load first preset
	_on_preset_selected(0)

	# Set initial display mode
	_set_display_mode(DisplayMode.SCALED)

	# Show controls window by default
	btn_controls.button_pressed = true
	controls_window.show()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_preset_selected(index: int) -> void:
	var preset_name := preset_dropdown.get_item_text(index)
	var shader: Shader = PRESETS[preset_name]

	# Create new material with the shader
	current_material = ShaderMaterial.new()
	current_material.shader = shader
	shader_rect.material = current_material

	# Rebuild controls for this shader
	_build_shader_controls()

func _build_shader_controls() -> void:
	# Clear existing controls
	for child in controls_container.get_children():
		child.queue_free()

	if not current_material or not current_material.shader:
		return

	# Get shader parameters
	var params := current_material.shader.get_shader_uniform_list()

	for param in params:
		var param_name: String = param["name"]
		var param_type: int = param["type"]
		var hint: int = param.get("hint", 0)
		var hint_string: String = param.get("hint_string", "")

		# Skip internal uniforms
		if param_name.begins_with("_"):
			continue

		var control := _create_control_for_param(param_name, param_type, hint, hint_string)
		if control:
			controls_container.add_child(control)

func _create_control_for_param(param_name: String, param_type: int, hint: int, hint_string: String) -> Control:
	var container := HBoxContainer.new()
	container.custom_minimum_size.y = 32

	# Label
	var label := Label.new()
	label.text = param_name.capitalize().replace("_", " ")
	label.custom_minimum_size.x = 120
	container.add_child(label)

	var current_value = current_material.get_shader_parameter(param_name)

	match param_type:
		TYPE_FLOAT:
			_add_float_control(container, param_name, current_value, hint_string)
		TYPE_INT:
			_add_int_control(container, param_name, current_value, hint_string)
		TYPE_BOOL:
			_add_bool_control(container, param_name, current_value)
		TYPE_COLOR:
			_add_color_control(container, param_name, current_value)
		TYPE_VECTOR2:
			_add_vector2_control(container, param_name, current_value)
		TYPE_VECTOR3:
			_add_vector3_control(container, param_name, current_value)
		TYPE_VECTOR4:
			# Check if it's a color hint
			if hint == PROPERTY_HINT_COLOR_NO_ALPHA or param_name.contains("color"):
				_add_color_control(container, param_name, current_value)
			else:
				_add_vector4_control(container, param_name, current_value)
		_:
			# Unsupported type
			label.text += " (unsupported)"
			return container

	return container

func _add_float_control(container: HBoxContainer, param_name: String, value, hint_string: String) -> void:
	var min_val := 0.0
	var max_val := 1.0
	var step := 0.01

	# Parse hint string for range
	if hint_string != "":
		var parts := hint_string.split(",")
		if parts.size() >= 2:
			min_val = float(parts[0])
			max_val = float(parts[1])
		if parts.size() >= 3:
			step = float(parts[2])

	var slider := HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step
	slider.value = value if value != null else min_val
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var spinbox := SpinBox.new()
	spinbox.min_value = min_val
	spinbox.max_value = max_val
	spinbox.step = step
	spinbox.value = slider.value
	spinbox.custom_minimum_size.x = 70

	# Sync slider and spinbox
	slider.value_changed.connect(func(val: float):
		spinbox.value = val
		current_material.set_shader_parameter(param_name, val)
	)
	spinbox.value_changed.connect(func(val: float):
		slider.value = val
		current_material.set_shader_parameter(param_name, val)
	)

	container.add_child(slider)
	container.add_child(spinbox)

func _add_int_control(container: HBoxContainer, param_name: String, value, hint_string: String) -> void:
	var min_val := 0
	var max_val := 100

	if hint_string != "":
		var parts := hint_string.split(",")
		if parts.size() >= 2:
			min_val = int(parts[0])
			max_val = int(parts[1])

	var spinbox := SpinBox.new()
	spinbox.min_value = min_val
	spinbox.max_value = max_val
	spinbox.step = 1
	spinbox.value = value if value != null else min_val
	spinbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	spinbox.value_changed.connect(func(val: float):
		current_material.set_shader_parameter(param_name, int(val))
	)

	container.add_child(spinbox)

func _add_bool_control(container: HBoxContainer, param_name: String, value) -> void:
	var checkbox := CheckBox.new()
	checkbox.button_pressed = value if value != null else false
	checkbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	checkbox.toggled.connect(func(pressed: bool):
		current_material.set_shader_parameter(param_name, pressed)
	)

	container.add_child(checkbox)

func _add_color_control(container: HBoxContainer, param_name: String, value) -> void:
	var color_picker := ColorPickerButton.new()
	color_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	color_picker.custom_minimum_size.y = 28

	if value != null:
		if value is Color:
			color_picker.color = value
		elif value is Vector4:
			color_picker.color = Color(value.x, value.y, value.z, value.w)

	color_picker.color_changed.connect(func(color: Color):
		current_material.set_shader_parameter(param_name, color)
	)

	container.add_child(color_picker)

func _add_vector2_control(container: HBoxContainer, param_name: String, value) -> void:
	var vec_value: Vector2 = value if value != null else Vector2.ZERO

	for i in 2:
		var spinbox := SpinBox.new()
		spinbox.min_value = -1000
		spinbox.max_value = 1000
		spinbox.step = 0.01
		spinbox.value = vec_value[i]
		spinbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spinbox.prefix = ["X:", "Y:"][i]

		spinbox.value_changed.connect(func(val: float):
			var current: Vector2 = current_material.get_shader_parameter(param_name)
			if current == null:
				current = Vector2.ZERO
			current[i] = val
			current_material.set_shader_parameter(param_name, current)
		)

		container.add_child(spinbox)

func _add_vector3_control(container: HBoxContainer, param_name: String, value) -> void:
	var vec_value: Vector3 = value if value != null else Vector3.ZERO

	for i in 3:
		var spinbox := SpinBox.new()
		spinbox.min_value = -1000
		spinbox.max_value = 1000
		spinbox.step = 0.01
		spinbox.value = vec_value[i]
		spinbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spinbox.prefix = ["X:", "Y:", "Z:"][i]

		spinbox.value_changed.connect(func(val: float):
			var current: Vector3 = current_material.get_shader_parameter(param_name)
			if current == null:
				current = Vector3.ZERO
			current[i] = val
			current_material.set_shader_parameter(param_name, current)
		)

		container.add_child(spinbox)

func _add_vector4_control(container: HBoxContainer, param_name: String, value) -> void:
	var vec_value: Vector4 = value if value != null else Vector4.ZERO

	for i in 4:
		var spinbox := SpinBox.new()
		spinbox.min_value = -1000
		spinbox.max_value = 1000
		spinbox.step = 0.01
		spinbox.value = vec_value[i]
		spinbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spinbox.prefix = ["X:", "Y:", "Z:", "W:"][i]

		spinbox.value_changed.connect(func(val: float):
			var current: Vector4 = current_material.get_shader_parameter(param_name)
			if current == null:
				current = Vector4.ZERO
			current[i] = val
			current_material.set_shader_parameter(param_name, current)
		)

		container.add_child(spinbox)

func _set_display_mode(mode: DisplayMode) -> void:
	current_display_mode = mode

	# Update button states
	btn_windowed.button_pressed = mode == DisplayMode.WINDOWED
	btn_scaled.button_pressed = mode == DisplayMode.SCALED
	btn_fullscreen.button_pressed = mode == DisplayMode.FULLSCREEN

	match mode:
		DisplayMode.WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			viewport_container.custom_minimum_size = Vector2(800, 600)
			viewport_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			viewport_container.stretch = true
		DisplayMode.SCALED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			viewport_container.custom_minimum_size = Vector2.ZERO
			viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
			viewport_container.stretch = true
		DisplayMode.FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			viewport_container.custom_minimum_size = Vector2.ZERO
			viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
			viewport_container.stretch = true

func _on_windowed_pressed() -> void:
	_set_display_mode(DisplayMode.WINDOWED)

func _on_scaled_pressed() -> void:
	_set_display_mode(DisplayMode.SCALED)

func _on_fullscreen_pressed() -> void:
	_set_display_mode(DisplayMode.FULLSCREEN)

func _on_controls_toggled(pressed: bool) -> void:
	controls_window.visible = pressed

func _on_controls_window_closed() -> void:
	controls_window.hide()
	btn_controls.button_pressed = false

func _input(event: InputEvent) -> void:
	# Escape to exit fullscreen
	if event.is_action_pressed("ui_cancel") and current_display_mode == DisplayMode.FULLSCREEN:
		_set_display_mode(DisplayMode.SCALED)
