extends CharacterBody3D

const SPEED := 2.7
const TURN_SPEED := 8.0
const GRAVITY := 18.0
var camera_pivot: Node3D
var camera: Camera3D
var interact_area: Area3D
var animation_clock := 0.0
var moving_amount := 0.0
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var character_visual: Node3D
var head_visual: Node3D

func _ready() -> void:
	_ensure_input_actions()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.72
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.86
	add_child(collision)
	_build_human_model()

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.48, 0)
	add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.name = "SpringArm3D"
	spring.spring_length = 4.2
	spring.margin = 0.2
	camera_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	spring.add_child(camera)
	camera.current = true
	camera_pivot.rotation.x = deg_to_rad(-10)

	interact_area = Area3D.new()
	interact_area.position = Vector3(0, 0.8, -1.0)
	var area_shape := CollisionShape3D.new()
	var area_sphere := SphereShape3D.new()
	area_sphere.radius = 1.0
	area_shape.shape = area_sphere
	interact_area.add_child(area_shape)
	add_child(interact_area)
	interact_area.body_entered.connect(_on_target_entered)
	interact_area.body_exited.connect(_on_target_exited)

func _build_human_model() -> void:
	character_visual = Node3D.new()
	character_visual.name = "ErickVisual"
	add_child(character_visual)
	var dark_clothes := Color(0.012, 0.012, 0.016)
	var leather := Color(0.025, 0.025, 0.03)
	var trousers := Color(0.012, 0.012, 0.014)
	var skin := Color(0.68, 0.46, 0.34)
	var hair := Color(0.025, 0.018, 0.016)
	var shoe := Color(0.008, 0.008, 0.009)

	_add_capsule(character_visual, "BlackShirt", 0.245, 0.65, Vector3(0, 1.12, 0), dark_clothes)
	_add_capsule(character_visual, "LeatherJacket", 0.265, 0.69, Vector3(0, 1.12, -0.006), leather)
	_add_box_mesh(character_visual, "JacketFrontLeft", Vector3(-0.105, 1.30, 0.225), Vector3(0.10, 0.34, 0.035), leather)
	_add_box_mesh(character_visual, "JacketFrontRight", Vector3(0.105, 1.30, 0.225), Vector3(0.10, 0.34, 0.035), leather)
	_add_box_mesh(character_visual, "JacketLapelsLeft", Vector3(-0.105, 1.43, 0.235), Vector3(0.11, 0.20, 0.035), leather)
	_add_box_mesh(character_visual, "JacketLapelsRight", Vector3(0.105, 1.43, 0.235), Vector3(0.11, 0.20, 0.035), leather)
	_add_box_mesh(character_visual, "JacketZipper", Vector3(0, 1.27, 0.249), Vector3(0.012, 0.29, 0.012), Color(0.20, 0.20, 0.21))
	_add_box_mesh(character_visual, "JacketPocketLeft", Vector3(-0.17, 1.20, 0.22), Vector3(0.10, 0.012, 0.025), Color(0.018, 0.018, 0.022))
	_add_box_mesh(character_visual, "JacketPocketRight", Vector3(0.17, 1.20, 0.22), Vector3(0.10, 0.012, 0.025), Color(0.018, 0.018, 0.022))
	# Tailored construction details: shoulder panels, collar, cuffs and subtle seams.
	_add_box_mesh(character_visual, "JacketShoulderLeft", Vector3(-0.19, 1.405, 0.015), Vector3(0.19, 0.12, 0.36), leather)
	_add_box_mesh(character_visual, "JacketShoulderRight", Vector3(0.19, 1.405, 0.015), Vector3(0.19, 0.12, 0.36), leather)
	_add_box_mesh(character_visual, "JacketCollarBack", Vector3(0, 1.48, -0.015), Vector3(0.30, 0.10, 0.24), leather)
	_add_box_mesh(character_visual, "JacketHem", Vector3(0, 0.80, 0.0), Vector3(0.47, 0.055, 0.32), leather)
	_add_box_mesh(character_visual, "JacketSeamLeft", Vector3(-0.205, 1.12, 0.198), Vector3(0.012, 0.42, 0.012), Color(0.065, 0.065, 0.07))
	_add_box_mesh(character_visual, "JacketSeamRight", Vector3(0.205, 1.12, 0.198), Vector3(0.012, 0.42, 0.012), Color(0.065, 0.065, 0.07))
	_add_capsule(character_visual, "Neck", 0.095, 0.18, Vector3(0, 1.52, 0), skin)
	_add_sphere(character_visual, "Head", Vector3(0, 1.69, 0), Vector3(0.205, 0.255, 0.19), skin)
	head_visual = character_visual.get_node("Head") as Node3D
	_add_sphere(character_visual, "MessyLongHairTop", Vector3(0, 1.87, -0.015), Vector3(0.22, 0.15, 0.21), hair)
	_add_sphere(character_visual, "LongHairBack", Vector3(0, 1.69, -0.105), Vector3(0.205, 0.29, 0.12), hair)
	_add_capsule(character_visual, "LongHairLeft", 0.065, 0.48, Vector3(-0.17, 1.61, -0.025), hair)
	_add_capsule(character_visual, "LongHairRight", 0.065, 0.48, Vector3(0.17, 1.61, -0.025), hair)
	_add_sphere(character_visual, "HairFringe", Vector3(0, 1.83, 0.15), Vector3(0.18, 0.10, 0.08), hair)
	_add_sphere(character_visual, "LeftEar", Vector3(-0.205, 1.69, 0), Vector3(0.045, 0.065, 0.045), skin)
	_add_sphere(character_visual, "RightEar", Vector3(0.205, 1.69, 0), Vector3(0.045, 0.065, 0.045), skin)
	_add_sphere(character_visual, "LeftEye", Vector3(-0.075, 1.705, 0.174), Vector3(0.025, 0.018, 0.012), Color(0.12, 0.09, 0.075))
	_add_sphere(character_visual, "RightEye", Vector3(0.075, 1.705, 0.174), Vector3(0.025, 0.018, 0.012), Color(0.12, 0.09, 0.075))
	_add_sphere(character_visual, "Nose", Vector3(0, 1.665, 0.19), Vector3(0.035, 0.045, 0.035), skin)
	_add_sphere(character_visual, "Mouth", Vector3(0, 1.615, 0.177), Vector3(0.045, 0.009, 0.008), Color(0.28, 0.12, 0.10))
	_add_sphere(character_visual, "LeftEyebrow", Vector3(-0.075, 1.745, 0.177), Vector3(0.052, 0.012, 0.012), hair)
	_add_sphere(character_visual, "RightEyebrow", Vector3(0.075, 1.745, 0.177), Vector3(0.052, 0.012, 0.012), hair)
	_add_sphere(character_visual, "NoseBridge", Vector3(0, 1.685, 0.178), Vector3(0.018, 0.038, 0.018), skin)

	left_arm = _make_limb(character_visual, "LeftArm", Vector3(-0.29, 1.34, 0), skin, leather, true)
	right_arm = _make_limb(character_visual, "RightArm", Vector3(0.29, 1.34, 0), skin, leather, true)
	left_leg = _make_limb(character_visual, "LeftLeg", Vector3(-0.135, 0.78, 0), skin, trousers, false)
	right_leg = _make_limb(character_visual, "RightLeg", Vector3(0.135, 0.78, 0), skin, trousers, false)
	_add_box_mesh(character_visual, "LeftShoe", Vector3(-0.135, 0.10, 0.075), Vector3(0.19, 0.16, 0.34), shoe)
	_add_box_mesh(character_visual, "RightShoe", Vector3(0.135, 0.10, 0.075), Vector3(0.19, 0.16, 0.34), shoe)
	_add_box_mesh(character_visual, "LeftBootSole", Vector3(-0.135, 0.035, 0.075), Vector3(0.195, 0.045, 0.35), Color(0.025, 0.025, 0.028))
	_add_box_mesh(character_visual, "RightBootSole", Vector3(0.135, 0.035, 0.075), Vector3(0.195, 0.045, 0.35), Color(0.025, 0.025, 0.028))
	_add_box_mesh(character_visual, "Belt", Vector3(0, 0.82, 0.015), Vector3(0.46, 0.055, 0.30), Color(0.018, 0.018, 0.02))
	_add_box_mesh(character_visual, "BeltBuckle", Vector3(0, 0.82, 0.173), Vector3(0.075, 0.065, 0.018), Color(0.18, 0.17, 0.15))

func _make_limb(parent: Node3D, limb_name: String, pos: Vector3, skin: Color, cloth: Color, arm: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = pos
	parent.add_child(pivot)
	if arm:
		_add_capsule(pivot, "UpperSleeve", 0.105, 0.42, Vector3(0, -0.20, 0), cloth)
		_add_capsule(pivot, "Forearm", 0.078, 0.36, Vector3(0, -0.55, 0), cloth)
		_add_sphere(pivot, "Hand", Vector3(0, -0.76, 0), Vector3(0.075, 0.095, 0.06), skin)
	else:
		_add_capsule(pivot, "Thigh", 0.13, 0.48, Vector3(0, -0.22, 0), cloth)
		_add_capsule(pivot, "Shin", 0.085, 0.43, Vector3(0, -0.61, 0), cloth)
	return pivot

func _add_capsule(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = _material(color)
	parent.add_child(mesh_node)

func _add_sphere(parent: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.scale = scale_value * 2.0
	mesh_node.material_override = _material(color)
	parent.add_child(mesh_node)

func _add_box_mesh(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = _material(color)
	parent.add_child(mesh_node)

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.34 if color.r < 0.04 and color.g < 0.04 and color.b < 0.04 else 0.76
	if color.r < 0.04 and color.g < 0.04 and color.b < 0.04:
		mat.metallic = 0.12
		mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	elif color.r > 0.45 and color.g > 0.25:
		mat.roughness = 0.68
	return mat

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	var controls := get_tree().current_scene.get_node_or_null("MobileControls")
	if controls and controls.has_method("get_move_vector"):
		input_vector = controls.get_move_vector()
	if input_vector.length() < 0.1:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var look_input := Vector2.ZERO
	if controls and controls.has_method("get_look_vector"):
		look_input = controls.get_look_vector()
	if look_input.length() > 0.12 and camera_pivot:
		camera_pivot.rotation.y -= look_input.x * delta * 2.2
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - look_input.y * delta * 1.8, deg_to_rad(-55), deg_to_rad(35))
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	moving_amount = direction.length()
	if moving_amount > 0.05:
		var target_angle := atan2(direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, TURN_SPEED * delta)
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 5.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0
	move_and_slide()
	_update_procedural_walk(delta)

func _update_procedural_walk(delta: float) -> void:
	animation_clock += delta * (8.5 if moving_amount > 0.05 else 1.8)
	var swing := sin(animation_clock) * 0.48 * moving_amount
	var counter_swing := sin(animation_clock + 0.18) * 0.42 * moving_amount
	left_leg.rotation.x = swing
	right_leg.rotation.x = -swing
	left_arm.rotation.x = -counter_swing * 0.82
	right_arm.rotation.x = counter_swing * 0.82
	# Subtle torso lean and breathing keep the character from feeling frozen.
	character_visual.rotation.z = lerpf(character_visual.rotation.z, -swing * 0.055, minf(delta * 7.0, 1.0))
	var idle_breath := sin(animation_clock * 1.15) * 0.004
	character_visual.scale.y = 1.0 + idle_breath
	character_visual.position.y = abs(sin(animation_clock * 2.0)) * 0.035 * moving_amount
	if head_visual:
		head_visual.rotation.x = sin(animation_clock * 0.72) * 0.025 * (1.0 - moving_amount)
		head_visual.rotation.z = sin(animation_clock * 0.55) * 0.012 * (1.0 - moving_amount)

func _on_target_entered(body: Node3D) -> void:
	if body.name == "ExitDoor":
		get_tree().current_scene.set_near_door(true)

func _on_target_exited(body: Node3D) -> void:
	if body.name == "ExitDoor":
		get_tree().current_scene.set_near_door(false)

func _ensure_input_actions() -> void:
	var actions := {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_forward": KEY_W,
		"move_back": KEY_S
	}
	for action_name in actions:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			var key_event := InputEventKey.new()
			key_event.physical_keycode = actions[action_name]
			InputMap.action_add_event(action_name, key_event)
