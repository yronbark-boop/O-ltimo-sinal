extends RefCounted
class_name ProceduralIKSolver

# Analytic two-bone IK. Returns a stable elbow/knee position between a root
# and target, using a pole vector to choose the bend plane.
static func solve_two_bone(
	root: Vector3,
	target: Vector3,
	pole: Vector3,
	upper_length: float,
	lower_length: float,
	minimum_reach_margin: float = 0.015
) -> Dictionary:
	var to_target := target - root
	var raw_distance := to_target.length()
	var direction := to_target.normalized() if raw_distance > 0.0001 else Vector3.DOWN
	var min_distance := absf(upper_length - lower_length) + minimum_reach_margin
	var max_distance := maxf(min_distance, upper_length + lower_length - minimum_reach_margin)
	var distance := clampf(raw_distance, min_distance, max_distance)

	# Project the pole direction onto the plane perpendicular to the reach axis.
	var bend_direction := pole - direction * pole.dot(direction)
	if bend_direction.length_squared() < 0.0001:
		var fallback_axis := Vector3.RIGHT if absf(direction.dot(Vector3.RIGHT)) < 0.92 else Vector3.FORWARD
		bend_direction = fallback_axis - direction * fallback_axis.dot(direction)
	bend_direction = bend_direction.normalized()

	# Law of cosines gives the distance along the reach axis and perpendicular
	# height of the intermediate joint.
	var along := (upper_length * upper_length - lower_length * lower_length + distance * distance) / (2.0 * distance)
	var height := sqrt(maxf(0.0, upper_length * upper_length - along * along))
	var joint_position := root + direction * along + bend_direction * height
	var clamped_target := root + direction * distance
	return {
		"joint": joint_position,
		"target": clamped_target,
		"direction": direction,
		"distance": distance,
		"was_clamped": not is_equal_approx(raw_distance, distance)
	}
