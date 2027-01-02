extends Node3D
## Personagem humano (base MakeHuman, CC0) com esqueleto, expressões faciais,
## cabelo em fitas com balanço e animação procedural. A frente é -Z.
## Os rostos são provisórios: nenhuma referência facial foi fornecida.

signal stepped(strength: float)

const HAIR := """shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 tint : source_color;
uniform vec2 sway;
float hash(float n){ return fract(sin(n * 91.3) * 43758.5); }
void vertex(){
	float w = UV.y * UV.y;
	VERTEX.x += (sin(TIME * 1.3 + UV.x * 2.0) * 0.004 + sway.x) * w;
	VERTEX.z += (cos(TIME * 1.1 + UV.x * 1.7) * 0.003 + sway.y) * w;
}
void fragment(){
	float card = floor(UV.x);
	float strand = floor(fract(UV.x) * 11.0);
	float h = hash(strand + card * 13.0);
	float end = 0.55 + 0.45 * h;
	float across = abs(fract(fract(UV.x) * 11.0) - 0.5);
	float a = step(UV.y, end) * step(across, 0.48 - 0.3 * UV.y / end);
	a = max(a, step(UV.y, 0.22));
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = tint * (0.65 + 0.9 * h) * mix(0.75, 1.15, smoothstep(0.0, 0.5, UV.y));
	ROUGHNESS = 0.62;
	SPECULAR = 0.08;
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = n;
}"""

const GARMENT := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color;
uniform float rough = 0.5;
uniform float grain_scale = 14.0;
uniform float grain_depth = 0.6;
uniform bool open_front = false;
void fragment(){
	vec3 c = base; float r = rough; float depth = grain_depth;
	float x = UV.x, y = UV.y, z = UV2.x;
	if (open_front && z < 0.0) {
		float w = clamp((y - 1.06) * 0.16, 0.0, 0.075);
		if (y > 1.06 && abs(x) < w) { c = vec3(0.014, 0.014, 0.017); r = 0.95; depth = 0.25; }   // camisa
		else if (y > 1.06 && abs(x) < w + 0.032) { r = 0.26; c = c * 2.6 + vec3(0.012); }                          // lapela
		else if (abs(x) < 0.006 && y <= 1.06) { c = vec3(0.16, 0.15, 0.14); r = 0.3; }            // zíper
		if (y < 0.975) { c *= 0.65; r = 0.72; }                                                   // barra
		if (abs(abs(x) - 0.115 - (y - 1.0) * 0.1) < 0.003 && y < 1.30) c *= 0.4;                  // costura
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = 0.45;
	NORMAL_MAP = texture(grain, vec2(x + z, y) * grain_scale).rgb;
	NORMAL_MAP_DEPTH = depth;
	// contorno frio discreto: a roupa preta não some no escuro
	EMISSION = vec3(0.020, 0.025, 0.036) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}"""

const EYES := """shader_type spatial;
uniform vec2 centre;
void fragment(){
	float d = distance(vec2(abs(UV.x), UV.y), centre);
	vec3 c = vec3(0.55, 0.50, 0.47);
	c = mix(vec3(0.16, 0.085, 0.04), c, smoothstep(0.0058, 0.0068, d));
	c = mix(vec3(0.01), c, smoothstep(0.0022, 0.0030, d));
	ALBEDO = c;
	ROUGHNESS = 0.08;
}"""

var model := "erick"
var skeleton: Skeleton3D
var sit := 0.0          # 0 em pé, 1 sentado
var phase := 0.0
var pose := {}          # osso -> Vector3 (ângulos extras das cutscenes)
var eyes_closed := 0.0
var talk := 0.0
var sad := 0.0
var auto_animate := false   # para personagens que não são o jogador
var _clock := 0.0
var _amp := 0.0
var _bone := {}
var _rest := {}
var _faces: Array[MeshInstance3D] = []
var _hair: ShaderMaterial
var _blink_at := 2.0
static var _grain := {}

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/%s.json" % model))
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
	var skin := skeleton.create_skin_from_rest_transforms()
	var eye := Vector2(d.eye[0], d.eye[1])
	for s in d.surfaces:
		var mi := MeshInstance3D.new()
		mi.name = s.name
		mi.mesh = _mesh(s)
		mi.material_override = _material(s.name, eye)
		skeleton.add_child(mi)
		mi.skin = skin
		mi.skeleton = NodePath("..")
		if s.has("shapes"):
			_faces.append(mi)
	_build_hair(d.hair)
	animate(0.0, Vector3.ZERO)

static func _vectors(flat: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(flat.size() / 3)
	for i in out.size():
		out[i] = Vector3(flat[i * 3], flat[i * 3 + 1], flat[i * 3 + 2])
	return out

func _mesh(s: Dictionary) -> ArrayMesh:
	var verts := _vectors(s.verts)
	var normals := _vectors(s.normals)
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for v in verts:
		uv.append(Vector2(v.x, v.y))   # posição de repouso, usada pelos shaders
		uv2.append(Vector2(v.z, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	if s.has("colors"):
		var colors := PackedColorArray()
		for c in _vectors(s.colors):
			colors.append(Color(c.x, c.y, c.z))
		arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array(s.bones)
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(s.weights)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(s.indices)
	var mesh := ArrayMesh.new()
	var shapes: Array = []
	if s.has("shapes"):
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for key in ["blink", "mouth", "sad"]:
			mesh.add_blend_shape(key)
			var delta := _vectors(s.shapes[key])
			var moved := verts.duplicate()
			for i in moved.size():
				moved[i] += delta[i]
			var shape := []
			shape.resize(Mesh.ARRAY_MAX)
			shape[Mesh.ARRAY_VERTEX] = moved
			shape[Mesh.ARRAY_NORMAL] = normals
			shapes.append(shape.slice(0, 3))
	for shape in shapes:
		shape.resize(Mesh.ARRAY_MAX)
		shape.resize(3)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	return mesh

static func _noise_normal(frequency: float) -> ImageTexture:
	if not _grain.has(frequency):
		var noise := FastNoiseLite.new()
		noise.frequency = frequency
		noise.fractal_octaves = 3
		var image := noise.get_seamless_image(128, 128)
		image.bump_map_to_normal_map(3.0)
		image.generate_mipmaps()
		_grain[frequency] = ImageTexture.create_from_image(image)
	return _grain[frequency]

static func _shader(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var m := ShaderMaterial.new()
	m.shader = shader
	return m

func _garment(color: Color, rough: float, frequency: float, scale_: float, depth: float, open_front := false) -> ShaderMaterial:
	var m := _shader(GARMENT)
	m.set_shader_parameter("base", color)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("grain", _noise_normal(frequency))
	m.set_shader_parameter("grain_scale", scale_)
	m.set_shader_parameter("grain_depth", depth)
	m.set_shader_parameter("open_front", open_front)
	return m

static func _flat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _material(kind: String, eye: Vector2) -> Material:
	match kind:
		"skin":
			var m := _flat(Color.WHITE, 0.52)
			m.cull_mode = BaseMaterial3D.CULL_BACK
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.metallic_specular = 0.32
			m.rim_enabled = true
			m.rim = 0.12
			m.rim_tint = 0.6
			return m
		"brows":
			var m := _flat(Color.WHITE, 0.7)
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			return m
		"eyes":
			var m := _shader(EYES)
			m.set_shader_parameter("centre", eye)
			return m
		"teeth": return _flat(Color(0.62, 0.58, 0.50), 0.3)
		"mouth": return _flat(Color(0.25, 0.08, 0.08), 0.4)
		"lashes": return _flat(Color(0.03, 0.02, 0.02), 0.8)
		"scalp":
			var m := _flat(Color(0.022, 0.015, 0.012) if model == "erick" else Color(0.04, 0.022, 0.014), 1.0)
			m.metallic_specular = 0.0
			return m
		"jacket": return _garment(Color(0.055, 0.050, 0.050), 0.40, 0.09, 9.0, 0.7, true)
		"collar": return _garment(Color(0.075, 0.068, 0.068), 0.36, 0.09, 9.0, 0.7)
		"pants": return _garment(Color(0.042, 0.043, 0.050), 0.88, 0.22, 11.0, 0.5)
		"shoes": return _garment(Color(0.035, 0.030, 0.028), 0.30, 0.07, 10.0, 0.35)
		"dress", "skirt": return _garment(Color(0.36, 0.40, 0.47), 0.80, 0.18, 7.0, 0.35)
	return _flat(Color(0.1, 0.1, 0.1), 0.6)

func _build_hair(h: Dictionary) -> void:
	var verts := _vectors(h.verts)
	var uv := PackedVector2Array()
	for i in verts.size():
		uv.append(Vector2(h.uv[i * 2], h.uv[i * 2 + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = _vectors(h.normals)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(h.indices)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_hair = _shader(HAIR)
	_hair.set_shader_parameter("tint", Color(h.color[0], h.color[1], h.color[2]) * 2.2)
	var hair := MeshInstance3D.new()
	hair.name = "Hair"
	hair.mesh = mesh
	hair.material_override = _hair
	var att := BoneAttachment3D.new()
	skeleton.add_child(att)
	att.bone_name = "head"
	att.add_child(hair)

func _process(delta: float) -> void:
	if auto_animate:
		animate(delta, Vector3.ZERO)
	_blink_at -= delta
	if _blink_at < -0.14:
		_blink_at = randf_range(2.0, 5.0)
	var blink := 0.0
	if _blink_at < 0.0:
		blink = sin(PI * -_blink_at / 0.14)
	for mi in _faces:
		mi.set_blend_shape_value(0, clampf(maxf(eyes_closed, blink), 0.0, 1.0))
		mi.set_blend_shape_value(1, clampf(talk, 0.0, 1.0))
		mi.set_blend_shape_value(2, clampf(sad, 0.0, 1.0))

func _rot(bone: String, basis: Basis) -> void:
	if pose.has(bone):
		basis = basis * Basis.from_euler(pose[bone])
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
	_rot("neck", _x(0.04 * _amp - 0.06))
	_rot("head", _x(0.06 * _amp + sin(_clock * 0.6) * 0.02 * (1.0 - moving)) * Basis(Vector3.UP, sin(_clock * 0.35) * 0.08 * (1.0 - moving)))
	if _hair:
		var push := Vector2(0.0, clampf(speed * 0.006, 0.0, 0.022))
		_hair.set_shader_parameter("sway", push)
	_leg("L", hip, feet[0], toes[0])
	_leg("R", hip, feet[1], toes[1])
	for i in 2:
		var side: String = "L" if i == 0 else "R"
		var out := -1.0 if i == 0 else 1.0
		var swing: float = -along[i] * lerpf(0.75, 1.0, run) * _amp + 0.35 * sit
		_rot("upperarm_" + side, Basis(Vector3.BACK, out * (0.07 + 0.04 * _amp)) * _x(swing))
		_rot("forearm_" + side, _x(0.16 + lerpf(0.18, 1.1, run) * _amp + 0.4 * sit))
