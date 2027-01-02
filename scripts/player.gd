extends CharacterBody3D

const IK_SOLVER = preload("res://scripts/procedural_ik_solver.gd")

const SPEED := 2.7
const TURN_SPEED := 6.2
const GROUND_ACCELERATION := 9.0
const GROUND_BRAKING := 12.0
const GRAVITY := 18.0
var camera_pivot: Node3D
var camera: Camera3D
var interact_area: Area3D
var animation_clock := 0.0
var moving_amount := 0.0
var left_arm: Node3D
var right_arm: Node3D
var right_wrist: Node3D
var right_elbow: Node3D
var left_fingers: Array[Node3D] = []
var right_fingers: Array[Node3D] = []
var interaction_active := false
var left_leg: Node3D
var right_leg: Node3D
var left_knee: Node3D
var right_knee: Node3D
var character_visual: Node3D
var head_visual: Node3D
var left_eye_visual: Node3D
var right_eye_visual: Node3D
var left_brow_visual: Node3D
var right_brow_visual: Node3D
var mouth_visual: Node3D
var facial_expression := "neutral"
var facial_intensity := 0.0
var blink_clock := 0.0
var blink_phase := 0.0
var left_pupil_visual: Node3D
var right_pupil_visual: Node3D
var left_lid_visual: Node3D
var right_lid_visual: Node3D
var target_left_brow_rotation := 0.0
var target_right_brow_rotation := 0.0
var target_mouth_height := 0.018
var target_mouth_y := 1.615
var target_eye_open := 1.0
var expression_smoothing := 13.0
var skin_detail_texture: Texture2D
var skin_normal_texture: Texture2D
var skin_roughness_texture: Texture2D
var movement_blend := 0.0
var last_move_direction := Vector3.ZERO
var movement_mode := 0 # 0 idle, 1 walk, 2 cautious, 3 run
var gait_phase_offset := 0.0
var camera_yaw_target := 0.0
var camera_pitch_target := deg_to_rad(-10.0)
const CAMERA_LOOK_SMOOTHING := 11.0

func _ready() -> void:
	_ensure_input_actions()
	skin_detail_texture = _create_skin_detail_texture()
	skin_normal_texture = _create_skin_normal_texture()
	skin_roughness_texture = _create_skin_roughness_texture()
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
	camera_yaw_target = camera_pivot.rotation.y
	camera_pitch_target = camera_pivot.rotation.x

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
	_add_head_mesh(character_visual, "Head", Vector3(0, 1.69, 0), skin)
	head_visual = character_visual.get_node("Head") as Node3D
	_add_sphere(character_visual, "MessyLongHairTop", Vector3(0, 1.87, -0.015), Vector3(0.22, 0.15, 0.21), hair)
	_add_sphere(character_visual, "LongHairBack", Vector3(0, 1.69, -0.105), Vector3(0.205, 0.29, 0.12), hair)
	_add_capsule(character_visual, "LongHairLeft", 0.065, 0.48, Vector3(-0.17, 1.61, -0.025), hair)
	_add_capsule(character_visual, "LongHairRight", 0.065, 0.48, Vector3(0.17, 1.61, -0.025), hair)
	_add_sphere(character_visual, "HairFringe", Vector3(0, 1.83, 0.15), Vector3(0.18, 0.10, 0.08), hair)
	# Layered fringe and side locks break up the single-piece hair silhouette.
	_add_capsule(character_visual, "FringeLockLeft", 0.038, 0.25, Vector3(-0.105, 1.785, 0.175), hair)
	_add_capsule(character_visual, "FringeLockCenter", 0.034, 0.23, Vector3(-0.015, 1.79, 0.19), hair)
	_add_capsule(character_visual, "FringeLockRight", 0.038, 0.25, Vector3(0.085, 1.785, 0.175), hair)
	_add_capsule(character_visual, "SideHairDetailLeft", 0.045, 0.34, Vector3(-0.19, 1.60, 0.015), hair)
	_add_capsule(character_visual, "SideHairDetailRight", 0.045, 0.34, Vector3(0.19, 1.60, 0.015), hair)
	_add_sphere(character_visual, "LeftEar", Vector3(-0.205, 1.69, 0), Vector3(0.045, 0.065, 0.045), skin)
	_add_sphere(character_visual, "RightEar", Vector3(0.205, 1.69, 0), Vector3(0.045, 0.065, 0.045), skin)
	_add_sphere(character_visual, "LeftEye", Vector3(-0.075, 1.705, 0.174), Vector3(0.025, 0.018, 0.012), Color(0.12, 0.09, 0.075))
	_add_sphere(character_visual, "RightEye", Vector3(0.075, 1.705, 0.174), Vector3(0.025, 0.018, 0.012), Color(0.12, 0.09, 0.075))
	_add_sphere(character_visual, "Nose", Vector3(0, 1.665, 0.19), Vector3(0.035, 0.045, 0.035), skin)
	_add_sphere(character_visual, "Mouth", Vector3(0, 1.615, 0.177), Vector3(0.045, 0.009, 0.008), Color(0.28, 0.12, 0.10))
	left_eye_visual = character_visual.get_node("LeftEye") as Node3D
	right_eye_visual = character_visual.get_node("RightEye") as Node3D
	mouth_visual = character_visual.get_node("Mouth") as Node3D
	_add_sphere(character_visual, "LeftEyebrow", Vector3(-0.075, 1.745, 0.177), Vector3(0.052, 0.012, 0.012), hair)
	_add_sphere(character_visual, "RightEyebrow", Vector3(0.075, 1.745, 0.177), Vector3(0.052, 0.012, 0.012), hair)
	left_brow_visual = character_visual.get_node("LeftEyebrow") as Node3D
	right_brow_visual = character_visual.get_node("RightEyebrow") as Node3D
	_add_sphere(character_visual, "NoseBridge", Vector3(0, 1.685, 0.178), Vector3(0.018, 0.038, 0.018), skin)
	# Small facial layers add depth to the eyes and ears without changing the approved face proportions.
	var iris := Color(0.20, 0.14, 0.10)
	var pupil := Color(0.025, 0.018, 0.014)
	var eyelid := Color(0.43, 0.27, 0.20)
	_add_sphere(character_visual, "LeftIris", Vector3(-0.075, 1.705, 0.185), Vector3(0.010, 0.010, 0.006), iris)
	_add_sphere(character_visual, "RightIris", Vector3(0.075, 1.705, 0.185), Vector3(0.010, 0.010, 0.006), iris)
	_add_sphere(character_visual, "LeftPupil", Vector3(-0.075, 1.705, 0.190), Vector3(0.0045, 0.006, 0.003), pupil)
	_add_sphere(character_visual, "RightPupil", Vector3(0.075, 1.705, 0.190), Vector3(0.0045, 0.006, 0.003), pupil)
	_add_sphere(character_visual, "LeftEyeHighlight", Vector3(-0.078, 1.710, 0.193), Vector3(0.0025, 0.0025, 0.0015), Color(0.92, 0.88, 0.78))
	_add_sphere(character_visual, "RightEyeHighlight", Vector3(0.072, 1.710, 0.193), Vector3(0.0025, 0.0025, 0.0015), Color(0.92, 0.88, 0.78))
	_add_sphere(character_visual, "LeftUpperEyelid", Vector3(-0.075, 1.721, 0.174), Vector3(0.034, 0.008, 0.009), eyelid)
	_add_sphere(character_visual, "RightUpperEyelid", Vector3(0.075, 1.721, 0.174), Vector3(0.034, 0.008, 0.009), eyelid)
	_add_sphere(character_visual, "LeftInnerEar", Vector3(-0.218, 1.69, 0.031), Vector3(0.012, 0.030, 0.009), eyelid)
	_add_sphere(character_visual, "RightInnerEar", Vector3(0.218, 1.69, 0.031), Vector3(0.012, 0.030, 0.009), eyelid)
	# Resolve optional facial parts only after every node has been created.
	left_pupil_visual = character_visual.get_node("LeftPupil") as Node3D
	right_pupil_visual = character_visual.get_node("RightPupil") as Node3D
	left_lid_visual = character_visual.get_node("LeftUpperEyelid") as Node3D
	right_lid_visual = character_visual.get_node("RightUpperEyelid") as Node3D

	left_arm = _make_limb(character_visual, "LeftArm", Vector3(-0.29, 1.34, 0), skin, leather, true)
	right_arm = _make_limb(character_visual, "RightArm", Vector3(0.29, 1.34, 0), skin, leather, true)
	left_leg = _make_limb(character_visual, "LeftLeg", Vector3(-0.135, 0.78, 0), skin, trousers, false)
	right_leg = _make_limb(character_visual, "RightLeg", Vector3(0.135, 0.78, 0), skin, trousers, false)
	left_knee = left_leg.get_node("Knee") as Node3D
	right_knee = right_leg.get_node("Knee") as Node3D
	_add_box_mesh(left_knee, "LeftShoe", Vector3(0, -0.30, 0.075), Vector3(0.19, 0.16, 0.34), shoe)
	_add_box_mesh(right_knee, "RightShoe", Vector3(0, -0.30, 0.075), Vector3(0.19, 0.16, 0.34), shoe)
	_add_box_mesh(left_knee, "LeftBootSole", Vector3(0, -0.365, 0.075), Vector3(0.195, 0.045, 0.35), Color(0.025, 0.025, 0.028))
	_add_box_mesh(right_knee, "RightBootSole", Vector3(0, -0.365, 0.075), Vector3(0.195, 0.045, 0.35), Color(0.025, 0.025, 0.028))
	# Restrained boot detailing: toe caps, tongues and lace rows on both shoes.
	for foot in [left_knee, right_knee]:
		_add_box_mesh(foot, "BootToeCap", Vector3(0, -0.285, 0.225), Vector3(0.155, 0.075, 0.075), Color(0.015, 0.015, 0.017))
		_add_box_mesh(foot, "BootTongue", Vector3(0, -0.245, 0.105), Vector3(0.095, 0.075, 0.035), Color(0.020, 0.020, 0.023))
		for lace_index in range(3):
			var lace_y := -0.235 - float(lace_index) * 0.025
			_add_box_mesh(foot, "BootLace_%d" % lace_index, Vector3(0, lace_y, 0.132), Vector3(0.105, 0.008, 0.012), Color(0.10, 0.10, 0.105))
	_add_box_mesh(character_visual, "Belt", Vector3(0, 0.82, 0.015), Vector3(0.46, 0.055, 0.30), Color(0.018, 0.018, 0.02))
	_add_box_mesh(character_visual, "BeltBuckle", Vector3(0, 0.82, 0.173), Vector3(0.075, 0.065, 0.018), Color(0.18, 0.17, 0.15))

	# Reusable facial actor component: future character models can attach the same controller.
	# Add a real anatomical bone hierarchy as the next rigging foundation.
	var humanoid_skeleton := Skeleton3D.new()
	humanoid_skeleton.name = "ErickSkeleton"
	humanoid_skeleton.set_script(preload("res://scripts/humanoid_skeleton.gd"))
	character_visual.add_child(humanoid_skeleton)

	# Replace the old unrigged primitive body with the bone-attached procedural model.
	for visual_part in character_visual.get_children():
		if visual_part != humanoid_skeleton and visual_part is Node3D:
			visual_part.visible = false
	var humanoid_model_builder = preload("res://scripts/procedural_humanoid_model.gd").new()
	humanoid_model_builder.build(humanoid_skeleton)

	var face_controller_script := preload("res://scripts/facial_expression_controller.gd")
	var face_controller := Node.new()
	face_controller.set_script(face_controller_script)
	character_visual.add_child(face_controller)

func _make_limb(parent: Node3D, limb_name: String, pos: Vector3, skin: Color, cloth: Color, arm: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = pos
	parent.add_child(pivot)
	if arm:
		_add_capsule(pivot, "UpperSleeve", 0.105, 0.42, Vector3(0, -0.20, 0), cloth)
		_add_box_mesh(pivot, "SleeveFoldOuter", Vector3(0.073, -0.32, 0.012), Vector3(0.012, 0.075, 0.13), Color(0.038, 0.038, 0.043))
		_add_box_mesh(pivot, "SleeveFoldInner", Vector3(-0.073, -0.34, 0.012), Vector3(0.012, 0.060, 0.12), Color(0.032, 0.032, 0.037))
		# Elbow pivot separates upper-arm and forearm motion.
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0, -0.39, 0)
		pivot.add_child(elbow)
		_add_capsule(elbow, "Forearm", 0.078, 0.36, Vector3(0, -0.17, 0), cloth)
		_add_capsule(elbow, "WristCuff", 0.080, 0.075, Vector3(0, -0.315, 0), Color(0.018, 0.018, 0.021))
		# Wrist and fingers articulate independently from the forearm.
		var wrist := Node3D.new()
		wrist.name = "Wrist"
		wrist.position = Vector3(0, -0.32, 0)
		elbow.add_child(wrist)
		if limb_name == "RightArm":
			right_elbow = elbow
		if limb_name == "RightArm":
			right_wrist = wrist
		_add_sphere(wrist, "Palm", Vector3(0, -0.055, 0), Vector3(0.060, 0.070, 0.043), skin)
		var finger_specs := [
			["Index", Vector3(-0.038, -0.112, 0.006), 0.011, 0.075],
			["Middle", Vector3(-0.013, -0.118, 0.006), 0.012, 0.083],
			["Ring", Vector3(0.013, -0.116, 0.006), 0.011, 0.078],
			["Little", Vector3(0.037, -0.108, 0.006), 0.009, 0.066]
		]
		for spec in finger_specs:
			var finger := Node3D.new()
			finger.name = "Finger" + spec[0]
			finger.position = spec[1]
			wrist.add_child(finger)
			_add_capsule(finger, "Proximal", spec[2], spec[3], Vector3(0, -spec[3] * 0.48, 0), skin)
			var middle_joint := Node3D.new()
			middle_joint.name = "MiddleJoint"
			middle_joint.position = Vector3(0, -spec[3] * 0.92, 0)
			finger.add_child(middle_joint)
			# Third segment adds a separate fingertip joint instead of one rigid distal piece.
			var tip_joint := Node3D.new()
			tip_joint.name = "TipJoint"
			tip_joint.position = Vector3(0, -spec[3] * 0.48, 0)
			middle_joint.add_child(tip_joint)
			_add_capsule(tip_joint, "Distal", spec[2] * 0.72, spec[3] * 0.42, Vector3(0, -spec[3] * 0.22, 0), skin)
			if limb_name == "LeftArm":
				left_fingers.append(finger)
			else:
				right_fingers.append(finger)
		var thumb_base := Node3D.new()
		thumb_base.name = "ThumbBase"
		thumb_base.position = Vector3(-0.052, -0.075, 0.020)
		thumb_base.rotation.z = deg_to_rad(-38.0)
		wrist.add_child(thumb_base)
		_add_capsule(thumb_base, "ThumbProximal", 0.013, 0.075, Vector3(0, -0.025, 0), skin)
		var thumb_tip := Node3D.new()
		thumb_tip.name = "ThumbTip"
		thumb_tip.position = Vector3(0, -0.060, 0)
		thumb_base.add_child(thumb_tip)
		_add_capsule(thumb_tip, "ThumbDistal", 0.011, 0.052, Vector3(0, -0.018, 0), skin)
	else:
		_add_capsule(pivot, "Thigh", 0.13, 0.48, Vector3(0, -0.22, 0), cloth)
		var knee := Node3D.new()
		knee.name = "Knee"
		knee.position = Vector3(0, -0.43, 0)
		pivot.add_child(knee)
		_add_sphere(knee, "KneeJoint", Vector3.ZERO, Vector3(0.09, 0.10, 0.09), cloth)
		_add_capsule(knee, "Shin", 0.085, 0.43, Vector3(0, -0.22, 0), cloth)
	return pivot

# Procedural two-segment IK for the current articulated Node3D arm.
# This is a positional solver approximation; a Skeleton3D bone rig is still a later upgrade.
func _calculate_arm_ik(arm: Node3D, elbow: Node3D, wrist: Node3D, target_global_position: Vector3, pole_local: Vector3 = Vector3(0.0, 0.0, 1.0)) -> Dictionary:
	var target_local := character_visual.to_local(target_global_position)
	var shoulder_local := arm.position
	var solution := IK_SOLVER.solve_two_bone(shoulder_local, target_local, pole_local, 0.39, 0.32)
	var elbow_local: Vector3 = solution["joint"]
	var wrist_target_local: Vector3 = solution["target"]
	var upper_direction := (elbow_local - shoulder_local).normalized()
	var shoulder_rotation := Quaternion(Vector3.DOWN, upper_direction)
	var elbow_position_in_arm := shoulder_rotation.inverse() * (elbow_local - shoulder_local)
	var forearm_direction_in_arm := shoulder_rotation.inverse() * (wrist_target_local - elbow_local).normalized()
	var elbow_rotation := Quaternion(Vector3.DOWN, forearm_direction_in_arm)
	return {
		"shoulder": shoulder_rotation.get_euler(),
		"elbow_position": elbow_position_in_arm,
		"elbow": elbow_rotation.get_euler(),
		"wrist_position": Vector3(0.0, -0.32, 0.0),
		"was_clamped": solution["was_clamped"]
	}


func _calculate_right_arm_ik(target_global_position: Vector3) -> Dictionary:
	return _calculate_arm_ik(right_arm, right_elbow, right_wrist, target_global_position)


# Public positional IK hook retained for callers that only know a hand point.
func apply_arm_ik_target(side: String, target_global_position: Vector3, pole_local: Vector3 = Vector3(0.0, 0.0, 1.0)) -> bool:
	var arm: Node3D = left_arm if side.to_lower() == "left" else right_arm
	if not arm:
		return false
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	var wrist := elbow.get_node_or_null("Wrist") as Node3D if elbow else null
	if not elbow or not wrist:
		return false
	var pose := _calculate_arm_ik(arm, elbow, wrist, target_global_position, pole_local)
	arm.rotation = pose["shoulder"]
	elbow.position = pose["elbow_position"]
	elbow.rotation = pose["elbow"]
	wrist.position = pose["wrist_position"]
	return true


# Full hand-contact entry point. The supplied transform is the desired palm
# pose in world space; the solver places the elbow, then the wrist is aligned
# to the target transform. grip_strength is normalized from 0 (open) to 1 (closed).
func apply_hand_contact_target(side: String, target_global_transform: Transform3D, grip_strength: float = 1.0, pole_local: Vector3 = Vector3(0.0, 0.0, 1.0)) -> bool:
	var use_left := side.to_lower() == "left"
	var arm: Node3D = left_arm if use_left else right_arm
	var elbow: Node3D = arm.get_node_or_null("Elbow") as Node3D if arm else null
	var wrist: Node3D = elbow.get_node_or_null("Wrist") as Node3D if elbow else null
	if not arm or not elbow or not wrist:
		return false
	var pose := _calculate_arm_ik(arm, elbow, wrist, target_global_transform.origin, pole_local)
	arm.rotation = pose["shoulder"]
	elbow.position = pose["elbow_position"]
	elbow.rotation = pose["elbow"]
	wrist.global_transform = target_global_transform
	var fingers: Array[Node3D] = left_fingers if use_left else right_fingers
	var curl := clampf(grip_strength, 0.0, 1.0)
	for index in range(fingers.size()):
		var finger := fingers[index]
		finger.rotation.x = lerpf(0.0, deg_to_rad(-38.0 - float(index) * 4.0), curl)
		var middle := finger.get_node_or_null("MiddleJoint") as Node3D
		if middle:
			middle.rotation.x = lerpf(0.0, deg_to_rad(-36.0 - float(index) * 2.0), curl)
			var tip := middle.get_node_or_null("TipJoint") as Node3D
			if tip:
				tip.rotation.x = lerpf(0.0, deg_to_rad(-24.0), curl)
	var thumb := wrist.get_node_or_null("ThumbBase") as Node3D
	if thumb:
		thumb.rotation = Vector3(deg_to_rad(-24.0 * curl), deg_to_rad(-16.0 * curl), deg_to_rad(18.0 * curl - 38.0))
	return true


func release_hand_contact(side: String) -> void:
	var use_left := side.to_lower() == "left"
	var arm: Node3D = left_arm if use_left else right_arm
	var fingers: Array[Node3D] = left_fingers if use_left else right_fingers
	if not arm:
		return
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	var wrist := elbow.get_node_or_null("Wrist") as Node3D if elbow else null
	var release := create_tween()
	release.set_parallel(true)
	release.set_trans(Tween.TRANS_CUBIC)
	release.set_ease(Tween.EASE_OUT)
	release.tween_property(arm, "rotation", Vector3.ZERO, 0.28)
	if elbow:
		release.tween_property(elbow, "position", Vector3(0.0, -0.39, 0.0), 0.28)
		release.tween_property(elbow, "rotation", Vector3.ZERO, 0.28)
	if wrist:
		release.tween_property(wrist, "position", Vector3(0.0, -0.32, 0.0), 0.28)
		release.tween_property(wrist, "rotation", Vector3.ZERO, 0.28)
	for finger in fingers:
		release.tween_property(finger, "rotation", Vector3.ZERO, 0.24)
		var middle := finger.get_node_or_null("MiddleJoint") as Node3D
		if middle:
			release.tween_property(middle, "rotation", Vector3.ZERO, 0.24)
			var tip := middle.get_node_or_null("TipJoint") as Node3D
			if tip:
				release.tween_property(tip, "rotation", Vector3.ZERO, 0.22)
	var thumb := wrist.get_node_or_null("ThumbBase") as Node3D if wrist else null
	if thumb:
		release.tween_property(thumb, "rotation", Vector3(0.0, 0.0, deg_to_rad(-38.0)), 0.24)


func play_door_reach_animation(handle_global_position: Vector3) -> void:
	if interaction_active:
		return
	interaction_active = true
	# Solve shoulder direction, elbow flexion and wrist reach from the handle target.
	var ik_pose := _calculate_right_arm_ik(handle_global_position)
	var reach_rotation: Vector3 = ik_pose["shoulder"]
	var elbow_rotation: Vector3 = ik_pose["elbow"]
	var elbow_position: Vector3 = ik_pose["elbow_position"]
	var reach := create_tween()
	reach.set_parallel(true)
	reach.set_trans(Tween.TRANS_CUBIC)
	reach.set_ease(Tween.EASE_OUT)
	reach.tween_property(right_arm, "rotation", reach_rotation, 0.46)
	# A small whole-body lean sells the weight shift toward the door.
	reach.tween_property(character_visual, "rotation:x", deg_to_rad(-2.5), 0.46)
	if head_visual:
		reach.tween_property(head_visual, "rotation:x", deg_to_rad(-4.0), 0.40)
	if right_elbow:
		reach.tween_property(right_elbow, "position", elbow_position, 0.46)
		reach.tween_property(right_elbow, "rotation", elbow_rotation, 0.46)
	if right_wrist:
		reach.tween_property(right_wrist, "position", Vector3(0.0, -0.32, 0.0), 0.46)
		reach.tween_property(right_wrist, "rotation", Vector3(deg_to_rad(-12.0), deg_to_rad(7.0), deg_to_rad(8.0)), 0.42)
	for i in range(right_fingers.size()):
		var finger := right_fingers[i]
		var curl := deg_to_rad([-31.0, -40.0, -46.0, -51.0][i])
		var finger_delay := 0.035 * float(i)
		reach.tween_property(finger, "rotation:x", curl, 0.34).set_delay(finger_delay)
		var middle_joint := finger.get_node_or_null("MiddleJoint") as Node3D
		if middle_joint:
			reach.tween_property(middle_joint, "rotation:x", deg_to_rad(-38.0 - float(i) * 2.5), 0.34).set_delay(finger_delay + 0.025)
			var tip_joint := middle_joint.get_node_or_null("TipJoint") as Node3D
			if tip_joint:
				reach.tween_property(tip_joint, "rotation:x", deg_to_rad(-22.0 - float(i) * 2.0), 0.30).set_delay(finger_delay + 0.07)
	var thumb_base := right_wrist.get_node_or_null("ThumbBase") as Node3D
	var thumb_tip := thumb_base.get_node_or_null("ThumbTip") as Node3D if thumb_base else null
	if thumb_base:
		# Oppose the thumb across the palm as the fingers close around the handle.
		reach.tween_property(thumb_base, "position", Vector3(-0.043, -0.083, 0.047), 0.38)
		reach.tween_property(thumb_base, "rotation:x", deg_to_rad(-24.0), 0.36)
		reach.tween_property(thumb_base, "rotation:y", deg_to_rad(-16.0), 0.36)
		reach.tween_property(thumb_base, "rotation:z", deg_to_rad(18.0), 0.36)
	if thumb_tip:
		reach.tween_property(thumb_tip, "rotation:x", deg_to_rad(-38.0), 0.36)
	await reach.finished
	# Keep the hand in its grasp pose while the handle and door move.


func swing_door_while_gripping(door_pivot: Node3D, handle: Node3D) -> void:
	# Keep updating the shoulder/arm aim as the handle travels with the door.
	var handle_press := create_tween()
	handle_press.set_trans(Tween.TRANS_SINE)
	handle_press.set_ease(Tween.EASE_IN_OUT)
	handle_press.tween_property(handle, "rotation:z", deg_to_rad(-24.0), 0.16)
	await handle_press.finished
	var handle_return := create_tween()
	handle_return.tween_property(handle, "rotation:z", 0.0, 0.18)
	await handle_return.finished
	var door_motion := create_tween()
	door_motion.set_trans(Tween.TRANS_SINE)
	door_motion.set_ease(Tween.EASE_OUT)
	door_motion.tween_property(door_pivot, "rotation:y", deg_to_rad(-85.0), 0.9)
	while door_motion.is_running():
		var ik_pose := _calculate_right_arm_ik(handle.global_position)
		var shoulder_goal: Vector3 = ik_pose["shoulder"]
		var elbow_goal: Vector3 = ik_pose["elbow"]
		var elbow_position_goal: Vector3 = ik_pose["elbow_position"]
		right_arm.rotation = right_arm.rotation.slerp(Quaternion.from_euler(shoulder_goal), 0.28).get_euler()
		if right_elbow:
			right_elbow.position = right_elbow.position.lerp(elbow_position_goal, 0.22)
			right_elbow.rotation = right_elbow.rotation.slerp(Quaternion.from_euler(elbow_goal), 0.22).get_euler()
		if right_wrist:
			right_wrist.position = right_wrist.position.lerp(Vector3(0.0, -0.32, 0.0), 0.16)
			# Let the wrist subtly follow the handle's actual rotation as the door swings.
			var door_yaw := wrapf(door_pivot.global_rotation.y, -PI, PI)
			var handle_roll := handle.rotation.z
			var wrist_goal := Quaternion.from_euler(Vector3(
				deg_to_rad(-12.0) + handle_roll * 0.12,
				deg_to_rad(7.0) + door_yaw * 0.22,
				deg_to_rad(8.0) + handle_roll * 0.30
			))
			right_wrist.quaternion = right_wrist.quaternion.slerp(wrist_goal, 0.12)
		# Keep a gentle squeeze while the hand remains on the moving handle.
		for finger_index in range(right_fingers.size()):
			var grip_finger := right_fingers[finger_index]
			var grip_middle := grip_finger.get_node_or_null("MiddleJoint") as Node3D
			if grip_middle:
				var squeeze := deg_to_rad(2.0 + float(finger_index) * 0.7)
				grip_middle.rotation.x = lerpf(grip_middle.rotation.x, deg_to_rad(-38.0 - float(finger_index) * 2.5) - squeeze, 0.10)
		await get_tree().process_frame
	await door_motion.finished

func finish_door_interaction() -> void:
	if not interaction_active:
		return
	var release := create_tween()
	release.set_parallel(true)
	release.set_trans(Tween.TRANS_CUBIC)
	release.set_ease(Tween.EASE_IN_OUT)
	release.tween_property(right_arm, "rotation", Vector3.ZERO, 0.40)
	release.tween_property(character_visual, "rotation:x", 0.0, 0.44)
	if head_visual:
		release.tween_property(head_visual, "rotation:x", 0.0, 0.38)
	if right_elbow:
		release.tween_property(right_elbow, "rotation", Vector3.ZERO, 0.40)
	if right_wrist:
		release.tween_property(right_wrist, "position", Vector3(0, -0.32, 0), 0.40)
		release.tween_property(right_wrist, "rotation", Vector3.ZERO, 0.36)
	for finger in right_fingers:
		release.tween_property(finger, "rotation:x", 0.0, 0.34)
		var middle_joint := finger.get_node_or_null("MiddleJoint") as Node3D
		if middle_joint:
			release.tween_property(middle_joint, "rotation:x", 0.0, 0.34)
			var tip_joint := middle_joint.get_node_or_null("TipJoint") as Node3D
			if tip_joint:
				release.tween_property(tip_joint, "rotation:x", 0.0, 0.30)
	var thumb_base := right_wrist.get_node_or_null("ThumbBase") as Node3D if right_wrist else null
	if thumb_base:
		release.tween_property(thumb_base, "position", Vector3(-0.052, -0.075, 0.020), 0.34)
		release.tween_property(thumb_base, "rotation", Vector3(0.0, 0.0, deg_to_rad(-38.0)), 0.34)
		var thumb_tip := thumb_base.get_node_or_null("ThumbTip") as Node3D
		if thumb_tip:
			release.tween_property(thumb_tip, "rotation", Vector3.ZERO, 0.34)
	await release.finished
	interaction_active = false

func _add_head_mesh(parent: Node3D, node_name: String, pos: Vector3, skin_color: Color) -> void:
	# A tapered smooth head silhouette: slightly narrower jaw, fuller cheek area.
	const RINGS := 24
	const SEGMENTS := 32
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(RINGS + 1):
		var vertical := -1.0 + 2.0 * float(ring) / float(RINGS)
		var ring_radius := sqrt(maxf(0.0, 1.0 - vertical * vertical))
		var height_factor := clampf((vertical + 1.0) * 0.5, 0.0, 1.0)
		var jaw_taper := lerpf(0.78, 1.0, height_factor)
		for segment in range(SEGMENTS + 1):
			var angle := TAU * float(segment) / float(SEGMENTS)
			var x := cos(angle) * 0.205 * ring_radius * jaw_taper
			var z := sin(angle) * 0.19 * ring_radius
			var y := vertical * 0.255
			surface.set_uv(Vector2(float(segment) / float(SEGMENTS), float(ring) / float(RINGS)))
			surface.add_vertex(Vector3(x, y, z))
	for ring in range(RINGS):
		for segment in range(SEGMENTS):
			var a := ring * (SEGMENTS + 1) + segment
			var b := a + SEGMENTS + 1
			# Reverse the triangle winding so generated normals face outward.
			surface.add_index(a)
			surface.add_index(b)
			surface.add_index(a + 1)
			surface.add_index(a + 1)
			surface.add_index(b)
			surface.add_index(b + 1)
	surface.generate_normals()
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	mesh_node.mesh = surface.commit()
	mesh_node.position = pos
	mesh_node.material_override = _material(skin_color)
	parent.add_child(mesh_node)

func _add_capsule(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 8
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
	mesh.radial_segments = 40
	mesh.rings = 24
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

func _create_skin_detail_texture() -> Texture2D:
	# Build the base variation first, then stamp pores locally instead of
	# checking every pore against every pixel (keeps startup cost reasonable).
	const TEX_SIZE := 512
	var image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 731942
	for y in range(TEX_SIZE):
		for x in range(TEX_SIZE):
			var broad := sin(float(x) * 0.018) * 0.006 + cos(float(y) * 0.015) * 0.005
			var fine := rng.randf_range(-0.006, 0.006)
			var variation := clampf(1.0 + broad + fine, 0.94, 1.02)
			image.set_pixel(x, y, Color(variation + 0.002, variation, variation - 0.002, 1.0))
	for i in range(1150):
		var center_x := rng.randi_range(0, TEX_SIZE - 1)
		var center_y := rng.randi_range(0, TEX_SIZE - 1)
		var radius := rng.randf_range(0.7, 1.8)
		var radius_pixels := int(ceil(radius * 2.2))
		for offset_y in range(-radius_pixels, radius_pixels + 1):
			for offset_x in range(-radius_pixels, radius_pixels + 1):
				var px := posmod(center_x + offset_x, TEX_SIZE)
				var py := posmod(center_y + offset_y, TEX_SIZE)
				var distance_squared := float(offset_x * offset_x + offset_y * offset_y)
				if distance_squared <= radius * radius * 4.8:
					var falloff := exp(-distance_squared / maxf(radius * radius, 0.1))
					var old := image.get_pixel(px, py)
					var darkening := 0.018 * falloff
					image.set_pixel(px, py, Color(old.r - darkening, old.g - darkening, old.b - darkening, 1.0))
	return ImageTexture.create_from_image(image)

func _create_skin_normal_texture() -> Texture2D:
	var height_image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var normal_image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 194237
	for y in range(256):
		for x in range(256):
			var fine_pores := rng.randf_range(-0.018, 0.018)
			var broad_form := sin(float(x) * 0.19) * 0.012 + cos(float(y) * 0.17) * 0.010
			var height_value := 0.5 + broad_form + fine_pores
			height_image.set_pixel(x, y, Color(height_value, height_value, height_value, 1.0))
	for y in range(256):
		for x in range(256):
			var left := height_image.get_pixel((x + 255) % 256, y).r
			var right := height_image.get_pixel((x + 1) % 256, y).r
			var up := height_image.get_pixel(x, (y + 255) % 256).r
			var down := height_image.get_pixel(x, (y + 1) % 256).r
			var normal := Vector3((left - right) * 1.8, (up - down) * 1.8, 1.0).normalized()
			normal_image.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5, 1.0))
	return ImageTexture.create_from_image(normal_image)

func _create_skin_roughness_texture() -> Texture2D:
	# Fine roughness variation prevents skin from reflecting light like uniform plastic.
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 582941
	for y in range(256):
		for x in range(256):
			var broad := sin(float(x) * 0.043) * 0.035 + cos(float(y) * 0.037) * 0.028
			var fine := rng.randf_range(-0.045, 0.045)
			var value := clampf(0.78 + broad + fine, 0.62, 0.92)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	return ImageTexture.create_from_image(image)

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.metallic = 0.0
	mat.roughness = 0.72

	# Skin: broad, soft highlights rather than a plastic-looking shine.
	if color.r > 0.45 and color.g > 0.25 and color.b > 0.18:
		# Reduce the wax/plastic look and add fine, subtle surface variation.
		mat.roughness = 0.84
		mat.metallic = 0.0
		mat.specular = 0.24
		if skin_roughness_texture:
			mat.roughness_texture = skin_roughness_texture
		mat.subsurf_scatter_enabled = true
		mat.subsurf_scatter_strength = 0.08
		mat.backlight = Color(0.10, 0.045, 0.028)
		if skin_detail_texture:
			mat.albedo_texture = skin_detail_texture
		if skin_normal_texture:
			mat.normal_enabled = true
			mat.normal_texture = skin_normal_texture
			mat.normal_scale = 0.12

	# Dark clothing: preserve folds and silhouette under low indoor lighting.
	elif color.r < 0.04 and color.g < 0.04 and color.b < 0.04:
		mat.roughness = 0.48
		mat.metallic = 0.04
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.22
		mat.clearcoat_roughness = 0.38

	# Subtle specular response for the hair, without turning it into plastic.
	if color.r < 0.06 and color.g < 0.05 and color.b < 0.05:
		mat.roughness = minf(mat.roughness, 0.52)
		mat.anisotropy_enabled = true
		mat.anisotropy = 0.18
	return mat

func set_facial_expression(expression_name: String, intensity: float = 1.0) -> void:
	# Forward story-driven acting to the reusable controller attached to this character.
	if character_visual:
		var controller := character_visual.get_node_or_null("FacialExpressionController")
		if controller and controller.has_method("set_expression"):
			controller.set_expression(expression_name, intensity)


func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	var controls := get_tree().current_scene.get_node_or_null("MobileControls")
	if not interaction_active:
		if controls and controls.has_method("get_move_vector"):
			input_vector = controls.get_move_vector()
		if input_vector.length() < 0.1:
			input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Lock locomotion during object contact so the hand cannot drift away from the handle.
	var look_input := Vector2.ZERO
	if controls and controls.has_method("get_look_vector"):
		look_input = controls.get_look_vector()
	if look_input.length() > 0.12 and camera_pivot:
		camera_yaw_target -= look_input.x * delta * 2.2
		camera_pitch_target = clampf(camera_pitch_target - look_input.y * delta * 1.8, deg_to_rad(-55), deg_to_rad(35))
	if camera_pivot:
		var camera_blend := 1.0 - exp(-CAMERA_LOOK_SMOOTHING * delta)
		camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, camera_yaw_target, camera_blend)
		camera_pivot.rotation.x = lerpf(camera_pivot.rotation.x, camera_pitch_target, camera_blend)
		# Small breathing and footfall response keeps the third-person camera from feeling rigid.
		var camera_breath := sin(Time.get_ticks_msec() * 0.00135) * 0.006
		var camera_step := sin(animation_clock * 2.0) * movement_blend * 0.012
		camera_pivot.position.x = lerpf(camera_pivot.position.x, sin(animation_clock * 0.5) * 0.008 * (1.0 - movement_blend), delta * 3.0)
		camera_pivot.position.y = lerpf(camera_pivot.position.y, 1.48 + camera_breath + camera_step, delta * 5.0)
	# Movement follows the camera heading, so forward always means "where the camera looks".
	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	if camera_pivot:
		var camera_basis := camera_pivot.global_transform.basis
		direction = camera_basis.x * input_vector.x + camera_basis.z * input_vector.y
		direction.y = 0.0
	if direction.length() > 1.0:
		direction = direction.normalized()
	var run_requested := Input.is_action_pressed("move_run")
	var cautious_requested := Input.is_action_pressed("move_cautious")
	if controls and controls.has_method("is_run_held"):
		run_requested = run_requested or controls.is_run_held()
	if controls and controls.has_method("is_cautious_held"):
		cautious_requested = cautious_requested or controls.is_cautious_held()
	var desired_speed := SPEED
	if run_requested:
		desired_speed = SPEED * 1.55
	elif cautious_requested:
		desired_speed = SPEED * 0.48
	var desired_velocity := direction * desired_speed
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var response := GROUND_ACCELERATION if direction.length() > 0.05 else GROUND_BRAKING
	horizontal_velocity = horizontal_velocity.move_toward(desired_velocity, response * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
	moving_amount = clampf(horizontal_velocity.length() / (SPEED * 1.55), 0.0, 1.0)
	movement_blend = move_toward(movement_blend, moving_amount, delta * 2.8)
	var requested_mode := 0
	if direction.length() > 0.05:
		requested_mode = 1
		if run_requested:
			requested_mode = 3
		elif cautious_requested:
			requested_mode = 2
	if requested_mode != movement_mode:
		movement_mode = requested_mode
		gait_phase_offset = animation_clock
	if direction.length() > 0.05:
		var target_angle := atan2(direction.x, -direction.z)
		var turn_weight := clampf(TURN_SPEED * delta * (0.35 + direction.length()), 0.0, 1.0)
		rotation.y = lerp_angle(rotation.y, target_angle, turn_weight)
	# Smoothly align the visual body with travel while retaining a little torso follow-through.
	var local_direction := global_transform.basis.inverse() * horizontal_velocity
	var side_motion := clampf(local_direction.x / SPEED, -1.0, 1.0)
	character_visual.rotation.y = lerpf(character_visual.rotation.y, -side_motion * 0.10, delta * 3.0)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0
	move_and_slide()
	_update_procedural_walk(delta)

func _resolve_foot_target(ankle_target_local: Vector3) -> Vector3:
	# Probe the real floor below the animated ankle target. This keeps the foot
	# from sinking through uneven walkable surfaces when collision is available.
	var candidate_global := character_visual.to_global(ankle_target_local)
	var ray_start := candidate_global + Vector3.UP * 0.34
	var ray_end := candidate_global - Vector3.UP * 0.82
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ankle_target_local
	var grounded_global: Vector3 = hit["position"] + Vector3.UP * 0.065
	return character_visual.to_local(grounded_global)


func _apply_leg_ik(leg: Node3D, knee: Node3D, ankle_target_local: Vector3, pole_local: Vector3, weight: float) -> void:
	var root_local := leg.position
	var solution := IK_SOLVER.solve_two_bone(root_local, ankle_target_local, pole_local, 0.43, 0.43)
	var knee_local: Vector3 = solution["joint"]
	var ankle_local: Vector3 = solution["target"]
	var upper_direction := (knee_local - root_local).normalized()
	var hip_goal := Quaternion(Vector3.DOWN, upper_direction)
	var knee_offset_in_hip := hip_goal.inverse() * (knee_local - root_local)
	var shin_direction_in_hip := hip_goal.inverse() * (ankle_local - knee_local).normalized()
	var knee_goal := Quaternion(Vector3.DOWN, shin_direction_in_hip)
	leg.rotation = leg.rotation.slerp(hip_goal, weight).get_euler()
	knee.position = knee.position.lerp(knee_offset_in_hip, weight)
	knee.quaternion = knee.quaternion.slerp(knee_goal, weight)


func _update_procedural_walk(delta: float) -> void:
	var active := movement_blend > 0.08
	# Advance gait from travelled speed; fade the cycle naturally as the character stops.
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if active:
		animation_clock += delta * (horizontal_speed / SPEED) * 7.2
	var blend := minf(delta * (7.0 if active else 4.5), 1.0)
	var phase := animation_clock
	var left_phase := sin(phase)
	var right_phase := sin(phase + PI)
	var gait_strength := movement_blend
	var stride_scale := 1.0
	var lift_scale := 1.0
	var arm_scale := 1.0
	if movement_mode == 2:
		stride_scale = 0.58
		lift_scale = 0.62
		arm_scale = 0.72
	elif movement_mode == 3:
		stride_scale = 1.28
		lift_scale = 1.18
		arm_scale = 1.22
	var stride := 0.43 * gait_strength * stride_scale
	var left_lift := pow(maxf(0.0, cos(phase)), 1.35) * 0.38 * gait_strength * lift_scale
	var right_lift := pow(maxf(0.0, cos(phase + PI)), 1.35) * 0.38 * gait_strength * lift_scale
	# Foot targets drive a two-bone hip/knee solve instead of rotating the
	# entire leg as one rigid piece. The ankle targets lift and stride independently.
	var left_ankle_target := left_leg.position + Vector3(0.0, -0.86 + left_lift, -left_phase * stride)
	var right_ankle_target := right_leg.position + Vector3(0.0, -0.86 + right_lift, -right_phase * stride)
	left_ankle_target = _resolve_foot_target(left_ankle_target)
	right_ankle_target = _resolve_foot_target(right_ankle_target)
	_apply_leg_ik(left_leg, left_knee, left_ankle_target, Vector3(0.0, 0.0, 1.0), blend)
	_apply_leg_ik(right_leg, right_knee, right_ankle_target, Vector3(0.0, 0.0, 1.0), blend)
	var arm_swing := 0.29 * gait_strength * arm_scale
	if not interaction_active:
		left_arm.rotation.x = lerpf(left_arm.rotation.x, -right_phase * arm_swing, blend)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -left_phase * arm_swing, blend)
		left_arm.rotation.z = lerpf(left_arm.rotation.z, 0.035 + gait_strength * 0.025, blend)
		right_arm.rotation.z = lerpf(right_arm.rotation.z, -0.035 - gait_strength * 0.025, blend)
	# Running adds a modest elbow bend and shoulder lift; cautious movement keeps arms close.
	var elbow_bend := 0.0
	var shoulder_tension := 0.0
	if movement_mode == 3:
		elbow_bend = 0.20 * gait_strength
		shoulder_tension = 0.045 * gait_strength
	elif movement_mode == 2:
		elbow_bend = 0.10 * gait_strength
		shoulder_tension = 0.018 * gait_strength
	if not interaction_active:
		for arm in [left_arm, right_arm]:
			var target_z: float = signf(arm.position.x) * (0.035 + gait_strength * 0.025 + shoulder_tension)
			arm.rotation.y = lerpf(arm.rotation.y, elbow_bend, blend)
			arm.rotation.z = lerpf(arm.rotation.z, target_z, blend)
	# Torso counter-rotation and shoulder sway respond to footsteps outside interactions.
	if not interaction_active:
		var torso_lean := -0.035 * gait_strength
		character_visual.rotation.x = lerpf(character_visual.rotation.x, torso_lean, blend)
		character_visual.rotation.z = lerpf(character_visual.rotation.z, sin(phase * 0.5) * 0.012 * gait_strength, blend)
	var step_bob := pow(absf(sin(phase)), 1.4) * 0.014 * gait_strength
	var idle_breath := sin(Time.get_ticks_msec() * 0.00115) * 0.005
	character_visual.scale.y = lerpf(character_visual.scale.y, 1.0 + idle_breath, blend)
	character_visual.position.y = lerpf(character_visual.position.y, step_bob, blend)
	if head_visual:
		var head_counter := -torso_lean * 0.3
		var head_turn := sin(phase * 0.25) * 0.018 * gait_strength
		head_visual.rotation.x = lerpf(head_visual.rotation.x, head_counter + sin(phase * 0.5) * 0.008 * gait_strength, blend)
		head_visual.rotation.y = lerpf(head_visual.rotation.y, head_turn, blend)
		head_visual.rotation.z = lerpf(head_visual.rotation.z, -shoulder_sway * 0.45, blend)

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
		"move_back": KEY_S,
		"move_run": KEY_SHIFT,
		"move_cautious": KEY_CTRL
	}
	for action_name in actions:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			var key_event := InputEventKey.new()
			key_event.physical_keycode = actions[action_name]
			InputMap.action_add_event(action_name, key_event)
