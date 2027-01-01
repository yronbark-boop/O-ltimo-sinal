extends CharacterBody3D

const SPEED := 2.7
const TURN_SPEED := 8.0
const GRAVITY := 18.0
var camera_pivot: Node3D
var camera: Camera3D
var interact_area: Area3D

func _ready() -> void:
	_ensure_input_actions()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.88
	add_child(collision)

	var body_mesh := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.75
	body_mesh.mesh = body
	body_mesh.position.y = 0.88
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.14, 0.18)
	body_mesh.material_override = material
	add_child(body_mesh)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.55, 0)
	add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.name = "SpringArm3D"
	spring.spring_length = 4.2
	spring.margin = 0.2
	camera_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 0, 0)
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

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	var controls := get_tree().current_scene.get_node_or_null("MobileControls")
	if controls and controls.has_method("get_move_vector"):
		input_vector = controls.get_move_vector()
	if input_vector.length() < 0.1:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	if direction.length() > 0.05:
		var target_angle := atan2(direction.x, direction.z)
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
