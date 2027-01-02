extends CanvasLayer

var overlay: ColorRect
var subtitle: Label
var title_label: Label
var dream_root: Node3D
var active_player: CharacterBody3D
var previous_environment: Environment
var dialogue_audio: AudioStreamPlayer
signal cutscene_finished
var cutscene_camera: Camera3D
var cutscene_ui: Control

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
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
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
	_show_dialogue("HELENA", "Estação Vale Seco...", "")
	await get_tree().create_timer(3.0).timeout
	_show_dialogue("ERICK", "O que tem lá?", "")
	await get_tree().create_timer(2.4).timeout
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
	# Erick wakes up in his own bed, rather than appearing already standing.
	active_player.global_position = Vector3(-6.1, 0.72, -2.4)
	active_player.rotation.y = 0.0
	active_player.visible = true
	active_player.set_physics_process(false)
	var player_camera := active_player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	var camera_pivot := active_player.get_node_or_null("CameraPivot") as Node3D
	var character_visual := active_player.get_node_or_null("ErickVisual") as Node3D
	if player_camera:
		player_camera.current = true
	if camera_pivot:
		camera_pivot.rotation.x = deg_to_rad(-34.0)
		camera_pivot.position.y = 0.95
	if character_visual:
		character_visual.rotation.x = deg_to_rad(-82.0)
		var wake_tween := create_tween()
		wake_tween.set_parallel(true)
		wake_tween.tween_property(character_visual, "rotation:x", 0.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if camera_pivot:
			wake_tween.tween_property(camera_pivot, "rotation:x", deg_to_rad(-10.0), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			wake_tween.tween_property(camera_pivot, "position:y", 1.48, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await wake_tween.finished
	active_player.set_physics_process(true)
	subtitle.text = ""
	var main_scene := get_tree().current_scene
	if main_scene:
		var controls := main_scene.get_node_or_null("MobileControls")
		var hud := main_scene.get_node_or_null("HUD")
		if controls:
			controls.visible = true
		if hud:
			hud.visible = true
	visible = false

func _begin_actor_cutscene(actor: CharacterBody3D, camera_position: Vector3) -> void:
	active_player = actor
	active_player.set_physics_process(false)
	active_player.velocity = Vector3.ZERO
	if is_instance_valid(cutscene_camera):
		cutscene_camera.queue_free()
	cutscene_camera = Camera3D.new()
	cutscene_camera.name = "OpeningCutsceneCamera"
	get_tree().current_scene.add_child(cutscene_camera)
	cutscene_camera.global_position = camera_position
	cutscene_camera.look_at(actor.global_position + Vector3(0, 1.25, 0), Vector3.UP)
	cutscene_camera.fov = 48.0
	cutscene_camera.current = true
	visible = true
	overlay.color = Color(0.006, 0.009, 0.015, 0.28)
	title_label.text = ""
	subtitle.text = ""

func _end_actor_cutscene() -> void:
	subtitle.text = ""
	if is_instance_valid(cutscene_camera):
		cutscene_camera.queue_free()
	var player_camera := active_player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if player_camera:
		player_camera.current = true
	active_player.set_physics_process(true)
	visible = false
	cutscene_finished.emit()

func _cutscene_line(speaker: String, line: String, duration: float = 2.2) -> void:
	_show_dialogue(speaker, line, "")
	await get_tree().create_timer(duration).timeout

func play_face_wash(actor: CharacterBody3D) -> void:
	actor.global_position = Vector3(-7.0, 0.05, 2.0)
	_begin_actor_cutscene(actor, Vector3(-5.0, 2.15, 2.7))
	actor.rotation.y = deg_to_rad(-90.0)
	var visual := actor.get_node_or_null("ErickVisual") as Node3D
	var left_arm := actor.get_node_or_null("ErickVisual/LeftArm") as Node3D
	var right_arm := actor.get_node_or_null("ErickVisual/RightArm") as Node3D
	if visual:
		visual.rotation.x = 0.0
	await get_tree().create_timer(0.8).timeout
	await _cutscene_line("ERICK", "Que sonho estranho...", 2.6)
	if left_arm:
		var hands_up := create_tween()
		hands_up.set_parallel(true)
		hands_up.tween_property(left_arm, "rotation:x", deg_to_rad(-72.0), 0.55)
		if right_arm:
			hands_up.tween_property(right_arm, "rotation:x", deg_to_rad(-72.0), 0.55)
		await hands_up.finished
	await get_tree().create_timer(1.1).timeout
	await _cutscene_line("ERICK", "...", 1.0)
	if left_arm:
		var hands_down := create_tween()
		hands_down.set_parallel(true)
		hands_down.tween_property(left_arm, "rotation:x", 0.0, 0.55)
		if right_arm:
			hands_down.tween_property(right_arm, "rotation:x", 0.0, 0.55)
		await hands_down.finished
	await get_tree().create_timer(0.6).timeout
	_end_actor_cutscene()

func play_research(actor: CharacterBody3D) -> void:
	actor.global_position = Vector3(-1.05, 0.05, -4.35)
	_begin_actor_cutscene(actor, Vector3(-3.1, 2.0, -2.0))
	actor.rotation.y = deg_to_rad(180.0)
	await get_tree().create_timer(0.8).timeout
	_show_research_article()
	await _cutscene_line("ERICK", "Pera aí...", 1.8)
	await _cutscene_line("ERICK", "Essa silhueta...", 2.0)
	await _cutscene_line("ERICK", "É igual à que eu vi no sonho.", 2.8)
	await _cutscene_line("ERICK", "Que porra é essa...?", 2.2)
	await _cutscene_line("ERICK", "Preciso descobrir o que aconteceu.", 2.6)
	_hide_research_article()
	_end_actor_cutscene()

func _show_research_article() -> void:
	var article := PanelContainer.new()
	article.name = "ResearchArticle"
	article.anchor_left = 0.08
	article.anchor_right = 0.92
	article.anchor_top = 0.10
	article.anchor_bottom = 0.68
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.91, 0.91, 0.87, 0.98)
	style.border_color = Color(0.24, 0.27, 0.29)
	style.set_border_width_all(1)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	article.add_theme_stylebox_override("panel", style)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	article.add_child(content)
	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(text_column)
	var masthead := Label.new()
	masthead.text = "ARQUIVO NOTÍCIAS  •  INVESTIGAÇÃO"
	masthead.add_theme_font_size_override("font_size", 12)
	masthead.add_theme_color_override("font_color", Color(0.20, 0.24, 0.27))
	text_column.add_child(masthead)
	var headline := Label.new()
	headline.text = "MISTÉRIO NA ESTAÇÃO VALE SECO CONTINUA SEM EXPLICAÇÃO"
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.add_theme_font_size_override("font_size", 20)
	headline.add_theme_color_override("font_color", Color(0.055, 0.065, 0.075))
	text_column.add_child(headline)
	var date := Label.new()
	date.text = "Publicado há 11 meses  •  Arquivo local"
	date.add_theme_font_size_override("font_size", 11)
	date.add_theme_color_override("font_color", Color(0.30, 0.33, 0.34))
	text_column.add_child(date)
	var body := Label.new()
	body.text = "Uma ocorrência registrada há quase um ano na antiga Estação Vale Seco continua sem explicação. Uma fotografia anexada à reportagem mostra uma figura isolada ao fundo. A identidade da pessoa não foi confirmada."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color(0.12, 0.14, 0.15))
	text_column.add_child(body)
	var photo := ColorRect.new()
	photo.custom_minimum_size = Vector2(150, 160)
	photo.color = Color(0.20, 0.23, 0.25)
	content.add_child(photo)
	var silhouette_body := Polygon2D.new()
	silhouette_body.color = Color(0.012, 0.016, 0.021)
	silhouette_body.position = Vector2(75, 105)
	silhouette_body.polygon = PackedVector2Array([
		Vector2(-13, -58), Vector2(-25, -48), Vector2(-28, -18),
		Vector2(-38, 8), Vector2(-34, 53), Vector2(-45, 76),
		Vector2(45, 76), Vector2(34, 53), Vector2(38, 8),
		Vector2(28, -18), Vector2(25, -48), Vector2(13, -58)
	])
	photo.add_child(silhouette_body)
	var silhouette_head := Polygon2D.new()
	silhouette_head.color = Color(0.012, 0.016, 0.021)
	silhouette_head.position = Vector2(75, 43)
	silhouette_head.polygon = PackedVector2Array([
		Vector2(-12, -15), Vector2(-5, -21), Vector2(6, -20),
		Vector2(13, -11), Vector2(12, 7), Vector2(5, 17),
		Vector2(-6, 16), Vector2(-13, 6)
	])
	photo.add_child(silhouette_head)
	overlay.add_child(article)
	cutscene_ui = article

func _hide_research_article() -> void:
	if is_instance_valid(cutscene_ui):
		cutscene_ui.queue_free()
	cutscene_ui = null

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
	var silhouette_tween := create_tween()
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
