extends CanvasLayer

var move_vector := Vector2.ZERO
var held_directions: Dictionary = {}
var direction_buttons: Array[Button] = []
var look_vector := Vector2.ZERO
var _joy_a_was_pressed := false
var _gamepad_move := Vector2.ZERO
var run_held := false
var cautious_held := false
var _gamepad_run_held := false

func _ready() -> void:
	layer = 10
	set_process(true)
	var root := Control.new()
	root.name = "TouchControls"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	_add_direction_button(root, "▲", Vector2(105, -165), Vector2(64, 64), Vector2(0, -1))
	_add_direction_button(root, "▼", Vector2(105, -35), Vector2(64, 64), Vector2(0, 1))
	_add_direction_button(root, "◀", Vector2(40, -100), Vector2(64, 64), Vector2(-1, 0))
	_add_direction_button(root, "▶", Vector2(170, -100), Vector2(64, 64), Vector2(1, 0))

	var interact := Button.new()
	interact.name = "InteractButton"
	interact.text = "INTERAGIR"
	interact.custom_minimum_size = Vector2(154, 64)
	interact.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	interact.position = Vector2(-184, -104)
	interact.add_theme_font_size_override("font_size", 17)
	_style_button(interact, true)
	interact.pressed.connect(_interact)
	root.add_child(interact)

	var run_button := Button.new()
	run_button.name = "RunButton"
	run_button.text = "CORRER"
	run_button.custom_minimum_size = Vector2(132, 54)
	run_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	run_button.position = Vector2(-162, -184)
	run_button.add_theme_font_size_override("font_size", 15)
	_style_button(run_button, true)
	run_button.button_down.connect(func(): run_held = true)
	run_button.button_up.connect(func(): run_held = false)
	root.add_child(run_button)

	var cautious_button := Button.new()
	cautious_button.name = "CautiousButton"
	cautious_button.text = "DEVAGAR"
	cautious_button.custom_minimum_size = Vector2(132, 54)
	cautious_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cautious_button.position = Vector2(-162, -246)
	cautious_button.add_theme_font_size_override("font_size", 15)
	_style_button(cautious_button, false)
	cautious_button.button_down.connect(func(): cautious_held = true)
	cautious_button.button_up.connect(func(): cautious_held = false)
	root.add_child(cautious_button)

func _add_direction_button(parent: Control, label: String, offset: Vector2, button_size: Vector2, vector: Vector2) -> void:
	var button := Button.new()
	button.text = label
	button.size = button_size
	button.custom_minimum_size = button_size
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	button.add_theme_font_size_override("font_size", 24)
	_style_button(button, false)
	button.button_down.connect(_on_direction_down.bind(vector))
	button.button_up.connect(_on_direction_up.bind(vector))
	parent.add_child(button)
	direction_buttons.append(button)

func _style_button(button: Button, primary: bool) -> void:
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0.035, 0.045, 0.052, 0.78) if not primary else Color(0.12, 0.095, 0.055, 0.92)
	base.border_color = Color(0.62, 0.52, 0.34, 0.78) if primary else Color(0.48, 0.51, 0.52, 0.55)
	base.set_border_width_all(1)
	base.set_corner_radius_all(13)
	base.content_margin_left = 12
	base.content_margin_right = 12
	base.content_margin_top = 8
	base.content_margin_bottom = 8
	button.add_theme_stylebox_override("normal", base)

	var pressed := base.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.25, 0.19, 0.10, 0.96) if primary else Color(0.16, 0.19, 0.20, 0.94)
	pressed.border_color = Color(0.88, 0.72, 0.43, 0.95)
	button.add_theme_stylebox_override("pressed", pressed)

	var hover := base.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.15, 0.12, 0.08, 0.92) if primary else Color(0.10, 0.13, 0.15, 0.88)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", Color(0.91, 0.90, 0.85))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.87, 0.62))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.82))
	button.focus_mode = Control.FOCUS_NONE

func _on_direction_down(vector: Vector2) -> void:
	held_directions[vector] = true
	_refresh_move_vector()

func _on_direction_up(vector: Vector2) -> void:
	held_directions.erase(vector)
	_refresh_move_vector()

func _refresh_move_vector() -> void:
	move_vector = Vector2.ZERO
	for direction in held_directions:
		move_vector += direction
	if move_vector.length() > 1.0:
		move_vector = move_vector.normalized()

func _process(_delta: float) -> void:
	var pads := Input.get_connected_joypads()
	look_vector = Vector2.ZERO
	var a_pressed := false
	if not pads.is_empty():
		var pad := pads[0]
		var stick_move := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		_gamepad_move = Vector2.ZERO if stick_move.length() < 0.18 else stick_move.limit_length(1.0)
		_gamepad_run_held = Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_STICK)
		var stick_look := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		look_vector = Vector2.ZERO if stick_look.length() < 0.18 else stick_look.limit_length(1.0)
		a_pressed = Input.is_joy_button_pressed(pad, JOY_BUTTON_A)
	else:
		_gamepad_move = Vector2.ZERO
		_gamepad_run_held = false
	if a_pressed and not _joy_a_was_pressed:
		_interact()
	_joy_a_was_pressed = a_pressed

func get_move_vector() -> Vector2:
	return (move_vector + _gamepad_move).limit_length(1.0)

func get_look_vector() -> Vector2:
	return look_vector

func is_run_held() -> bool:
	return run_held or _gamepad_run_held

func is_cautious_held() -> bool:
	return cautious_held

func _interact() -> void:
	var main := get_tree().current_scene
	if main and main.has_method("try_interact"):
		main.try_interact()
