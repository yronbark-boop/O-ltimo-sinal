extends RefCounted
## Acabamento do apartamento: roupa de cama, sombras de contato, feixes de luz,
## poeira e objetos do dia a dia.

## Edredom com dobras, caindo pelas laterais do colchão.
static func duvet(material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 1.5
	var nx := 40
	var nz := 30
	var point := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / nz
		var x := lerpf(-1.52, 1.52, u)
		var z := lerpf(-2.42, -0.58, v)
		var over := maxf(absf(x) - 1.33, 0.0)
		var tail := maxf(z + 0.70, 0.0)
		var y := 0.765 + noise.get_noise_2d(x, z * 1.6) * 0.030 + noise.get_noise_2d(x * 4.0, z * 4.0) * 0.009
		y += 0.035 * exp(-pow((z + 2.36) * 9.0, 2.0))       # dobra de cima
		y -= over * 1.9 + tail * 2.4
		return Vector3(-6.1 + signf(x) * minf(absf(x), 1.33 + over * 0.35), y, z)
	st.set_smooth_group(0)
	for j in nz:
		for i in nx:
			var a: Vector3 = point.call(i, j)
			var b: Vector3 = point.call(i + 1, j)
			var c: Vector3 = point.call(i, j + 1)
			var d: Vector3 = point.call(i + 1, j + 1)
			for v in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	return mi

static func _gradient(colors: PackedColorArray, offsets: PackedFloat32Array, radial: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = colors
	g.offsets = offsets
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	if radial:
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
	else:
		t.fill_from = Vector2(0.5, 0.0)
		t.fill_to = Vector2(0.5, 1.0)
	return t

## Sombras suaves de contato sob os móveis (a GL Compatibility não tem SSAO).
static func contact_shadows(parent: Node3D) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _gradient(PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.0)]),
		PackedFloat32Array([0.0, 0.55, 1.0]), true)
	for spot in [[-6.1, -2.4, 4.0, 4.8], [-8.0, -4.0, 1.4, 1.4], [-4.05, -4.7, 2.2, 2.9], [5.3, 1.1, 4.4, 2.2],
			[4.8, 3.25, 3.2, 1.9], [2.5, -2.0, 2.9, 2.0], [4.7, -5.6, 7.4, 2.0], [7.7, -4.45, 1.8, 1.7],
			[5.2, 5.9, 4.2, 1.3], [-8.0, 1.55, 1.5, 1.2], [-8.4, 3.4, 1.3, 1.7], [1.55, -0.9, 1.2, 1.2],
			[3.45, -0.9, 1.2, 1.2], [1.0, 5.95, 2.4, 1.0], [8.65, -0.6, 1.0, 2.8]]:
		var quad := PlaneMesh.new()
		quad.size = Vector2(spot[2], spot[3])
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = material
		mi.position = Vector3(spot[0], 0.058, spot[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

## Luz entrando pelas janelas: lâminas aditivas, quase de graça no celular.
static func light_shafts(parent: Node3D) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = _gradient(PackedColorArray([Color(0.35, 0.48, 0.72, 0.15), Color(0.35, 0.48, 0.72, 0.0)]),
		PackedFloat32Array([0.0, 1.0]), false)
	# [janela (x0, x1), altura, z da parede, sentido para dentro]
	for w in [[-7.4, -4.8, 2.6, -6.8, 1.0], [3.8, 6.6, 2.7, 6.8, -1.0]]:
		for i in 3:
			var x0: float = lerpf(w[0], w[1], i / 3.0) + 0.08
			var x1: float = lerpf(w[0], w[1], (i + 1) / 3.0) - 0.08
			var top: float = w[2] - i * 0.06
			var z: float = w[3]
			var reach: float = z + w[4] * 2.7
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var corners := [[Vector3(x0, top, z), Vector2(0, 0)], [Vector3(x1, top, z), Vector2(1, 0)],
				[Vector3(x0 + 0.5, 0.08, reach), Vector2(0, 1)], [Vector3(x1 + 0.5, 0.08, reach), Vector2(1, 1)]]
			for k in [0, 1, 2, 1, 3, 2]:
				st.set_uv(corners[k][1])
				st.add_vertex(corners[k][0])
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)

static func dust(parent: Node3D) -> void:
	var mote := QuadMesh.new()
	mote.size = Vector2(0.008, 0.008)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_color = Color(0.85, 0.82, 0.72, 0.35)
	mote.material = material
	for at in [Vector3(-6.0, 1.5, -4.0), Vector3(4.6, 1.6, 3.8), Vector3(1.0, 1.7, -1.0)]:
		var p := CPUParticles3D.new()
		p.name = "Dust"
		p.mesh = mote
		p.amount = 70
		p.lifetime = 10.0
		p.preprocess = 10.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(1.8, 1.1, 1.8)
		p.position = at
		p.gravity = Vector3(0, -0.004, 0)
		p.spread = 180.0
		p.initial_velocity_min = 0.01
		p.initial_velocity_max = 0.05
		parent.add_child(p)
