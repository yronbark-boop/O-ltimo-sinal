extends CanvasLayer

var overlay: ColorRect
var subtitle: Label
var title_label: Label
var dream_root: Node3D
var active_player: CharacterBody3D
var previous_environment: Environment

func _ready() -> void:
	layer = 20
	_build_cinematic_ui()

func _build_cinematic_ui() -> void:
	overlay = ColorRect.new()
	overlay.color = Color(0.008, 0.012, 0.02, 0.20)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	title_label = Label.new()
	title_label.text = "O ÚLTIMO SINAL"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_label.position = Vector2(-280, -80)
	title_label.size = Vector2(560, 70)
	title_label.add_theme_font_size_override("font_size", 34)
	title_label.add_theme_color_override("font_color", Color(0.78, 0.76, 0.70))
	overlay.add_child(title_label)

	subtitle = Label.new()
	subtitle.text = ""
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.offset_left = 70
	subtitle.offset_right = -70
	subtitle.offset_top = -125
	subtitle.offset_bottom = -55
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.94, 0.93, 0.88))
	overlay.add_child(subtitle)

func play(player_ref: CharacterBody3D) -> void:
	active_player = player_ref
	active_player.set_physics_process(false)
	active_player.visible = false
	_build_dream_space()
	await get_tree().create_timer(1.4).timeout
	title_label.text = ""
	subtitle.text = "HELENA\nErick..."
	await get_tree().create_timer(2.8).timeout
	subtitle.text = "HELENA\nVocê consegue me ouvir?"
	await get_tree().create_timer(3.2).timeout
	subtitle.text = "ERICK\nHelena? Onde você está?"
	await get_tree().create_timer(2.8).timeout
	subtitle.text = "HELENA\nNão deixe o sinal desaparecer."
	await get_tree().create_timer(3.0).timeout
	subtitle.text = ""
	var fade_to_black := create_tween()
	fade_to_black.tween_property(overlay, "color:a", 1.0, 1.0)
	await fade_to_black.finished
	if is_instance_valid(dream_root):
		dream_root.queue_free()
	var environment_node := get_tree().current_scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if environment_node and previous_environment:
		environment_node.environment = previous_environment
	var fade_to_apartment := create_tween()
	fade_to_apartment.tween_property(overlay, "color:a", 0.0, 1.6)
	await fade_to_apartment.finished
	active_player.global_position = Vector3(-4.0, 0.1, -2.5)
	active_player.visible = true
	active_player.set_physics_process(true)
	var player_camera := active_player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if player_camera:
		player_camera.current = true
	subtitle.text = "Um ano se passou desde o desaparecimento de Helena."
	await get_tree().create_timer(3.0).timeout
	subtitle.text = ""
	queue_free()

func _build_dream_space() -> void:
	dream_root = Node3D.new()
	dream_root.name = "OpeningDream"
	get_tree().current_scene.add_child(dream_root)

	var dream_env := Environment.new()
	dream_env.background_mode = Environment.BG_COLOR
	dream_env.background_color = Color(0.008, 0.012, 0.025)
	dream_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dream_env.ambient_light_color = Color(0.12, 0.15, 0.22)
	dream_env.ambient_light_energy = 0.35
	dream_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	dream_env.fog_enabled = true
	dream_env.fog_light_color = Color(0.10, 0.13, 0.20)
	dream_env.fog_density = 0.035
	var environment_node := get_tree().current_scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if environment_node:
		previous_environment = environment_node.environment
		environment_node.environment = dream_env

	var floor_mesh := MeshInstance3D.new()
	var floor := PlaneMesh.new()
	floor.size = Vector2(24, 24)
	floor_mesh.mesh = floor
	floor_mesh.position.y = -0.08
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.025, 0.035, 0.055)
	floor_mat.roughness = 0.35
	floor_mat.metallic = 0.22
	floor_mesh.material_override = floor_mat
	dream_root.add_child(floor_mesh)

	# A distant, isolated doorway is the visual anchor of Helena's dream.
	_add_dream_box("DoorFrameLeft", Vector3(-1.15, 1.45, 0), Vector3(0.22, 2.9, 0.28), Color(0.10, 0.12, 0.16))
	_add_dream_box("DoorFrameRight", Vector3(1.15, 1.45, 0), Vector3(0.22, 2.9, 0.28), Color(0.10, 0.12, 0.16))
	_add_dream_box("DoorFrameTop", Vector3(0, 2.82, 0), Vector3(2.5, 0.22, 0.28), Color(0.10, 0.12, 0.16))
	_add_dream_box("DoorSilhouette", Vector3(0, 1.4, -0.12), Vector3(2.05, 2.65, 0.08), Color(0.015, 0.025, 0.045))
	_add_dream_box("DoorLight", Vector3(0, 1.45, -0.20), Vector3(0.025, 2.2, 0.025), Color(0.34, 0.52, 0.72))

	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.5, -1.2)
	light.light_color = Color(0.30, 0.48, 0.78)
	light.light_energy = 2.2
	light.omni_range = 7.0
	light.shadow_enabled = true
	dream_root.add_child(light)

	var camera := Camera3D.new()
	camera.name = "DreamCamera"
	camera.position = Vector3(0, 1.7, 7.0)
	camera.fov = 58.0
	dream_root.add_child(camera)
	camera.look_at(Vector3(0, 1.35, 0), Vector3.UP)
	camera.current = true
	var camera_tween := create_tween()
	camera_tween.tween_property(camera, "position", Vector3(0, 1.55, 4.8), 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_dream_box(node_name: String, pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = pos
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.55
	mesh_instance.material_override = material
	dream_root.add_child(mesh_instance)
