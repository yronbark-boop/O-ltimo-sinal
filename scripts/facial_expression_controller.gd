extends Node

# Reusable facial acting component. Attach as a child of a character visual root
# that contains the named eye, brow, mouth, pupil and eyelid nodes.
var left_eye: Node3D
var right_eye: Node3D
var left_brow: Node3D
var right_brow: Node3D
var mouth: Node3D
var left_pupil: Node3D
var right_pupil: Node3D
var left_lid: Node3D
var right_lid: Node3D

var expression := "neutral"
var intensity := 1.0
var left_brow_base := Vector3.ZERO
var right_brow_base := Vector3.ZERO
var mouth_base_position := Vector3.ZERO
var mouth_base_scale := Vector3.ONE
var left_eye_base_scale := Vector3.ONE
var right_eye_base_scale := Vector3.ONE
var left_pupil_base_scale := Vector3.ONE
var right_pupil_base_scale := Vector3.ONE
var left_pupil_base_position := Vector3.ZERO
var right_pupil_base_position := Vector3.ZERO
var look_direction := Vector2.ZERO
var speaking := false
var speech_clock := 0.0
var left_lid_base_position := Vector3.ZERO
var right_lid_base_position := Vector3.ZERO
var blink_clock := 1.7
var blink_phase := 0.0
var smoothing := 14.0

func _ready() -> void:
	name = "FacialExpressionController"
	var root := get_parent() as Node3D
	if root == null:
		set_process(false)
		return
	left_eye = root.get_node_or_null("LeftEye") as Node3D
	right_eye = root.get_node_or_null("RightEye") as Node3D
	left_brow = root.get_node_or_null("LeftEyebrow") as Node3D
	right_brow = root.get_node_or_null("RightEyebrow") as Node3D
	mouth = root.get_node_or_null("Mouth") as Node3D
	left_pupil = root.get_node_or_null("LeftPupil") as Node3D
	right_pupil = root.get_node_or_null("RightPupil") as Node3D
	left_lid = root.get_node_or_null("LeftUpperEyelid") as Node3D
	right_lid = root.get_node_or_null("RightUpperEyelid") as Node3D
	if left_brow: left_brow_base = left_brow.position
	if right_brow: right_brow_base = right_brow.position
	if mouth:
		mouth_base_position = mouth.position
		mouth_base_scale = mouth.scale
	if left_eye: left_eye_base_scale = left_eye.scale
	if right_eye: right_eye_base_scale = right_eye.scale
	if left_pupil:
		left_pupil_base_scale = left_pupil.scale
		left_pupil_base_position = left_pupil.position
	if right_pupil:
		right_pupil_base_scale = right_pupil.scale
		right_pupil_base_position = right_pupil.position
	if left_lid: left_lid_base_position = left_lid.position
	if right_lid: right_lid_base_position = right_lid.position

func set_expression(expression_name: String, strength: float = 1.0) -> void:
	var allowed := ["neutral", "concerned", "sad", "angry", "surprised", "relieved", "focused"]
	expression = expression_name if expression_name in allowed else "neutral"
	intensity = clampf(strength, 0.0, 1.0)

func set_speaking(active: bool) -> void:
	speaking = active

func set_look_direction(direction: Vector2) -> void:
	look_direction = direction.limit_length(1.0)

func _process(delta: float) -> void:
	var blend := 1.0 - exp(-smoothing * delta)
	if speaking:
		speech_clock += delta
	else:
		speech_clock = move_toward(speech_clock, 0.0, delta * 5.0)
	var brow_left_angle := 0.0
	var brow_right_angle := 0.0
	var mouth_height := mouth_base_scale.y
	if speaking:
		mouth_height *= 1.0 + 1.35 * absf(sin(speech_clock * 11.0))
	var mouth_y := mouth_base_position.y
	var eye_open := 1.0
	match expression:
		"concerned":
			brow_left_angle = -0.20 * intensity
			brow_right_angle = 0.20 * intensity
			mouth_height *= 1.55
			eye_open = 0.94
		"sad":
			brow_left_angle = 0.16 * intensity
			brow_right_angle = -0.16 * intensity
			mouth_y -= 0.006 * intensity
			mouth_height *= 1.5
			eye_open = 0.88
		"angry":
			brow_left_angle = 0.22 * intensity
			brow_right_angle = -0.22 * intensity
			mouth_height *= 1.7
			eye_open = 0.86
		"surprised":
			mouth_height *= 3.2
			eye_open = 1.28
		"relieved":
			brow_left_angle = -0.06 * intensity
			brow_right_angle = 0.06 * intensity
			mouth_height *= 1.45
			eye_open = 1.04
		"focused":
			brow_left_angle = 0.10 * intensity
			brow_right_angle = -0.10 * intensity
			eye_open = 0.90
	if left_brow:
		left_brow.rotation.z = lerpf(left_brow.rotation.z, brow_left_angle, blend)
		left_brow.position = left_brow.position.lerp(left_brow_base + Vector3(0, 0.012 * intensity if expression == "surprised" else 0.0, 0), blend)
	if right_brow:
		right_brow.rotation.z = lerpf(right_brow.rotation.z, brow_right_angle, blend)
		right_brow.position = right_brow.position.lerp(right_brow_base + Vector3(0, 0.012 * intensity if expression == "surprised" else 0.0, 0), blend)
	if mouth:
		var target_scale := Vector3(mouth_base_scale.x, mouth_height, mouth_base_scale.z)
		mouth.scale = mouth.scale.lerp(target_scale, blend)
		mouth.position = mouth.position.lerp(Vector3(mouth_base_position.x, mouth_y, mouth_base_position.z), blend)
	blink_clock += delta
	if blink_clock >= 3.0:
		blink_clock = 0.0
		blink_phase = 0.15
	if blink_phase > 0.0:
		blink_phase = maxf(0.0, blink_phase - delta)
	var blink := sin((0.15 - blink_phase) / 0.15 * PI) if blink_phase > 0.0 else 0.0
	var eye_factor := eye_open * (1.0 - blink * 0.90)
	if left_eye: left_eye.scale = left_eye.scale.lerp(Vector3(left_eye_base_scale.x, left_eye_base_scale.y * eye_factor, left_eye_base_scale.z), blend)
	if right_eye: right_eye.scale = right_eye.scale.lerp(Vector3(right_eye_base_scale.x, right_eye_base_scale.y * eye_factor, right_eye_base_scale.z), blend)
	if left_pupil:
		left_pupil.scale = left_pupil.scale.lerp(Vector3(left_pupil_base_scale.x, left_pupil_base_scale.y * eye_factor, left_pupil_base_scale.z), blend)
		var left_target := left_pupil_base_position + Vector3(look_direction.x * 0.009, look_direction.y * 0.006, 0.0)
		left_pupil.position = left_pupil.position.lerp(left_target, blend)
	if right_pupil:
		right_pupil.scale = right_pupil.scale.lerp(Vector3(right_pupil_base_scale.x, right_pupil_base_scale.y * eye_factor, right_pupil_base_scale.z), blend)
		var right_target := right_pupil_base_position + Vector3(look_direction.x * 0.009, look_direction.y * 0.006, 0.0)
		right_pupil.position = right_pupil.position.lerp(right_target, blend)
	var lid_drop := (1.0 - minf(eye_open, 1.0)) * 0.008 + blink * 0.010
	if left_lid: left_lid.position = left_lid.position.lerp(left_lid_base_position + Vector3(0, -lid_drop, 0), blend)
	if right_lid: right_lid.position = right_lid.position.lerp(right_lid_base_position + Vector3(0, -lid_drop, 0), blend)
