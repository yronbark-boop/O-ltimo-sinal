extends Skeleton3D

# Anatomical bone hierarchy for the procedural Erick placeholder.
# This creates a real Godot Skeleton3D, but does not pretend that the
# existing primitive meshes are skinned to it.
func _ready() -> void:
	_build_hierarchy()

func _build_hierarchy() -> void:
	var bones: Array = [
		["Root", "", Vector3(0, 0, 0)],
		["Pelvis", "Root", Vector3(0, 0.82, 0)],
		["Spine", "Pelvis", Vector3(0, 0.20, 0)],
		["Spine1", "Spine", Vector3(0, 0.22, 0)],
		["Chest", "Spine1", Vector3(0, 0.22, 0)],
		["Neck", "Chest", Vector3(0, 0.20, 0)],
		["Head", "Neck", Vector3(0, 0.17, 0)],
		["Clavicle_L", "Chest", Vector3(-0.16, 0.12, 0)],
		["UpperArm_L", "Clavicle_L", Vector3(-0.13, 0.00, 0)],
		["Forearm_L", "UpperArm_L", Vector3(0, -0.39, 0)],
		["Hand_L", "Forearm_L", Vector3(0, -0.32, 0)],
		["Clavicle_R", "Chest", Vector3(0.16, 0.12, 0)],
		["UpperArm_R", "Clavicle_R", Vector3(0.13, 0.00, 0)],
		["Forearm_R", "UpperArm_R", Vector3(0, -0.39, 0)],
		["Hand_R", "Forearm_R", Vector3(0, -0.32, 0)],
		["Thumb1_L", "Hand_L", Vector3(-0.052, -0.055, 0.02)],
		["Thumb2_L", "Thumb1_L", Vector3(0, -0.06, 0)],
		["Thumb3_L", "Thumb2_L", Vector3(0, -0.045, 0)],
		["Thumb1_R", "Hand_R", Vector3(-0.052, -0.055, 0.02)],
		["Thumb2_R", "Thumb1_R", Vector3(0, -0.06, 0)],
		["Thumb3_R", "Thumb2_R", Vector3(0, -0.045, 0)]
	]
	var finger_names := ["Index", "Middle", "Ring", "Little"]
	var finger_x := [-0.038, -0.013, 0.013, 0.037]
	for side in ["L", "R"]:
		var hand_name := "Hand_" + side
		for i in range(finger_names.size()):
			var base_name: String = finger_names[i] + "_" + side
			bones.append([base_name + "_1", hand_name, Vector3(finger_x[i], -0.11, 0.006)])
			bones.append([base_name + "_2", base_name + "_1", Vector3(0, -0.075, 0)])
			bones.append([base_name + "_3", base_name + "_2", Vector3(0, -0.045, 0)])
	bones.append(["Thigh_L", "Pelvis", Vector3(-0.135, -0.04, 0)])
	bones.append(["Calf_L", "Thigh_L", Vector3(0, -0.43, 0)])
	bones.append(["Foot_L", "Calf_L", Vector3(0, -0.43, 0)])
	bones.append(["Toe_L", "Foot_L", Vector3(0, -0.02, 0.15)])
	bones.append(["Thigh_R", "Pelvis", Vector3(0.135, -0.04, 0)])
	bones.append(["Calf_R", "Thigh_R", Vector3(0, -0.43, 0)])
	bones.append(["Foot_R", "Calf_R", Vector3(0, -0.43, 0)])
	bones.append(["Toe_R", "Foot_R", Vector3(0, -0.02, 0.15)])

	var indices: Dictionary = {}
	for bone in bones:
		var bone_name: String = bone[0]
		var index := get_bone_count()
		add_bone(bone_name)
		indices[bone_name] = index
	for bone in bones:
		var index: int = indices[bone[0]]
		var parent_name: String = bone[1]
		if not parent_name.is_empty():
			set_bone_parent(index, int(indices[parent_name]))
		set_bone_rest(index, Transform3D(Basis.IDENTITY, bone[2]))
