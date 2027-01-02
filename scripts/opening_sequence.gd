extends CanvasLayer

var overlay: ColorRect
var subtitle: Label
var title_label: Label
var dream_root: Node3D
var active_player: CharacterBody3D
var previous_environment: Environment
var dialogue_audio: AudioStreamPlayer

# Voice recordings are loaded from these paths when the audio files are added.
const DIALOGUE_AUDIO := {
	"helena_01": "res://audio/dialogue/helena_01.ogg",
	"helena_02": "res://audio/dialogue/helena_02.ogg",
	"erick_01": "res://audio/dialogue/erick_01.ogg",
	"helena_03": "res://audio/dialogue/helena_03.ogg"
}

func _ready() -> void:
	layer = 20
	_build_cinematic_ui()
	dialogue_audio = AudioStreamPlayer.new()
	dialogue_audio.name = "DialogueAudio"
	dialogue_audio.bus = "Master"
	add_child(dialogue_audio)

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
	subtitle.anchor_left = 0.0
	subtitle.anchor_right = 1.0
	subtitle.anchor_top = 1.0
	subtitle.anchor_bottom = 1.0
	subtitle.offset_left = 70
	subtitle.offset_right = -70
	subtitle.offset_top = -125
	subtitle.offset_bottom = -55
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.94, 0.93, 0.88))
	overlay.add_child(subtitle)

func _show_dialogue(speaker: String, line: String, clip_id: String) -> void:
	subtitle.text = speaker.to_upper() + "\n" + line
	if dialogue_audio.playing:
		dialogue_audio.stop()
	var clip_path: String = DIALOGUE_AUDIO.get(clip_id, "")
	if not clip_path.is_empty() and ResourceLoader.exists(clip_path):
		var clip := load(clip_path) as AudioStream
		if clip:
			dialogue_audio.stream = clip
			dialogue_audio.play()

func play(player_ref: CharacterBody3D) -> void:
	active_player = player_ref
	active_player.set_physics_process(false)
	active_player.visible = false
	_build_dream_space()
	await get_tree().create_timer(1.4).timeout
	title_label.text = ""
	_show_dialogue("HELENA", "Erick...", "helena_01")
	await get_tree().create_timer(2.8).timeout
	_show_dialogue("HELENA", "Você consegue me ouvir?", "helena_02")
	await get_tree().create_timer(3.2).timeout
	_show_dialogue("ERICK", "Helena? Onde você está?", "erick_01")
	await get_tree().create_timer(2.8).timeout
	_show_dialogue("HELENA", "Não deixe o sinal desaparecer.", "helena_03")
	await get_tree().create_timer(3.0).timeout
	subtitle.text = ""
	if dialogue_audio.playing:
		dialogue_audio.stop()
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
	await _wake_up()
	subtitle.text = "Um ano se passou desde o desaparecimento de Helena."
	await get_tree().create_timer(3.0).timeout
	subtitle.text = ""
	get_tree().current_scene.finish_opening()
	queue_free()

## Erick desperta deitado na própria cama, senta na beirada e levanta.
func _wake_up() -> void:
	var rig: Node3D = active_player.character_visual
	var stand := Vector3(-4.2, 0.02, -2.0)
	active_player.global_position = stand
	active_player.face(Vector3(1, 0, 0))
	active_player.yaw = deg_to_rad(90.0)
	active_player.pitch = deg_to_rad(-28.0)
	active_player.snap_camera()
	active_player.visible = true
	active_player.camera.current = true
	rig.top_level = true
	# deitado de costas, cabeça no travesseiro
	rig.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-5.9, 0.86, -1.75))
	await get_tree().create_timer(1.8).timeout
	var seated := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-4.80, -0.16, -2.0))
	var sit_down := create_tween().set_parallel(true)
	sit_down.tween_property(rig, "global_transform", seated, 2.0).set_trans(Tween.TRANS_SINE)
	sit_down.tween_method(_pose_sit.bind(rig), 0.0, 1.0, 2.0)
	await sit_down.finished
	await get_tree().create_timer(1.0).timeout
	var get_up := create_tween().set_parallel(true)
	get_up.tween_property(rig, "global_transform", Transform3D(Basis(Vector3.UP, -PI / 2.0), stand), 1.4).set_trans(Tween.TRANS_SINE)
	get_up.tween_method(_pose_sit.bind(rig), 1.0, 0.0, 1.4)
	await get_up.finished
	rig.top_level = false
	rig.transform = Transform3D.IDENTITY
	active_player.set_physics_process(true)

func _pose_sit(amount: float, rig: Node3D) -> void:
	rig.sit = amount
	rig.animate(get_process_delta_time(), Vector3.ZERO)

func _build_dream_space() -> void:
	dream_root = Node3D.new()
	dream_root.name = "OpeningDream"
	dream_root.position.y = -40.0   # espaço próprio, separado do apartamento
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

	# Helena appears only in the dream, as a distant and deliberately obscured figure.
	var helena := Node3D.new()
	helena.name = "HelenaDreamSilhouette"
	helena.position = Vector3(0, 0, 1.25)
	dream_root.add_child(helena)
	var silhouette_material := StandardMaterial3D.new()
	silhouette_material.albedo_color = Color(0.012, 0.018, 0.030)
	silhouette_material.roughness = 0.92
	var dress_mesh := MeshInstance3D.new()
	var dress := CapsuleMesh.new()
	dress.radius = 0.34
	dress.height = 1.35
	dress_mesh.mesh = dress
	dress_mesh.position.y = 0.82
	dress_mesh.material_override = silhouette_material
	helena.add_child(dress_mesh)
	var head_mesh := MeshInstance3D.new()
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	head_mesh.mesh = head
	head_mesh.position.y = 1.72
	head_mesh.material_override = silhouette_material
	helena.add_child(head_mesh)
	var hair_mesh := MeshInstance3D.new()
	var hair := SphereMesh.new()
	hair.radius = 0.245
	hair.height = 0.48
	hair_mesh.mesh = hair
	hair_mesh.position = Vector3(0, 1.78, 0.045)
	hair_mesh.material_override = silhouette_material
	helena.add_child(hair_mesh)
	var arm_left := MeshInstance3D.new()
	var arm_shape_left := CapsuleMesh.new()
	arm_shape_left.radius = 0.10
	arm_shape_left.height = 0.88
	arm_left.mesh = arm_shape_left
	arm_left.position = Vector3(-0.38, 0.95, 0)
	arm_left.rotation.z = deg_to_rad(-8)
	arm_left.material_override = silhouette_material
	helena.add_child(arm_left)
	var arm_right := MeshInstance3D.new()
	var arm_shape_right := CapsuleMesh.new()
	arm_shape_right.radius = 0.10
	arm_shape_right.height = 0.88
	arm_right.mesh = arm_shape_right
	arm_right.position = Vector3(0.38, 0.95, 0)
	arm_right.rotation.z = deg_to_rad(8)
	arm_right.material_override = silhouette_material
	helena.add_child(arm_right)
	var silhouette_tween := helena.create_tween()
	silhouette_tween.set_loops()
	silhouette_tween.tween_property(helena, "position:y", 0.07, 2.4).set_trans(Tween.TRANS_SINE)
	silhouette_tween.tween_property(helena, "position:y", -0.03, 2.4).set_trans(Tween.TRANS_SINE)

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
	camera.look_at(dream_root.position + Vector3(0, 1.35, 0), Vector3.UP)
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
