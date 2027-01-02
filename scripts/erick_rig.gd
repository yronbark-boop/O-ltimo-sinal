extends Node3D

signal stepped(strength: float)
## Erick: corpo humano contínuo (base MakeHuman, CC0) com esqueleto e animação
## procedural. Roupa totalmente preta e cabelo escuro desalinhado, um pouco comprido.
## O rosto é provisório: nenhuma referência facial foi fornecida.
## A frente do personagem é -Z.

const MODEL := "res://assets/models/erick.json"

const SHADER := """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying float jacket;
void vertex(){
	float y = UV.y;
	bool arm = UV2.y > 0.5 && UV2.y < 1.5;
	bool neck = y > 1.50 && abs(UV.x) < 0.065;
	jacket = float(UV2.y < 1.5 && y > 0.93 && (arm || (y < 1.545 && !neck)));
	float pants = float(!arm && y > 0.12 && y <= 0.93);
	VERTEX += NORMAL * (0.014 * jacket + 0.006 * pants);
}
void fragment(){
	float x = UV.x, y = UV.y, z = UV2.x;
	bool arm = UV2.y > 0.5 && UV2.y < 1.5;
	bool neck = y > 1.50 && abs(x) < 0.065;
	vec3 skin = vec3(0.50, 0.35, 0.27);
	vec3 leather = vec3(0.030, 0.028, 0.030);
	vec3 c = skin; float r = 0.62;
	if (UV2.y > 1.5) {
		float d = distance(vec2(abs(x), y), vec2(0.033, 1.677));
		c = d < 0.0065 ? vec3(0.03, 0.018, 0.012) : vec3(0.36, 0.32, 0.30); r = 0.25;
	}
	else if (arm) {
		if (y > 0.90) { c = leather; r = 0.40; if (y < 0.935) r = 0.75; }
	}
	else if (y > 1.545 || neck) {
		if (y > 1.75 || (z > -0.045 && y > 1.63) || (abs(x) > 0.062 && z > -0.085 && y > 1.70)) { c = vec3(0.016, 0.011, 0.009); r = 0.7; }
		if (z < -0.12 && abs(y - 1.699) < 0.0045 && abs(x) > 0.011 && abs(x) < 0.054) c = vec3(0.05, 0.03, 0.022);
		if (z < -0.14 && abs(y - 1.598) < 0.0055 && abs(x) < 0.022) c = vec3(0.34, 0.17, 0.15);
	}
	else if (y > 0.93) {
		c = leather; r = 0.40;
		float open_w = clamp((y - 1.08) * 0.17, 0.0, 0.065);
		if (z < 0.0 && abs(x) < open_w) { c = vec3(0.008, 0.008, 0.009); r = 0.95; }       // camisa
		else if (z < 0.0 && abs(x) < open_w + 0.024) { r = 0.28; c *= 1.9; }               // lapela
		if (z < 0.0 && abs(x) < 0.004 && y < 1.08) { c = vec3(0.20, 0.19, 0.18); r = 0.3; } // zíper
		if (y < 0.965) { r = 0.7; c *= 0.7; }                                            // barra
	}
	else if (y > 0.10) { c = vec3(0.012, 0.012, 0.015); r = 0.92; if (y > 0.90) { c = vec3(0.022); r = 0.4; } }
	else { c = vec3(0.007, 0.007, 0.008); r = 0.3; }
	ALBEDO = c; ROUGHNESS = r; SPECULAR = 0.4;
	// contorno frio discreto para a silhueta preta não sumir no escuro
	EMISSION = vec3(0.018, 0.022, 0.030) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}"""

var skeleton: Skeleton3D
var sit := 0.0          # 0 em pé, 1 sentado
var phase := 0.0
var _clock := 0.0
var _amp := 0.0
var _bone := {}
var _rest := {}

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MODEL))
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	var global_pos: Array[Vector3] = []
	for b in d.bones:
		var i := skeleton.get_bone_count()
		skeleton.add_bone(b.name)
		var p := Vector3(b.pos[0], b.pos[1], b.pos[2])
		global_pos.append(p)
		var parent := int(b.parent)
		var local := p
		if parent >= 0:
			skeleton.set_bone_parent(i, parent)
			local = p - global_pos[parent]
		skeleton.set_bone_rest(i, Transform3D(Basis(), local))
		skeleton.set_bone_pose_position(i, local)
		_bone[b.name] = i
		_rest[b.name] = p
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = _mesh(d)
	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	skeleton.add_child(mi)
	mi.skin = skeleton.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	_build_hair()
	_build_shoes()
	animate(0.0, Vector3.ZERO)

func _mesh(d: Dictionary) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in d.parts.size():
		var v := Vector3(d.verts[i * 3], d.verts[i * 3 + 1], d.verts[i * 3 + 2])
		verts.append(v)
		normals.append(Vector3(d.normals[i * 3], d.normals[i * 3 + 1], d.normals[i * 3 + 2]))
		uv.append(Vector2(v.x, v.y))
		var part := int(d.parts[i])
		uv2.append(Vector2(v.z, 2.0 if part == 7 else (1.0 if part == 2 or part == 3 else 0.0)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array(d.skin_bones)
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d.skin_weights)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(d.indices)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## Mechas afiladas presas ao osso da cabeça: cabelo desalinhado até a nuca.
func _build_hair() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0, 1.718, -0.058)
	var radius := Vector3(0.080, 0.096, 0.104)
	var count := 0
	while count < 1100:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.35, 1), rng.randf_range(-1, 1)).normalized()
		if dir.z < -0.35 and dir.y < 0.68:
			continue   # rosto livre
		count += 1
		var root := centre + dir * radius
		var length := rng.randf_range(0.07, 0.12) + (0.04 if dir.z > 0.2 else 0.0)
		var flow := Vector3(dir.x * 0.5 + rng.randf_range(-0.35, 0.35), -1.0, dir.z * 0.4 + rng.randf_range(-0.2, 0.3))
		if dir.z < -0.2:
			flow = Vector3(rng.randf_range(0.2, 0.9), -0.45, -0.25)   # franja jogada de lado
			length *= 0.75
		var mid := root + (dir * 0.55 + flow.normalized() * 0.45).normalized() * length * 0.5
		var tip := mid + flow.normalized() * length * 0.55
		# não atravessa o crânio
		for p in [mid, tip]:
			var q: Vector3 = (p - centre) / radius
			if q.length() < 1.06:
				var fixed := centre + q.normalized() * 1.06 * radius
				if p == mid:
					mid = fixed
				else:
					tip = fixed
		var side := flow.cross(dir).normalized() * rng.randf_range(0.008, 0.014)
		var shade := Color(0.020, 0.013, 0.010) * rng.randf_range(0.6, 1.6)
		for tri in [[root - side, root + side, mid + side * 0.6], [root - side, mid + side * 0.6, mid - side * 0.6], [mid - side * 0.6, mid + side * 0.6, tip]]:
			for v in tri:
				st.set_color(shade)
				st.set_normal(dir)
				st.add_vertex(v - _rest["head"])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.62
	var hair := MeshInstance3D.new()
	hair.name = "Hair"
	hair.mesh = st.commit()
	hair.material_override = mat
	var att := BoneAttachment3D.new()
	skeleton.add_child(att)
	att.bone_name = "head"
	att.add_child(hair)

## Sapatos pretos fechados (o corpo base é descalço).
func _build_shoes() -> void:
	for side in ["L", "R"]:
		var att := BoneAttachment3D.new()
		skeleton.add_child(att)
		att.bone_name = "foot_" + side
		var ankle: Vector3 = _rest["foot_" + side]
		var x := 0.012 * signf(ankle.x)
		_shoe_part(att, Vector3(x, -0.034, -0.062), Vector3(0.132, 0.100, 0.300), Color(0.014, 0.012, 0.012), 0.32)
		_shoe_part(att, Vector3(x, -0.068, -0.062), Vector3(0.138, 0.022, 0.295), Color(0.028, 0.026, 0.026), 0.85)
		_shoe_part(att, Vector3(0, 0.022, -0.004), Vector3(0.125, 0.115, 0.135), Color(0.014, 0.012, 0.012), 0.32)

func _shoe_part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rough: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 16
	sphere.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	mi.position = pos
	mi.scale = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mi.material_override = mat
	parent.add_child(mi)

func _rot(bone: String, basis: Basis) -> void:
	skeleton.set_bone_pose_rotation(_bone[bone], basis.get_rotation_quaternion())

static func _x(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)

## Cinemática inversa: leva o tornozelo até o alvo.
func _leg(side: String, hip: Vector3, target: Vector3, toe: float) -> void:
	var t: Vector3 = _rest["thigh_" + side]
	var s: Vector3 = _rest["shin_" + side]
	var f: Vector3 = _rest["foot_" + side]
	var a := t.distance_to(s)
	var b := s.distance_to(f)
	var hips_rest: Vector3 = _rest["hips"]
	var rel: Vector3 = target - (hip + t - hips_rest)
	var roll := atan2(rel.x, -rel.y)
	var down := Vector2(rel.x, rel.y).length()
	var fwd := -rel.z
	var r := clampf(Vector2(fwd, down).length(), absf(a - b) + 0.01, a + b - 0.002)
	var thigh := atan2(fwd, down) + acos(clampf((a * a + r * r - b * b) / (2.0 * a * r), -1.0, 1.0))
	var knee := -(PI - acos(clampf((a * a + b * b - r * r) / (2.0 * a * b), -1.0, 1.0)))
	_rot("thigh_" + side, Basis(Vector3.BACK, roll) * _x(thigh))
	_rot("shin_" + side, _x(knee))
	_rot("foot_" + side, _x(-(thigh + knee) + toe) * Basis(Vector3.BACK, -roll))

## `local_velocity`: velocidade no referencial do personagem (m/s).
func animate(dt: float, local_velocity: Vector3) -> void:
	if skeleton == null:
		return
	_clock += dt
	var speed := Vector2(local_velocity.x, local_velocity.z).length()
	var dir := Vector3(local_velocity.x, 0, local_velocity.z).normalized() if speed > 0.05 else Vector3.FORWARD
	var run := clampf((speed - 1.6) / 1.8, 0.0, 1.0)      # 0 caminhada, 1 corrida
	var moving := clampf(speed / 0.6, 0.0, 1.0)
	_amp = lerpf(_amp, moving, 1.0 - exp(-10.0 * dt))
	var cycle := lerpf(1.35, 2.3, run)                    # metros por ciclo
	var duty := lerpf(0.60, 0.38, run)                    # fração com o pé apoiado
	var before := phase
	phase = fmod(phase + speed * dt / cycle, 1.0)
	# um passo soa quando cada pé toca o chão (fase 0 e 0,5)
	if speed > 0.4 and int(before * 2.0) != int(phase * 2.0):
		stepped.emit(clampf(speed / 3.3, 0.0, 1.0))
	var breathe := sin(_clock * 1.7) * 0.004 * (1.0 - moving)
	var hips_rest: Vector3 = _rest["hips"]
	var hip := hips_rest + Vector3(0, -(0.018 + 0.05 * _amp) + breathe - cos(phase * TAU * 2.0) * lerpf(0.018, 0.035, run) * _amp, 0)
	var feet: Array[Vector3] = []
	var toes := [0.0, 0.0]
	var along := [0.0, 0.0]
	for i in 2:
		var side: String = "L" if i == 0 else "R"
		var base: Vector3 = _rest["foot_" + side]
		base.x *= lerpf(1.05, 0.75, _amp)
		var q := fmod(phase + 0.5 * i, 1.0)
		var h := 0.0
		if q < duty:
			along[i] = cycle * duty * (0.5 - q / duty)
		else:
			var u := (q - duty) / (1.0 - duty)
			along[i] = cycle * duty * (-0.5 + smoothstep(0.0, 1.0, u))
			h = sin(PI * u) * lerpf(0.11, 0.28, run)
			toes[i] = -sin(PI * u) * 0.45
		feet.append(base + dir * along[i] * moving + Vector3(0, h * moving, 0))
	if sit > 0.0:
		hip = hip.lerp(hips_rest, sit)
		for i in 2:
			var side: String = "L" if i == 0 else "R"
			var base: Vector3 = _rest["foot_" + side]
			feet[i] = feet[i].lerp(base + Vector3(0, 0.36, -0.40), sit)
	skeleton.set_bone_pose_position(_bone["hips"], hip)
	var twist := sin(phase * TAU) * 0.09 * _amp
	_rot("hips", Basis(Vector3.UP, twist))
	_rot("spine", _x(-lerpf(0.03, 0.09, run) * _amp - 0.06 * sit))
	_rot("chest", Basis(Vector3.UP, -twist * 1.8) * _x(-lerpf(0.02, 0.10, run) * _amp + breathe * 3.0))
	_rot("neck", _x(0.04 * _amp))
	_rot("head", _x(0.06 * _amp + sin(_clock * 0.6) * 0.02 * (1.0 - moving)) * Basis(Vector3.UP, sin(_clock * 0.35) * 0.08 * (1.0 - moving)))
	_leg("L", hip, feet[0], toes[0])
	_leg("R", hip, feet[1], toes[1])
	for i in 2:
		var side: String = "L" if i == 0 else "R"
		var out := -1.0 if i == 0 else 1.0
		var swing: float = -along[i] * lerpf(0.75, 1.0, run) * _amp + 0.35 * sit
		_rot("upperarm_" + side, Basis(Vector3.BACK, out * (0.07 + 0.04 * _amp)) * _x(swing))
		_rot("forearm_" + side, _x(0.16 + lerpf(0.18, 1.1, run) * _amp + 0.4 * sit))
