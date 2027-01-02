extends RefCounted

# Builds a complete procedural, bone-attached character from Godot primitives.
# Each body part follows a real Skeleton3D bone. This is a rigid-segment rig,
# not a continuous deforming skin mesh; imported skin weights can replace it later.

var skeleton: Skeleton3D
var black_material: StandardMaterial3D
var leather_material: StandardMaterial3D
var skin_material: StandardMaterial3D
var hair_material: StandardMaterial3D
var shoe_material: StandardMaterial3D
var detail_material: StandardMaterial3D

func build(target_skeleton: Skeleton3D) -> void:
	skeleton = target_skeleton
	black_material = _material(Color(0.012, 0.012, 0.016), 0.82)
	leather_material = _material(Color(0.028, 0.027, 0.032), 0.34)
	skin_material = _material(Color(0.48, 0.29, 0.21), 0.72)
	hair_material = _material(Color(0.012, 0.009, 0.008), 0.42)
	shoe_material = _material(Color(0.008, 0.008, 0.009), 0.38)
	detail_material = _material(Color(0.16, 0.14, 0.11), 0.48)
	_build_torso()
	_build_head()
	_build_arms()
	_build_hands()
	_build_legs()

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _attachment(bone_name: String, node_name: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = node_name
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	return attachment

func _capsule(parent: Node3D, node_name: String, radius: float, height: float, local_pos: Vector3, material: Material, local_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	mesh.radial_segments = 12
	mesh.rings = 6
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = local_pos
	instance.rotation = local_rotation
	parent.add_child(instance)
	return instance

func _box(parent: Node3D, node_name: String, size: Vector3, local_pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = local_pos
	parent.add_child(instance)
	return instance

func _sphere(parent: Node3D, node_name: String, scale: Vector3, local_pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 10
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.scale = scale
	instance.position = local_pos
	parent.add_child(instance)
	return instance

func _build_torso() -> void:
	var pelvis := _attachment("Pelvis", "RigPelvis")
	_capsule(pelvis, "BlackTrousersWaist", 0.225, 0.30, Vector3(0, -0.055, 0), black_material)
	_box(pelvis, "Belt", Vector3(0.44, 0.055, 0.29), Vector3(0, 0.02, 0), shoe_material)
	_box(pelvis, "BeltBuckle", Vector3(0.065, 0.06, 0.018), Vector3(0, 0.02, 0.15), detail_material)
	var chest := _attachment("Chest", "RigChest")
	_capsule(chest, "BlackShirt", 0.235, 0.70, Vector3(0, -0.17, 0), black_material)
	_capsule(chest, "LeatherJacket", 0.255, 0.72, Vector3(0, -0.17, -0.012), leather_material)
	_box(chest, "JacketZip", Vector3(0.012, 0.42, 0.012), Vector3(0, -0.18, 0.235), detail_material)
	_box(chest, "JacketLeftLap", Vector3(0.105, 0.25, 0.035), Vector3(-0.09, -0.015, 0.235), leather_material)
	_box(chest, "JacketRightLap", Vector3(0.105, 0.25, 0.035), Vector3(0.09, -0.015, 0.235), leather_material)
	_capsule(chest, "RaisedLeatherCollar", 0.13, 0.16, Vector3(0, 0.22, -0.015), leather_material)

func _build_head() -> void:
	var neck := _attachment("Neck", "RigNeck")
	_capsule(neck, "NeckSkin", 0.075, 0.20, Vector3(0, 0.015, 0), skin_material)
	var head := _attachment("Head", "RigHead")
	_sphere(head, "HeadShape", Vector3(0.36, 0.43, 0.34), Vector3(0, 0.015, 0), skin_material)
	_sphere(head, "HairCap", Vector3(0.38, 0.19, 0.37), Vector3(0, 0.19, -0.025), hair_material)
	_sphere(head, "LongHairBack", Vector3(0.34, 0.48, 0.19), Vector3(0, -0.12, -0.14), hair_material)
	_capsule(head, "LongHairLeft", 0.045, 0.40, Vector3(-0.17, -0.13, -0.015), hair_material)
	_capsule(head, "LongHairRight", 0.045, 0.40, Vector3(0.17, -0.13, -0.015), hair_material)
	_sphere(head, "Fringe", Vector3(0.30, 0.13, 0.12), Vector3(0, 0.13, 0.145), hair_material)
	for side in [-1.0, 1.0]:
		_sphere(head, "Eye_%s" % str(side), Vector3(0.035, 0.022, 0.014), Vector3(side * 0.075, 0.025, 0.165), shoe_material)
		_sphere(head, "Ear_%s" % str(side), Vector3(0.075, 0.10, 0.07), Vector3(side * 0.185, -0.005, 0), skin_material)
	_sphere(head, "Nose", Vector3(0.045, 0.07, 0.05), Vector3(0, -0.035, 0.17), skin_material)
	_box(head, "Mouth", Vector3(0.075, 0.009, 0.012), Vector3(0, -0.105, 0.163), detail_material)

func _build_arms() -> void:
	for side in ["L", "R"]:
		var upper := _attachment("UpperArm_" + side, "RigUpperArm_" + side)
		_capsule(upper, "LeatherSleeve_" + side, 0.095, 0.43, Vector3(0, -0.19, 0), leather_material)
		var forearm := _attachment("Forearm_" + side, "RigForearm_" + side)
		_capsule(forearm, "LeatherForearm_" + side, 0.075, 0.37, Vector3(0, -0.16, 0), leather_material)
		_capsule(forearm, "Cuff_" + side, 0.078, 0.07, Vector3(0, -0.31, 0), black_material)
		var hand := _attachment("Hand_" + side, "RigHand_" + side)
		_sphere(hand, "Palm_" + side, Vector3(0.12, 0.14, 0.075), Vector3(0, -0.055, 0), skin_material)

func _build_hands() -> void:
	for side in ["L", "R"]:
		var hand_name := "Hand_" + side
		for i in range(4):
			var finger_name := ["Index", "Middle", "Ring", "Little"][i] + "_" + side
			var finger1 := _attachment(finger_name + "_1", "Rig" + finger_name + "_1")
			_capsule(finger1, "FingerSegmentA", 0.010, 0.085, Vector3(0, -0.035, 0), skin_material)
			var finger2 := _attachment(finger_name + "_2", "Rig" + finger_name + "_2")
			_capsule(finger2, "FingerSegmentB", 0.0085, 0.070, Vector3(0, -0.028, 0), skin_material)
			var finger3 := _attachment(finger_name + "_3", "Rig" + finger_name + "_3")
			_capsule(finger3, "Fingertip", 0.007, 0.045, Vector3(0, -0.018, 0), skin_material)
		var thumb1 := _attachment("Thumb1_" + side, "RigThumb1_" + side)
		_capsule(thumb1, "ThumbBase", 0.012, 0.070, Vector3(0, -0.03, 0), skin_material)
		var thumb2 := _attachment("Thumb2_" + side, "RigThumb2_" + side)
		_capsule(thumb2, "ThumbMiddle", 0.010, 0.060, Vector3(0, -0.025, 0), skin_material)
		var thumb3 := _attachment("Thumb3_" + side, "RigThumb3_" + side)
		_capsule(thumb3, "ThumbTip", 0.008, 0.045, Vector3(0, -0.018, 0), skin_material)

func _build_legs() -> void:
	for side in ["L", "R"]:
		var thigh := _attachment("Thigh_" + side, "RigThigh_" + side)
		_capsule(thigh, "BlackTrouserThigh_" + side, 0.115, 0.48, Vector3(0, -0.21, 0), black_material)
		var calf := _attachment("Calf_" + side, "RigCalf_" + side)
		_capsule(calf, "BlackTrouserCalf_" + side, 0.080, 0.45, Vector3(0, -0.20, 0), black_material)
		var foot := _attachment("Foot_" + side, "RigFoot_" + side)
		_box(foot, "BlackShoe_" + side, Vector3(0.17, 0.13, 0.31), Vector3(0, -0.035, 0.075), shoe_material)
		_box(foot, "ShoeSole_" + side, Vector3(0.18, 0.035, 0.32), Vector3(0, -0.095, 0.075), detail_material)
