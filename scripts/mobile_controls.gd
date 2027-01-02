extends CanvasLayer

var move_vector := Vector2.ZERO
var held_directions: Dictionary = {}

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	_add_direction_button(root, "▲", Vector2(105, -165), Vector2(64, 64), Vector2(0, -1))
	_add_direction_button(root, "▼", Vector2(105, -35), Vector2(64, 64), Vector2(0, 1))
	_add_direction_button(root, "◀", Vector2(40, -100), Vector2(64, 64), Vector2(-1, 0))
	_add_direction_button(root, "▶", Vector2(170, -100), Vector2(64, 64), Vector2(1, 0))
	var interact := Button.new()
	interact.text = "INTERAGIR"
	interact.size = Vector2(150, 64)
	interact.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	interact.position = Vector2(-185, -100)
	interact.add_theme_font_size_override("font_size", 18)
	interact.pressed.connect(_interact)
	root.add_child(interact)

func _add_direction_button(parent: Control, label: String, offset: Vector2, button_size: Vector2, vector: Vector2) -> void:
	var button := Button.new()
	button.text = label
	button.size = button_size
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	button.add_theme_font_size_override("font_size", 25)
	button.button_down.connect(_on_direction_down.bind(vector))
	button.button_up.connect(_on_direction_up.bind(vector))
	parent.add_child(button)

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

func get_move_vector() -> Vector2:
	return move_vector

func _interact() -> void:
	var main := get_tree().current_scene
	if main and main.has_method("try_interact"):
		main.try_interact()
