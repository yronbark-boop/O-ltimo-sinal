extends CanvasLayer
## Abertura cinematográfica: o sonho de Erick com Helena e o despertar.
## Tudo segue um único relógio (`t`), então pular ou testar é determinístico.

const RIG = preload("res://scripts/character_rig.gd")
const DREAM := Vector3(0, -40, 0)
const WAKE_AT := 41.5          # início do despertar
const END_AT := WAKE_AT + 20.0
const STAND := Vector3(-4.2, 0.02, -2.0)
const BED := Vector3(-6.5, 0.865, -1.98)
const HEAD_ON_PILLOW := Vector3(-6.5, 0.97, -3.62)

## [instante, clipe, quem fala, legenda]
const LINES := [
	[17.0, "helena_01", "HELENA", "Erick..."],
	[22.2, "helena_02", "HELENA", "Você consegue me ouvir?"],
	[26.0, "erick_01", "ERICK", "Helena? Onde você está?"],
	[30.6, "helena_03", "HELENA", "Não deixe o sinal desaparecer."],
]

var t := 0.0
var player: CharacterBody3D
var main: Node
var camera: Camera3D
var subtitle: Label
var title: Label
var fade: ColorRect
var skip_button: Button
var dream: Node3D
var helena: Node3D
var ghost: Node3D                # Erick dentro do sonho
var mirrors := {}                # reflexo na água de cada personagem
var door_light: OmniLight3D
var door_glow: StandardMaterial3D
var water: ShaderMaterial
var music: AudioStreamPlayer
var voice: AudioStreamPlayer
var fx: AudioStreamPlayer
var _mouth := {}
var _speaker: Node3D
var _clip := ""
var _subtitle_until := 0.0
var _done := {}
var _dream_env: Environment
var _house_env: Environment
var _world: WorldEnvironment
var _sun: DirectionalLight3D
var _ready_to_run := false

func _ready() -> void:
	layer = 20
	_build_ui()
	music = _audio(-7.0)
	voice = _audio(1.0)
	fx = _audio(-4.0)
	var file := FileAccess.get_file_as_string("res://audio/dialogue/mouth.json")
	if not file.is_empty():
		_mouth = JSON.parse_string(file)

func _audio(volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = volume
	add_child(p)
	return p

func _play(target: AudioStreamPlayer, path: String) -> void:
	if ResourceLoader.exists(path):
		target.stream = load(path)
		target.play()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 0.895
		bar.anchor_bottom = 0.105 if top else 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
	title = _label(root, 40, Color(0.80, 0.76, 0.66))
	title.anchor_top = 0.4
	title.anchor_bottom = 0.6
	subtitle = _label(root, 26, Color(0.95, 0.94, 0.90))
	subtitle.anchor_top = 0.74
	subtitle.anchor_bottom = 0.89
	skip_button = Button.new()
	skip_button.text = "PULAR  ››"
	skip_button.flat = true
	skip_button.anchor_left = 1.0
	skip_button.anchor_right = 1.0
	skip_button.offset_left = -190
	skip_button.offset_right = -20
	skip_button.offset_top = 10
	skip_button.offset_bottom = 66
	skip_button.add_theme_font_size_override("font_size", 20)
	skip_button.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65, 0.85))
	skip_button.pressed.connect(finish)
	root.add_child(skip_button)

func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.offset_left = 90
	l.offset_right = -90
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func play(player_ref: CharacterBody3D) -> void:
	player = player_ref
	main = get_tree().current_scene
	player.set_physics_process(false)
	player.set_process(false)
	player.visible = false
	for child in main.get_children():
		if child is WorldEnvironment:
			_world = child
		elif child is DirectionalLight3D:
			_sun = child
	_house_env = _world.environment
	_build_dream()
	_world.environment = _dream_env
	_sun.visible = false
	camera = Camera3D.new()
	camera.near = 0.05
	main.add_child(camera)
	camera.current = true
	_play(music, "res://audio/music/dream.ogg")
	_ready_to_run = true
	_process(0.0)

# ---------------------------------------------------------------- cenário do sonho

func _material(color: Color, rough := 0.7, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

## Peça do cenário com o seu reflexo espelhado sob a água.
func _prop(mesh: Mesh, pos: Vector3, material: Material, rot := Vector3.ZERO) -> void:
	for mirrored in [false, true]:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = material
		mi.position = pos
		mi.rotation = rot
		if mirrored:
			mi.position.y = -pos.y
			mi.rotation.x = -rot.x
			mi.rotation.z = -rot.z
		dream.add_child(mi)
		if main.light_mode:
			break

func _cylinder(bottom: float, top: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = height
	c.radial_segments = 9
	c.rings = 1
	return c

func _cube(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _build_dream() -> void:
	_dream_env = Environment.new()
	_dream_env.background_mode = Environment.BG_COLOR
	_dream_env.background_color = Color(0.020, 0.032, 0.055)
	_dream_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_dream_env.ambient_light_color = Color(0.20, 0.27, 0.42)
	_dream_env.ambient_light_energy = 0.55
	_dream_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_dream_env.glow_enabled = not main.light_mode
	_dream_env.glow_intensity = 0.9
	_dream_env.glow_bloom = 0.12
	_dream_env.fog_enabled = true
	_dream_env.fog_light_color = Color(0.035, 0.055, 0.095)
	_dream_env.fog_density = 0.045

	dream = Node3D.new()
	dream.position = DREAM
	main.add_child(dream)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11

	var wood := _material(Color(0.055, 0.045, 0.040), 0.85)
	var iron := _material(Color(0.020, 0.024, 0.030), 0.5)
	# porta solitária na água, com luz do outro lado
	for x in [-0.75, 0.75]:
		_prop(_cube(Vector3(0.16, 2.6, 0.2)), Vector3(x, 1.3, 0), wood)
	_prop(_cube(Vector3(1.66, 0.16, 0.2)), Vector3(0, 2.68, 0), wood)
	door_glow = _material(Color(0.24, 0.38, 0.62), 1.0, 1.15)
	_prop(_cube(Vector3(1.34, 2.55, 0.02)), Vector3(0, 1.28, -0.05), door_glow)
	_prop(_cube(Vector3(0.9, 2.55, 0.07)), Vector3(-1.08, 1.28, 0.30), wood, Vector3(0, deg_to_rad(52), 0))
	door_light = OmniLight3D.new()
	door_light.position = Vector3(0, 1.9, 0.35)
	door_light.light_color = Color(0.45, 0.65, 1.0)
	door_light.omni_range = 7.0
	door_light.light_energy = 1.8
	door_light.shadow_enabled = true
	dream.add_child(door_light)

	# postes com lampiões marcando o caminho
	var lamp := _material(Color(1.0, 0.62, 0.26), 1.0, 2.4)
	for i in 4:
		for side in [-1.0, 1.0]:
			var at := Vector3(side * (2.1 + rng.randf() * 0.4), 0, 1.6 + i * 2.7 + rng.randf() * 0.5)
			var tilt := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
			_prop(_cylinder(0.06, 0.045, 1.7), at + Vector3(0, 0.85, 0), iron, tilt)
			_prop(_cube(Vector3(0.12, 0.17, 0.12)), at + Vector3(0, 1.76, 0), lamp, tilt)
			if (i + int(side > 0)) % 2 == 0:
				var glow := OmniLight3D.new()
				glow.position = at + Vector3(0, 1.7, 0)
				glow.light_color = Color(1.0, 0.62, 0.30)
				glow.omni_range = 3.2
				glow.light_energy = 0.9
				dream.add_child(glow)

	# árvores secas ao redor
	var bark := _material(Color(0.012, 0.014, 0.020), 1.0)
	for i in 34:
		var angle := rng.randf_range(0.0, TAU)
		var at := Vector3(sin(angle), 0, cos(angle)) * rng.randf_range(9.0, 22.0) + Vector3(0, 0, 3)
		if absf(at.x) < 4.5 and at.z > -2.0 and at.z < 15.0:
			continue
		var height := rng.randf_range(3.0, 6.5)
		_prop(_cylinder(height * 0.035, 0.02, height), at + Vector3(0, height / 2, 0), bark)
		for b in 5:
			var length := rng.randf_range(0.6, 1.8)
			var lean := rng.randf_range(0.6, 1.2) * (1.0 if b % 2 == 0 else -1.0)
			var base := at + Vector3(0, height * rng.randf_range(0.4, 0.92), 0)
			var tip := Vector3(-sin(lean), cos(lean), 0)
			_prop(_cylinder(0.035, 0.008, length), base + tip * length / 2, bark, Vector3(0, 0, lean))

	# antena de rádio distante, com luz vermelha pulsando: o "sinal"
	var red := _material(Color(1.0, 0.12, 0.08), 1.0, 4.0)
	var mast := Vector3(-6.0, 0, -19.0)
	for x in [-0.7, 0.7]:
		_prop(_cylinder(0.09, 0.05, 13.0), mast + Vector3(x * 0.5, 6.5, 0), iron, Vector3(0, 0, x * 0.07))
	for i in 8:
		_prop(_cube(Vector3(1.4 - i * 0.14, 0.06, 0.06)), mast + Vector3(0, 1.2 + i * 1.5, 0), iron)
	var beacon := SphereMesh.new()
	beacon.radius = 0.18
	beacon.height = 0.36
	_prop(beacon, mast + Vector3(0, 13.2, 0), red)

	# água rasa com ondulações e anéis nos passos
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform sampler2D ripple : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec2 walker = vec2(0.0, 20.0);
uniform float walking = 0.0;
varying vec2 at;
void vertex(){ at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment(){
	vec3 a = texture(ripple, at * 0.16 + vec2(TIME * 0.012, TIME * 0.008)).rgb;
	vec3 b = texture(ripple, at * 0.37 - vec2(TIME * 0.019, TIME * 0.006)).rgb;
	vec3 n = (a + b) * 0.5;
	float d = distance(at, walker);
	float ring = sin(d * 26.0 - TIME * 7.0) * exp(-d * 2.2) * walking;
	n.xy += normalize(at - walker + vec2(0.001)) * ring * 0.22;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.55;
	ALBEDO = vec3(0.006, 0.012, 0.022);
	ROUGHNESS = 0.06;
	METALLIC = 0.35;
	ALPHA = mix(0.62, 0.94, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.6));
}"""
	water = ShaderMaterial.new()
	water.shader = shader
	var noise := FastNoiseLite.new()
	noise.frequency = 0.025
	var image := noise.get_seamless_image(256, 256)
	image.bump_map_to_normal_map(5.0)
	image.generate_mipmaps()
	water.set_shader_parameter("ripple", ImageTexture.create_from_image(image))
	var plane := PlaneMesh.new()
	plane.size = Vector2(70, 70)
	var surface := MeshInstance3D.new()
	surface.mesh = plane
	surface.material_override = water
	dream.add_child(surface)

	# poeira luminosa no ar
	var dust := CPUParticles3D.new()
	var mote := QuadMesh.new()
	mote.size = Vector2(0.022, 0.022)
	var mote_material := _material(Color(0.6, 0.72, 0.95, 0.55), 1.0)
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote.material = mote_material
	dust.mesh = mote
	dust.amount = 220
	dust.lifetime = 12.0
	dust.preprocess = 12.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(5, 1.6, 8)
	dust.position = Vector3(0, 1.8, 5)
	dust.gravity = Vector3(0, 0.012, 0)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.09
	dream.add_child(dust)

	helena = _actor("helena", Vector3(0, 0, 1.4), 0.0)
	ghost = _actor("erick", Vector3(0, 0, 9.5), 0.0)

func _actor(model: String, pos: Vector3, yaw: float) -> Node3D:
	var pair: Array[Node3D] = []
	var copies := [false] if main.light_mode else [false, true]   # modo leve: sem reflexo
	for mirrored in copies:
		var rig: Node3D = RIG.new()
		rig.model = model
		rig.position = pos
		rig.rotation.y = yaw
		if mirrored:
			rig.scale = Vector3(1, -1, 1)
		dream.add_child(rig)
		pair.append(rig)
	mirrors[pair[0]] = pair[-1]
	return pair[0]

## Move um personagem do sonho (e o reflexo) e atualiza a animação.
func _act(actor: Node3D, delta: float, pos: Vector3, yaw: float, speed := 0.0) -> void:
	var copies := [actor] if mirrors[actor] == actor else [actor, mirrors[actor]]
	for rig in copies:
		rig.position = pos
		rig.rotation.y = yaw
		rig.animate(delta, Vector3(0, 0, -speed))
	var reflection: Node3D = mirrors[actor]
	reflection.pose = actor.pose
	reflection.talk = actor.talk
	reflection.sad = actor.sad

# ---------------------------------------------------------------- roteiro

static func _ease(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

## Interpola uma lista [[instante, valor], ...].
static func _key(x: float, keys: Array) -> Variant:
	if x <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if x < keys[i][0]:
			return lerp(keys[i - 1][1], keys[i][1], smoothstep(keys[i - 1][0], keys[i][0], x))
	return keys[-1][1]

## Plano de câmera: de `a` para `b` entre os instantes `from` e `to`.
func _shot(x: float, from: float, to: float, a: Vector3, la: Vector3, b: Vector3, lb: Vector3, fov: float) -> void:
	var k := smoothstep(0.0, 1.0, clampf((x - from) / (to - from), 0.0, 1.0))
	# leve tremor de câmera na mão
	var shake := Vector3(sin(t * 1.9) * 0.006, sin(t * 2.6) * 0.005, 0)
	camera.fov = fov
	camera.look_at_from_position(a.lerp(b, k) + shake, la.lerp(lb, k))

func _once(id: String, at: float) -> bool:
	if t >= at and not _done.has(id):
		_done[id] = true
		return true
	return false

func _process(delta: float) -> void:
	if not _ready_to_run:
		return
	t += minf(delta, 0.1)
	if t >= END_AT:
		finish()
		return
	skip_button.visible = t > 1.5
	for line in LINES:
		if _once(line[1], line[0]):
			_speaker = ghost if line[2] == "ERICK" else helena
			_clip = line[1]
			subtitle.text = line[2] + "\n" + line[3]
			_subtitle_until = t + 3.4
			_play(voice, "res://audio/dialogue/%s.ogg" % line[1])
	if t > _subtitle_until:
		subtitle.text = ""
	if t < WAKE_AT:
		_process_dream(delta)
	else:
		_process_wake(delta, t - WAKE_AT)

func _mouth_value() -> float:
	if not voice.playing or not _mouth.has(_clip):
		return 0.0
	var env: Array = _mouth[_clip]
	var i := int(voice.get_playback_position() * 30.0)
	return float(env[i]) * 0.75 if i < env.size() else 0.0

func _process_dream(delta: float) -> void:
	var d := DREAM
	title.text = "O ÚLTIMO SINAL" if t > 0.4 and t < 3.4 else ""
	title.modulate.a = _key(t, [[0.4, 0.0], [1.4, 1.0], [2.6, 1.0], [3.4, 0.0]])
	fade.color = Color(0, 0, 0, _key(t, [[3.0, 1.0], [5.5, 0.0], [39.8, 0.0], [40.6, 1.0]]))

	var erick_z: float = _key(t, [[8.0, 9.5], [16.5, 4.3]])
	var step_speed: float = (erick_z - _key(t + 0.1, [[8.0, 9.5], [16.5, 4.3]])) / 0.1
	ghost.sad = _key(t, [[24.0, 0.0], [26.0, 0.9]])
	ghost.talk = _mouth_value() if _speaker == ghost else 0.0
	ghost.pose = {"head": Vector3(_key(t, [[9.0, -0.12], [17.0, 0.0]]), 0, 0),
		"upperarm_R": Vector3(_key(t, [[36.2, 0.0], [37.8, 1.35]]), 0, 0),
		"forearm_R": Vector3(_key(t, [[36.2, 0.0], [37.8, 0.25]]), 0, 0)}
	_act(ghost, delta, Vector3(0, 0, erick_z), 0.0, step_speed)
	water.set_shader_parameter("walker", Vector2(d.x, d.z + erick_z))
	water.set_shader_parameter("walking", clampf(step_speed, 0.0, 1.0))

	var turn: float = _key(t, [[20.2, 0.0], [22.0, PI]])
	var back: float = _key(t, [[35.5, 1.4], [40.0, 0.15]])
	helena.talk = _mouth_value() if _speaker == helena else 0.0
	helena.sad = _key(t, [[28.0, 0.1], [31.0, 1.0]])
	helena.pose = {"head": Vector3(_key(t, [[20.0, -0.18], [22.5, 0.0], [28.0, 0.0], [31.0, -0.1]]),
		_key(t, [[19.2, 0.0], [20.6, 0.55], [22.0, 0.0]]), 0)}
	_act(helena, delta, Vector3(0, 0, back), turn, 0.3 if t > 35.5 and t < 40.0 else 0.0)

	# a luz da porta respira e, no fim, falha como um sinal de rádio
	var flicker := 1.0 + sin(t * 2.3) * 0.07
	if t > 35.0:
		flicker = 2.2 if fmod(t * 7.3, 1.0) > 0.45 or sin(t * 31.0) > 0.6 else 0.15
	door_light.light_energy = 1.8 * flicker
	door_glow.emission_energy_multiplier = 1.15 * flicker
	if _once("signal", 35.0):
		_play(fx, "res://audio/fx/signal.ogg")
	if _once("hit", 39.8):
		_play(fx, "res://audio/fx/hit.ogg")

	var head_h := d + Vector3(0, 1.55, 1.4)
	var head_e := d + Vector3(0, 1.69, 4.3)
	if t < 9.0:
		_shot(t, 3.0, 9.0, d + Vector3(4.2, 0.30, 13.0), d + Vector3(0, 1.4, 0), d + Vector3(1.4, 0.75, 11.0), d + Vector3(0, 1.3, 0), 52)
	elif t < 16.5:
		var follow := d + Vector3(0, 0, erick_z)
		_shot(t, 9.0, 16.5, follow + Vector3(0.75, 1.75, 2.4), d + Vector3(0, 1.4, 1.0), follow + Vector3(0.55, 1.80, 1.5), d + Vector3(0, 1.4, 1.0), 50)
	elif t < 20.0:
		_shot(t, 16.5, 20.0, d + Vector3(-3.6, 0.9, 4.9), d + Vector3(0, 1.2, 2.4), d + Vector3(-2.8, 1.1, 3.9), d + Vector3(0, 1.3, 2.0), 46)
	elif t < 25.0:
		_shot(t, 20.0, 25.0, d + Vector3(0.85, 1.55, 3.7), head_h + Vector3(0, -0.12, 0), d + Vector3(0.45, 1.58, 2.9), head_h, 40)
	elif t < 29.5:
		_shot(t, 25.0, 29.5, d + Vector3(-0.38, 1.70, 3.35), head_e, d + Vector3(-0.22, 1.70, 3.55), head_e, 36)
	elif t < 35.0:
		_shot(t, 29.5, 35.0, d + Vector3(0.34, 1.57, 2.45), head_h, d + Vector3(0.18, 1.57, 2.12), head_h, 36)
	else:
		_shot(t, 35.0, 40.5, d + Vector3(2.6, 1.9, 8.2), d + Vector3(0, 1.3, 1.6), d + Vector3(0.7, 1.55, 5.6), d + Vector3(0, 1.4, 0.6), 46)

func _enter_house() -> void:
	dream.queue_free()
	mirrors.clear()
	_world.environment = _house_env
	_sun.visible = true
	_speaker = null
	player.global_position = STAND
	player.face(Vector3(1, 0, 0))
	player.yaw = deg_to_rad(90.0)
	player.pitch = deg_to_rad(-22.0)
	player.snap_camera()
	player.visible = true
	player.character_visual.top_level = true

func _process_wake(delta: float, w: float) -> void:
	if _once("house", WAKE_AT):
		_enter_house()
		_play(music, "res://audio/music/wake.ogg")
	if _once("gasp", WAKE_AT + 1.9):
		_play(fx, "res://audio/fx/gasp.ogg")
	if _once("year", WAKE_AT + 15.2):
		subtitle.text = "Um ano se passou desde o desaparecimento de Helena."
		_subtitle_until = t + 4.6
	title.text = ""
	fade.color = Color(0, 0, 0, _key(w, [[0.3, 1.0], [2.2, 0.0]]))
	music.volume_db = _key(w, [[16.0, -7.0], [20.0, -40.0]])

	var rig: Node3D = player.character_visual
	# deitado -> apoiado -> sentado na beirada -> em pé
	var lying := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0)
	var facing := Basis(Vector3.UP, -PI / 2.0)
	var seated := Vector3(-4.80, -0.16, -2.0)
	var basis: Basis
	var origin: Vector3
	if w < 12.8:
		var k := _ease(9.6, 12.8, w)
		basis = lying.slerp(facing, k)
		origin = BED.lerp(seated, k) + Vector3(0, sin(PI * k) * 0.22, 0)
	else:
		basis = facing
		origin = seated.lerp(STAND, _ease(15.4, 17.4, w))
	rig.global_transform = Transform3D(basis, origin)
	rig.sit = _key(w, [[9.8, 0.0], [12.4, 1.0], [15.4, 1.0], [17.4, 0.0]])
	rig.eyes_closed = _key(w, [[2.4, 1.0], [2.8, 0.35], [3.1, 1.0], [3.7, 0.15], [4.1, 0.75], [4.8, 0.0], [13.0, 0.0], [13.5, 1.0], [14.3, 1.0], [14.8, 0.0]])
	rig.sad = _key(w, [[3.0, 0.0], [5.0, 0.8], [15.0, 0.6], [18.0, 0.2]])
	rig.talk = _key(w, [[1.8, 0.0], [2.1, 0.35], [2.7, 0.0]])
	# cabeça procura onde está; mão no rosto; cotovelos nos joelhos
	var head_x: float = _key(w, [[12.6, 0.0], [13.5, -0.45], [14.4, -0.45], [15.2, 0.0]])
	var head_y: float = _key(w, [[5.0, 0.0], [6.0, 0.6], [6.9, 0.6], [7.8, -0.25], [8.6, 0.0], [17.5, 0.0], [18.2, 0.45], [19.0, 0.0]])
	var hand: float = _key(w, [[7.2, 0.0], [8.4, 1.0], [9.4, 1.0], [10.2, 0.0]])
	var slump: float = _key(w, [[12.6, 0.0], [13.6, 1.0], [14.4, 1.0], [15.4, 0.0]])
	var push: float = _key(w, [[9.4, 0.0], [10.4, 1.0], [12.0, 0.0]])
	var rest: float = slump * (1.0 - hand)
	rig.pose = {
		"head": Vector3(head_x, head_y, 0),
		"chest": Vector3(-0.32 * slump, 0, 0),
		"upperarm_R": Vector3(1.15 * hand + 0.45 * rest - 0.5 * push, 0, -0.45 * hand - 0.10 * rest),
		"forearm_R": Vector3(2.3 * hand + 0.75 * rest, 0, -0.30 * hand - 0.45 * rest),
		"upperarm_L": Vector3(0.45 * slump - 0.5 * push, 0, 0.10 * slump),
		"forearm_L": Vector3(0.75 * slump + 0.3 * push, 0, 0.45 * slump),
	}
	rig.animate(delta, Vector3.ZERO)

	var head := HEAD_ON_PILLOW
	if w < 5.2:
		_shot(w, 0.0, 5.2, head + Vector3(0.75, 1.15, 0.95), head, head + Vector3(0.28, 0.62, 0.45), head, 38)
	elif w < 10.2:
		_shot(w, 5.2, 10.2, Vector3(-4.35, 1.85, -2.9), Vector3(-6.5, 0.95, -3.2), Vector3(-4.6, 1.70, -2.2), Vector3(-6.2, 0.95, -2.9), 46)
	elif w < 15.2:
		_shot(w, 10.2, 15.2, Vector3(-3.0, 1.45, -0.9), Vector3(-4.9, 1.05, -2.1), Vector3(-3.25, 1.30, -1.4), Vector3(-4.8, 1.12, -2.0), 46)
	else:
		# a câmera desliza do enquadramento de cena até a câmera do jogo
		camera.look_at_from_position(Vector3(-2.7, 1.3, -0.8), Vector3(-4.4, 1.1, -2.0))
		var from := camera.global_transform
		var k := _ease(16.6, 19.6, w)
		camera.global_transform = from.interpolate_with(player.camera.global_transform, k)
		camera.fov = lerpf(44.0, player.camera.fov, k)

## Encerra (no fim ou ao tocar em PULAR) e devolve o controle.
func finish() -> void:
	if not _ready_to_run:
		return
	_ready_to_run = false
	if _world.environment == _dream_env:
		_enter_house()
	var rig: Node3D = player.character_visual
	rig.top_level = false
	rig.transform = Transform3D.IDENTITY
	rig.sit = 0.0
	rig.pose = {}
	rig.eyes_closed = 0.0
	rig.talk = 0.0
	rig.sad = 0.0
	player.set_process(true)
	player.set_physics_process(true)
	player.camera.current = true
	camera.queue_free()
	main.finish_opening()
	queue_free()
