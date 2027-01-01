extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CONTROLS_SCRIPT = preload("res://scripts/mobile_controls.gd")

var player: CharacterBody3D
var prompt_label: Label
var status_label: Label
var key_found := false
var near_key := false
var near_door := false
var door_open := false
var key_area: Area3D
var door_pivot: Node3D

func _ready() -> void:
	_build_environment()
	_build_player()
	_build_interface()
	_build_interactables()

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.53, 0.62)
	env.ambient_light_energy = 0.55
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -28, 0)
	sun.light_energy = 0.35
	sun.shadow_enabled = true
	add_child(sun)

	_box("Floor", Vector3(0, -0.15, 0), Vector3(12, 0.3, 10), Color(0.22, 0.21, 0.20))
	_box("BackLeftWall", Vector3(-4.1, 1.6, -5), Vector3(3.8, 3.2, 0.25), Color(0.30, 0.31, 0.33))
	_box("BackRightWall", Vector3(4.1, 1.6, -5), Vector3(3.8, 3.2, 0.25), Color(0.30, 0.31, 0.33))
	_box("LeftWall", Vector3(-6, 1.6, 0), Vector3(0.25, 3.2, 10), Color(0.27, 0.28, 0.30))
	_box("RightWall", Vector3(6, 1.6, 0), Vector3(0.25, 3.2, 10), Color(0.27, 0.28, 0.30))
	_box("FrontLeftWall", Vector3(-4.1, 1.6, 5), Vector3(3.8, 3.2, 0.25), Color(0.27, 0.28, 0.30))
	_box("FrontRightWall", Vector3(4.1, 1.6, 5), Vector3(3.8, 3.2, 0.25), Color(0.27, 0.28, 0.30))
	_box("Ceiling", Vector3(0, 3.25, 0), Vector3(12, 0.2, 10), Color(0.18, 0.19, 0.21))

	# Simple furniture blockout: bedroom and living area.
	_box("BedBase", Vector3(-3.8, 0.35, -2.8), Vector3(2.4, 0.45, 3.0), Color(0.20, 0.19, 0.18))
	_box("Mattress", Vector3(-3.8, 0.62, -2.8), Vector3(2.3, 0.18, 2.9), Color(0.48, 0.47, 0.44))
	_box("Wardrobe", Vector3(4.8, 1.1, -3.8), Vector3(1.2, 2.2, 1.4), Color(0.19, 0.16, 0.14))
	_box("Sofa", Vector3(2.8, 0.55, 1.3), Vector3(2.8, 1.1, 1.1), Color(0.23, 0.25, 0.27))
	_box("CoffeeTable", Vector3(2.5, 0.42, 3.0), Vector3(2.0, 0.12, 1.0), Color(0.22, 0.17, 0.13))
	_box("KitchenCounter", Vector3(-3.8, 0.55, 2.5), Vector3(2.5, 1.1, 0.8), Color(0.24, 0.24, 0.25))

func _box(node_name: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Erick"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 0.1, 1.5)
	add_child(player)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileControls"
	layer.set_script(CONTROLS_SCRIPT)
	add_child(layer)

	var hud := CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "O ÚLTIMO SINAL"
	title.add_theme_font_size_override("font_size", 19)
	column.add_child(title)
	status_label = Label.new()
	status_label.text = "Encontre as chaves."
	column.add_child(status_label)
	prompt_label = Label.new()
	prompt_label.position = Vector2(0, 0)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -220
	prompt_label.offset_top = -90
	prompt_label.offset_right = 220
	prompt_label.offset_bottom = -55
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 22)
	hud.add_child(prompt_label)

func _panel_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.05, 0.82)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _build_interactables() -> void:
	key_area = Area3D.new()
	key_area.name = "Keys"
	key_area.position = Vector3(-3.7, 0.85, -0.6)
	var key_mesh := MeshInstance3D.new()
	var key_shape := SphereMesh.new()
	key_shape.radius = 0.13
	key_shape.height = 0.26
	key_mesh.mesh = key_shape
	var key_mat := StandardMaterial3D.new()
	key_mat.albedo_color = Color(0.82, 0.66, 0.25)
	key_mat.metallic = 0.75
	key_mesh.material_override = key_mat
	key_area.add_child(key_mesh)
	var key_collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	key_collision.shape = sphere
	key_area.add_child(key_collision)
	key_area.body_entered.connect(_on_key_entered)
	key_area.body_exited.connect(_on_key_exited)
	add_child(key_area)

	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-0.85, 0, -4.85)
	var door := _box("ExitDoor", Vector3.ZERO, Vector3(1.7, 2.8, 0.16), Color(0.16, 0.13, 0.11))
	door.reparent(door_pivot)
	door.position = Vector3(0.85, 1.4, 0)
	add_child(door_pivot)

func _on_key_entered(body: Node3D) -> void:
	if body == player:
		near_key = true

func _on_key_exited(body: Node3D) -> void:
	if body == player:
		near_key = false

func _process(_delta: float) -> void:
	near_door = player.global_position.distance_to(Vector3(0, 0, -4.85)) < 2.0
	if key_found:
		status_label.text = "Chaves encontradas. Vá até a porta."
	else:
		status_label.text = "Encontre as chaves no quarto."
	if near_key and not key_found:
		prompt_label.text = "Toque em INTERAGIR para pegar as chaves"
	elif near_door:
		prompt_label.text = "Toque em INTERAGIR para abrir a porta"
	else:
		prompt_label.text = ""

func try_interact() -> void:
	if near_key and not key_found:
		key_found = true
		key_area.queue_free()
		near_key = false
		status_label.text = "Você encontrou as chaves."
	elif near_door and key_found and not door_open:
		door_open = true
		door_pivot.rotation.y = deg_to_rad(-85)
		status_label.text = "A saída está aberta. Próxima etapa: o carro."
	elif near_door and not key_found:
		status_label.text = "A porta está trancada. Preciso das chaves."

func set_near_door(value: bool) -> void:
	near_door = value
