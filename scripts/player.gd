extends CharacterBody3D
## Erick em terceira pessoa. O movimento é relativo à câmera, que gira
## arrastando o lado direito da tela e não acompanha o giro do corpo.

const WALK_SPEED := 1.75
const RUN_SPEED := 3.3
const ACCELERATION := 9.0
const DECELERATION := 14.0
const TURN_SPEED := 10.0
const GRAVITY := 18.0
const RIG_SCRIPT = preload("res://scripts/character_rig.gd")

var camera_pivot: Node3D
var camera: Camera3D
var spring: SpringArm3D
var character_visual: Node3D
var look_sensitivity := 1.0
var yaw := 0.0
var pitch := deg_to_rad(-16.0)
var control_enabled := true

func _ready() -> void:
	_ensure_input_actions()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.72
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.86
	add_child(collision)
	character_visual = RIG_SCRIPT.new()
	character_visual.name = "ErickVisual"
	add_child(character_visual)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.top_level = true
	add_child(camera_pivot)
	spring = SpringArm3D.new()
	spring.name = "SpringArm3D"
	spring.spring_length = 2.7
	var probe := SphereShape3D.new()
	probe.radius = 0.16
	spring.shape = probe
	spring.add_excluded_object(get_rid())
	camera_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 68.0
	camera.near = 0.08
	spring.add_child(camera)
	camera.current = true
	snap_camera()

func snap_camera() -> void:
	camera_pivot.global_position = global_position + Vector3(0, 1.55, 0)
	camera_pivot.rotation = Vector3(pitch, yaw, 0)

func look(delta_pixels: Vector2) -> void:
	yaw = wrapf(yaw - delta_pixels.x * 0.006 * look_sensitivity, -PI, PI)
	pitch = clampf(pitch - delta_pixels.y * 0.004 * look_sensitivity, deg_to_rad(-55.0), deg_to_rad(15.0))

func face(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)

func _process(delta: float) -> void:
	var target := global_position + Vector3(0, 1.55, 0)
	camera_pivot.global_position = camera_pivot.global_position.lerp(target, 1.0 - exp(-14.0 * delta))
	camera_pivot.rotation = Vector3(pitch, yaw, 0)
	# some o corpo quando a câmera é empurrada para dentro dele
	character_visual.visible = spring.get_hit_length() > 0.55

func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	var controls := get_parent().get_node_or_null("MobileControls")
	if control_enabled:
		if controls:
			input_vector = controls.get_move_vector()
		if input_vector.length() < 0.1:
			input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_vector = input_vector.limit_length(1.0)
	var direction := Vector3(input_vector.x, 0, input_vector.y).rotated(Vector3.UP, yaw)
	var amount := direction.length()
	var target := Vector3.ZERO
	if amount > 0.1:
		var top := WALK_SPEED * minf(amount / 0.85, 1.0)
		if amount > 0.92:
			top = RUN_SPEED
		target = direction.normalized() * top
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-TURN_SPEED * delta))
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(target, (ACCELERATION if target.length() > flat.length() else DECELERATION) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	# a animação usa a velocidade real: encostado na parede, Erick não "patina"
	var real := get_real_velocity()
	character_visual.animate(delta, Vector3(real.x, 0, real.z).rotated(Vector3.UP, -rotation.y))

func _ensure_input_actions() -> void:
	var actions := {"move_left": KEY_A, "move_right": KEY_D, "move_forward": KEY_W, "move_back": KEY_S}
	for action_name in actions:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			var key_event := InputEventKey.new()
			key_event.physical_keycode = actions[action_name]
			InputMap.action_add_event(action_name, key_event)
