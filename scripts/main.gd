extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CONTROLS_SCRIPT = preload("res://scripts/mobile_controls.gd")
const SAVE = preload("res://scripts/save_game.gd")
const DECOR = preload("res://scripts/decor.gd")
const SOUND_SCRIPT = preload("res://scripts/sound.gd")
const KEY_POSITION := Vector3(-7.75, 1.02, -3.68)   # sobre o criado-mudo
const DOOR_POSITION := Vector3(0, 0, -6.85)

var player: CharacterBody3D
var prompt_label: Label
var status_label: Label
var key_found := false
var near_key := false
var near_door := false
var door_open := false
var key_area: Area3D
var door_pivot: Node3D
var playing := false
var light_mode := false
var sound: Node
var controls: CanvasLayer
var hud: CanvasLayer
var pause_panel: Control
var _autosave := 0.0
var _materials := {}

func _ready() -> void:
	_build_environment()
	_build_player()
	_build_interface()
	_build_interactables()
	_merge_static_meshes()
	_load_settings()
	sound = SOUND_SCRIPT.new()
	add_child(sound)
	player.character_visual.stepped.connect(sound.footstep)
	_set_playing(false)
	_start_title_menu()

func _build_environment() -> void:
	# Apartment layout: bedroom on the left, living room on the right,
	# kitchen at the back and a compact bathroom beside the bedroom.
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	# Cinematic city grade: cool overcast exterior, warm practical lights indoors.
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.16, 0.20)
	sky_material.sky_horizon_color = Color(0.30, 0.32, 0.32)
	sky_material.ground_bottom_color = Color(0.055, 0.065, 0.075)
	sky_material.ground_horizon_color = Color(0.22, 0.24, 0.25)
	sky_material.energy_multiplier = 0.72
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.53, 0.58)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Depth haze softens the distant city layers while keeping the apartment clear.
	env.fog_enabled = true
	env.fog_light_color = Color(0.34, 0.39, 0.43)
	env.fog_density = 0.006
	env.fog_sun_scatter = 0.08
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 72.0
	env.fog_depth_curve = 1.25
	# Subtle glow and a restrained, desaturated thriller color grade.
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_strength = 0.78
	env.glow_bloom = 0.06
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 0.84
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color(1.0, 0.86, 0.70)
	sun.light_energy = 0.32
	sun.directional_shadow_max_distance = 35.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_max_distance = 48.0
	sun.shadow_opacity = 0.82
	add_child(sun)

	# Main shell: 18 x 14 metres, including a closed ceiling.
	_box("ApartmentCeiling", Vector3(0, 3.42, 0), Vector3(18, 0.24, 14), Color(0.24, 0.23, 0.21))
	_box("Floor", Vector3(0, -0.16, 0), Vector3(18, 0.32, 14), Color(0.30, 0.27, 0.23))
	var back := Color(0.36, 0.40, 0.37)
	var front := Color(0.34, 0.38, 0.36)
	# parede dos fundos: janela do quarto e vão exato da porta de saída
	_wall(-9.0, -7.6, -7.0, 0.0, 3.3, back)
	_wall(-7.6, -4.6, -7.0, 0.0, 1.175, back)
	_wall(-7.6, -4.6, -7.0, 2.725, 3.3, back)
	_wall(-4.6, -0.85, -7.0, 0.0, 3.3, back)
	_wall(-0.85, 0.85, -7.0, 2.8, 3.3, back)
	_wall(0.85, 9.0, -7.0, 0.0, 3.3, back)
	_blocker(Vector3(-6.1, 1.95, -7.0), Vector3(3.0, 1.55, 0.25))
	# parede da frente: janela da sala
	_wall(-9.0, 3.6, 7.0, 0.0, 3.3, front)
	_wall(3.6, 6.8, 7.0, 0.0, 1.2, front)
	_wall(3.6, 6.8, 7.0, 2.8, 3.3, front)
	_wall(6.8, 9.0, 7.0, 0.0, 3.3, front)
	_blocker(Vector3(5.2, 2.0, 7.0), Vector3(3.2, 1.6, 0.25))
	_box("LeftWall", Vector3(-9, 1.65, 0), Vector3(0.25, 3.3, 14), Color(0.29, 0.30, 0.31))
	_box("RightWall", Vector3(9, 1.65, 0), Vector3(0.25, 3.3, 14), Color(0.29, 0.30, 0.31))
	_box("FrontWallLeft", Vector3(-5.3, 1.65, 7), Vector3(7.4, 3.3, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightLower", Vector3(2.6, 0.5875, 7), Vector3(2.0, 1.175, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightUpper", Vector3(2.6, 3.0125, 7), Vector3(2.0, 0.575, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightFarLower", Vector3(7.9, 0.5875, 7), Vector3(2.2, 1.175, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightFarUpper", Vector3(7.9, 3.0125, 7), Vector3(2.2, 0.575, 0.25), Color(0.29, 0.30, 0.31))

	# Bedroom partition, with a wide opening toward the living room.
	_box("BedroomPartitionBack", Vector3(-2.0, 1.55, -4.6), Vector3(0.18, 3.1, 4.8), Color(0.50, 0.43, 0.34))
	_box("BedroomPartitionFront", Vector3(-2.0, 1.55, 4.8), Vector3(0.18, 3.1, 4.4), Color(0.50, 0.43, 0.34))
	_box("BedroomDoorHeader", Vector3(-2.0, 2.75, 0.2), Vector3(0.18, 0.7, 2.0), Color(0.50, 0.43, 0.34))

	# Fully enclosed bathroom. Its only entrance is the opening in the front wall.
	# The missing left wall in the previous blockout made the bathroom spill into the bedroom.
	_box("BathroomBack", Vector3(-6.8, 1.5, 1.0), Vector3(4.2, 3.0, 0.18), Color(0.62, 0.62, 0.58))
	_box("BathroomSideRight", Vector3(-4.7, 1.5, 3.0), Vector3(0.18, 3.0, 4.0), Color(0.62, 0.62, 0.58))
	_box("BathroomSideLeft", Vector3(-8.9, 1.5, 3.0), Vector3(0.18, 3.0, 4.0), Color(0.62, 0.62, 0.58))
	_box("BathroomFrontLeft", Vector3(-8.15, 1.5, 5.0), Vector3(1.5, 3.0, 0.18), Color(0.62, 0.62, 0.58))
	_box("BathroomFrontRight", Vector3(-5.45, 1.5, 5.0), Vector3(1.5, 3.0, 0.18), Color(0.62, 0.62, 0.58))

	# Bedroom: bed, headboard, pillows, nightstands and wardrobe.
	_box("BedroomRug", Vector3(-5.7, 0.025, -2.3), Vector3(5.0, 0.05, 5.4), Color(0.34, 0.29, 0.26))
	_box("BedBase", Vector3(-6.1, 0.34, -2.4), Vector3(2.8, 0.48, 3.6), Color(0.16, 0.13, 0.12))
	_box("Mattress", Vector3(-6.1, 0.63, -2.4), Vector3(2.72, 0.20, 3.5), Color(0.52, 0.50, 0.47))
	_box("Headboard", Vector3(-6.1, 1.05, -4.18), Vector3(2.9, 1.0, 0.18), Color(0.22, 0.17, 0.14))
	_box("PillowLeft", Vector3(-6.85, 0.80, -3.75), Vector3(1.0, 0.18, 0.62), Color(0.60, 0.58, 0.54))
	_box("PillowRight", Vector3(-5.35, 0.80, -3.75), Vector3(1.0, 0.18, 0.62), Color(0.60, 0.58, 0.54))
	_box("Nightstand", Vector3(-8.0, 0.48, -4.0), Vector3(0.8, 0.9, 0.8), Color(0.24, 0.18, 0.14))
	_box("NightstandTop", Vector3(-8.0, 0.95, -4.0), Vector3(0.86, 0.08, 0.86), Color(0.34, 0.25, 0.18))
	# Wardrobe moved away from the bedroom doorway to leave a clear walking lane.
	_box("Wardrobe", Vector3(-4.05, 1.25, -4.7), Vector3(1.4, 2.5, 2.0), Color(0.20, 0.16, 0.13))
	_box("WardrobeHandleA", Vector3(-4.78, 1.25, -3.9), Vector3(0.04, 0.42, 0.05), Color(0.72, 0.61, 0.39))
	_box("WardrobeHandleB", Vector3(-4.78, 1.25, -4.5), Vector3(0.04, 0.42, 0.05), Color(0.72, 0.61, 0.39))

	# Living room: rug, sofa, cushions, coffee table and TV unit.
	_box("LivingRug", Vector3(3.7, 0.025, 2.2), Vector3(6.2, 0.05, 5.0), Color(0.38, 0.34, 0.29))
	_box("SofaBase", Vector3(5.3, 0.48, 1.2), Vector3(3.2, 0.72, 1.25), Color(0.20, 0.23, 0.25))
	_box("SofaBack", Vector3(5.3, 1.05, 0.62), Vector3(3.2, 1.0, 0.28), Color(0.17, 0.20, 0.22))
	_box("SofaArmLeft", Vector3(3.72, 0.78, 1.2), Vector3(0.28, 0.72, 1.25), Color(0.17, 0.20, 0.22))
	_box("SofaArmRight", Vector3(6.88, 0.78, 1.2), Vector3(0.28, 0.72, 1.25), Color(0.17, 0.20, 0.22))
	_box("SofaCushionA", Vector3(4.55, 0.88, 1.08), Vector3(0.9, 0.18, 0.9), Color(0.48, 0.39, 0.31))
	_box("SofaCushionB", Vector3(5.65, 0.88, 1.08), Vector3(0.9, 0.18, 0.9), Color(0.36, 0.39, 0.40))
	_box("CoffeeTableTop", Vector3(4.8, 0.55, 3.25), Vector3(2.4, 0.14, 1.2), Color(0.25, 0.18, 0.13))
	_box("CoffeeTableLegA", Vector3(3.85, 0.27, 2.85), Vector3(0.12, 0.55, 0.12), Color(0.12, 0.10, 0.09))
	_box("CoffeeTableLegB", Vector3(5.75, 0.27, 2.85), Vector3(0.12, 0.55, 0.12), Color(0.12, 0.10, 0.09))
	_box("CoffeeTableLegC", Vector3(3.85, 0.27, 3.65), Vector3(0.12, 0.55, 0.12), Color(0.12, 0.10, 0.09))
	_box("CoffeeTableLegD", Vector3(5.75, 0.27, 3.65), Vector3(0.12, 0.55, 0.12), Color(0.12, 0.10, 0.09))
	_box("TVStand", Vector3(5.2, 0.48, 5.9), Vector3(3.2, 0.9, 0.55), Color(0.20, 0.16, 0.13))
	_box("Television", Vector3(5.2, 1.45, 5.88), Vector3(2.5, 1.45, 0.12), Color(0.025, 0.03, 0.035))

	# Kitchen at the rear-right, with cabinets, worktop, sink and fridge.
	_box("KitchenLowerCabinets", Vector3(4.7, 0.48, -5.8), Vector3(5.8, 0.95, 1.0), Color(0.25, 0.20, 0.16))
	_box("KitchenCountertop", Vector3(4.7, 1.02, -5.8), Vector3(5.95, 0.14, 1.08), Color(0.55, 0.53, 0.48))
	_box("KitchenUpperCabinets", Vector3(4.7, 2.35, -6.65), Vector3(5.8, 1.25, 0.45), Color(0.22, 0.18, 0.15))
	_box("Fridge", Vector3(7.7, 1.25, -4.45), Vector3(1.1, 2.5, 1.0), Color(0.62, 0.64, 0.65))
	_box("FridgeHandle", Vector3(7.2, 1.3, -3.92), Vector3(0.05, 0.65, 0.06), Color(0.24, 0.25, 0.26))
	_box("DiningTable", Vector3(2.5, 0.78, -2.0), Vector3(2.1, 0.14, 1.2), Color(0.30, 0.22, 0.16))
	_box("DiningLegA", Vector3(1.65, 0.39, -2.4), Vector3(0.12, 0.78, 0.12), Color(0.16, 0.12, 0.09))
	_box("DiningLegB", Vector3(3.35, 0.39, -2.4), Vector3(0.12, 0.78, 0.12), Color(0.16, 0.12, 0.09))
	_box("DiningLegC", Vector3(1.65, 0.39, -1.6), Vector3(0.12, 0.78, 0.12), Color(0.16, 0.12, 0.09))
	_box("DiningLegD", Vector3(3.35, 0.39, -1.6), Vector3(0.12, 0.78, 0.12), Color(0.16, 0.12, 0.09))

	# Bathroom fixtures.
	_box("BathroomFloor", Vector3(-6.8, 0.025, 3.0), Vector3(4.0, 0.05, 3.8), Color(0.48, 0.49, 0.47))
	_box("BathroomVanity", Vector3(-8.0, 0.48, 1.55), Vector3(1.0, 0.95, 0.65), Color(0.76, 0.75, 0.69))
	_box("BathroomSink", Vector3(-8.0, 1.0, 1.55), Vector3(1.05, 0.12, 0.7), Color(0.88, 0.87, 0.81))
	_box("BathroomMirror", Vector3(-8.0, 1.85, 1.12), Vector3(1.1, 1.2, 0.06), Color(0.35, 0.43, 0.46))
	_box("ShowerBase", Vector3(-5.8, 0.12, 4.0), Vector3(1.7, 0.18, 1.5), Color(0.75, 0.75, 0.70))
	_box("ToiletBase", Vector3(-8.4, 0.35, 3.4), Vector3(0.7, 0.7, 1.0), Color(0.82, 0.81, 0.76))

	# Window frames and dark glass panels.
	_box("BedroomWindowFrameTop", Vector3(-6.1, 2.72, -6.82), Vector3(3.0, 0.10, 0.12), Color(0.16, 0.17, 0.18))
	_box("BedroomWindowFrameBottom", Vector3(-6.1, 1.18, -6.82), Vector3(3.0, 0.10, 0.12), Color(0.16, 0.17, 0.18))
	_box("BedroomWindowFrameLeft", Vector3(-7.55, 1.95, -6.82), Vector3(0.10, 1.55, 0.12), Color(0.16, 0.17, 0.18))
	_box("BedroomWindowFrameRight", Vector3(-4.65, 1.95, -6.82), Vector3(0.10, 1.55, 0.12), Color(0.16, 0.17, 0.18))
	_box("BedroomWindowGlass", Vector3(-6.1, 1.95, -6.88), Vector3(2.75, 1.3, 0.04), Color(0.12, 0.19, 0.24, 0.28))
	_box("LivingWindowFrameTop", Vector3(5.2, 2.78, 6.82), Vector3(3.2, 0.10, 0.12), Color(0.16, 0.17, 0.18))
	_box("LivingWindowFrameBottom", Vector3(5.2, 1.22, 6.82), Vector3(3.2, 0.10, 0.12), Color(0.16, 0.17, 0.18))
	_box("LivingWindowFrameLeft", Vector3(3.65, 2.0, 6.82), Vector3(0.10, 1.65, 0.12), Color(0.16, 0.17, 0.18))
	_box("LivingWindowFrameRight", Vector3(6.75, 2.0, 6.82), Vector3(0.10, 1.65, 0.12), Color(0.16, 0.17, 0.18))
	_box("LivingWindowGlass", Vector3(5.2, 2.0, 6.88), Vector3(2.95, 1.4, 0.04), Color(0.12, 0.19, 0.24, 0.28))

	# Warm practical lights to give the apartment a lived-in atmosphere.
	_add_room_light(Vector3(-5.8, 2.85, -1.8), Color(1.0, 0.78, 0.55), 1.25, 7.0)
	_add_room_light(Vector3(4.8, 2.85, 2.0), Color(1.0, 0.83, 0.66), 1.35, 8.0)
	_add_room_light(Vector3(4.5, 2.75, -5.0), Color(1.0, 0.82, 0.62), 0.9, 5.5)
	_add_room_light(Vector3(-6.8, 2.65, 3.0), Color(0.72, 0.82, 1.0), 0.65, 4.0)

	_build_visual_details()
	_build_presentation_details()
	_build_cinematic_set_dressing()
	_build_exterior_view()
	_build_decor()
	_blocker(Vector3(1.0, 0.48, 5.95), Vector3(1.6, 0.96, 0.46))      # aparador
	for chair_x in [1.55, 3.45]:
		_blocker(Vector3(chair_x, 0.55, -0.9), Vector3(0.72, 1.1, 0.72))
	_blocker(Vector3(-5.0, 1.45, 4.0), Vector3(0.08, 2.6, 1.5))       # vidro do box
	_blocker(Vector3(7.75, 1.2, 2.55), Vector3(0.3, 2.4, 0.3))        # luminária

	# Safe exterior landing and short walkway beyond the exit door.
	# This prevents the player from stepping into empty space after leaving.
	_box("ExitLanding", Vector3(0, -0.18, -10.8), Vector3(8.0, 0.36, 7.6), Color(0.24, 0.25, 0.25))
	_box("ExitWalkway", Vector3(0, -0.20, -15.0), Vector3(4.5, 0.4, 3.0), Color(0.30, 0.30, 0.29))
	_box("LandingLeftRail", Vector3(-4.0, 0.55, -10.8), Vector3(0.18, 1.1, 7.6), Color(0.20, 0.21, 0.22))
	_box("LandingRightRail", Vector3(4.0, 0.55, -10.8), Vector3(0.18, 1.1, 7.6), Color(0.20, 0.21, 0.22))
	_box("LandingEndWall", Vector3(0, 1.0, -14.6), Vector3(8.0, 2.0, 0.18), Color(0.25, 0.26, 0.27))

func _wall(x0: float, x1: float, z: float, y0: float, y1: float, color: Color) -> void:
	_box("Wall", Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, z), Vector3(x1 - x0, y1 - y0, 0.25), color)

## Colisão invisível (vidros, móveis feitos só de peças visuais).
func _blocker(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func _add_room_light(pos: Vector3, tint: Color, energy: float, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = range_value
	# sombras só nas luzes principais: cada sombra extra custa caro no celular
	light.shadow_enabled = energy >= 1.0
	add_child(light)

var _surface_texture_cache: Dictionary = {}

func _surface_texture(kind: String, channel: String) -> Texture2D:
	var key := "%s_%s" % [kind, channel]
	if not _surface_texture_cache.has(key):
		var image: Image = (load("res://assets/textures/%s.png" % key) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		_surface_texture_cache[key] = ImageTexture.create_from_image(image)
	return _surface_texture_cache[key]

func _make_surface_material(node_name: String, color: Color) -> StandardMaterial3D:
	var material := _new_surface_material(node_name, color)
	var signature := str([color, material.metallic, material.roughness, material.transparency,
		material.emission_enabled, material.emission_energy_multiplier, material.normal_scale, material.albedo_texture.get_rid()])
	if not _materials.has(signature):
		_materials[signature] = material
	return _materials[signature]

func _new_surface_material(node_name: String, color: Color) -> StandardMaterial3D:
	# Small, generated surface maps add grain and subtle material variation
	# without downloading assets or adding a heavy texture pack to the mobile build.
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.02
	material.roughness = 0.72
	var key := node_name.to_lower()
	var texture_kind := "plaster"
	if "metal" in key or "handle" in key or "rail" in key or "pull" in key or "brass" in key:
		material.metallic = 0.72
		material.roughness = 0.28
		texture_kind = "stone"
	elif "windowglass" in key:
		material.metallic = 0.08
		material.roughness = 0.12
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = color.a
		texture_kind = "stone"
	elif "glass" in key or "mirror" in key or "screen" in key or "television" in key:
		material.metallic = 0.16
		material.roughness = 0.16
		texture_kind = "stone"
	elif "partition" in key or "header" in key or "wall" in key or "ceiling" in key:
		material.roughness = 0.9
	elif "bathroom" in key and ("back" in key or "side" in key or "front" in key or "floor" in key):
		material.roughness = 0.35
		texture_kind = "tile"
	elif "fabric" in key or "sofa" in key or "pillow" in key or "mattress" in key or "curtain" in key or "rug" in key or "towel" in key:
		material.metallic = 0.0
		material.roughness = 0.94
		texture_kind = "fabric"
	elif "wood" in key or "wardrobe" in key or "cabinet" in key or "table" in key or "shelf" in key or "bed" in key or "drawer" in key:
		material.metallic = 0.0
		material.roughness = 0.58
		texture_kind = "wood"
	elif "floor" in key:
		material.metallic = 0.0
		material.roughness = 0.5
		texture_kind = "floor"
	# Emissive surfaces create readable practical light sources in the city and apartment.
	# Keep the output restrained for mobile GL Compatibility rendering.
	if "citywindow" in key:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.85 if color.r > 0.35 else 0.22
		material.roughness = 0.42
	elif "tvscreen" in key or "television" in key:
		material.emission_enabled = true
		material.emission = Color(0.08, 0.13, 0.18)
		material.emission_energy_multiplier = 0.28
	elif "indicator" in key:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.65
	material.albedo_texture = _surface_texture(texture_kind, "albedo")
	# Per-pixel roughness variation breaks up the uniform plastic sheen of flat primitives.
	material.roughness_texture = _surface_texture(texture_kind, "rough")
	material.roughness = minf(1.0, material.roughness * 1.25)
	material.normal_enabled = true
	material.normal_texture = _surface_texture(texture_kind, "normal")
	material.normal_scale = 0.8
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 3.0
	var repeat: float = {"floor": 0.55, "wood": 0.9, "plaster": 0.6, "fabric": 2.2, "stone": 1.5, "tile": 1.1}[texture_kind]
	material.uv1_scale = Vector3.ONE * repeat
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	return material

func _box(node_name: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _make_surface_material(node_name, color)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Erick"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(-4.2, 0.1, -2.0)
	add_child(player)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileControls"
	layer.set_script(CONTROLS_SCRIPT)
	add_child(layer)

	controls = layer
	layer.pause_requested.connect(_show_pause)

	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "O ÚLTIMO SINAL"
	title.add_theme_font_size_override("font_size", 19)
	column.add_child(title)
	status_label = Label.new()
	status_label.text = "Explore o apartamento."
	column.add_child(status_label)
	prompt_label = Label.new()
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -250
	prompt_label.offset_top = -90
	prompt_label.offset_right = 250
	prompt_label.offset_bottom = -55
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 22)
	hud.add_child(prompt_label)

func _panel_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.05, 0.86)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _build_interactables() -> void:
	key_area = Area3D.new()
	key_area.name = "Keys"
	key_area.position = KEY_POSITION
	key_area.scale = Vector3.ONE * 0.5
	var key_mat := StandardMaterial3D.new()
	key_mat.albedo_color = Color(0.82, 0.66, 0.25)
	key_mat.metallic = 0.82
	key_mat.roughness = 0.24
	var key_ring := MeshInstance3D.new()
	key_ring.name = "KeyRing"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.075
	ring_mesh.outer_radius = 0.115
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 10
	key_ring.mesh = ring_mesh
	key_ring.position = Vector3(-0.16, 0.0, 0.0)
	key_ring.material_override = key_mat
	key_area.add_child(key_ring)
	var key_shaft := MeshInstance3D.new()
	key_shaft.name = "KeyShaft"
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.42, 0.055, 0.055)
	key_shaft.mesh = shaft_mesh
	key_shaft.position = Vector3(0.12, 0.0, 0.0)
	key_shaft.material_override = key_mat
	key_area.add_child(key_shaft)
	for tooth_index in range(2):
		var tooth := MeshInstance3D.new()
		tooth.name = "KeyTooth_%d" % tooth_index
		var tooth_mesh := BoxMesh.new()
		tooth_mesh.size = Vector3(0.055, 0.11, 0.055)
		tooth.mesh = tooth_mesh
		tooth.position = Vector3(0.22 + float(tooth_index) * 0.12, -0.065, 0.0)
		tooth.material_override = key_mat
		key_area.add_child(tooth)
	var key_collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.0
	key_collision.shape = sphere
	key_area.add_child(key_collision)
	key_area.body_entered.connect(_on_key_entered)
	key_area.body_exited.connect(_on_key_exited)
	add_child(key_area)

	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-0.85, 0, -7.0)
	add_child(door_pivot)
	var door := _box("ExitDoor", Vector3.ZERO, Vector3(1.7, 2.8, 0.16), Color(0.16, 0.13, 0.11))
	door.reparent(door_pivot, false)
	door.position = Vector3(0.85, 1.4, 0)

func _on_key_entered(body: Node3D) -> void:
	if body == player:
		near_key = true

func _on_key_exited(body: Node3D) -> void:
	if body == player:
		near_key = false

func _process(delta: float) -> void:
	if not playing:
		return
	near_door = player.global_position.distance_to(DOOR_POSITION) < 1.7
	if door_open:
		status_label.text = "A saída está aberta."
	elif key_found:
		status_label.text = "Chaves encontradas. Vá até a porta."
	else:
		status_label.text = "Encontre as chaves no quarto."
	var prompt := ""
	if near_key and not key_found:
		prompt = "Toque em INTERAGIR para pegar as chaves"
	elif near_door and not door_open:
		prompt = "Toque em INTERAGIR para abrir a porta" if key_found else "A porta está trancada. Preciso das chaves."
	prompt_label.text = prompt
	controls.can_interact = (near_key and not key_found) or (near_door and key_found and not door_open)
	_autosave += delta
	if _autosave > 5.0 and player.is_on_floor():
		save_progress()

func try_interact() -> void:
	if not playing:
		return
	if near_key and not key_found:
		_take_key()
		sound.play("keys")
		save_progress()
	elif near_door and key_found and not door_open:
		door_open = true
		sound.play("door")
		var door_tween := create_tween()
		door_tween.set_trans(Tween.TRANS_SINE)
		door_tween.set_ease(Tween.EASE_OUT)
		door_tween.tween_property(door_pivot, "rotation:y", deg_to_rad(85.0), 0.9)
		save_progress()
	elif near_door and not door_open:
		sound.play("locked")

func _take_key() -> void:
	key_found = true
	near_key = false
	if is_instance_valid(key_area):
		key_area.queue_free()

## Modo leve: menos resolução 3D, sem suavização, menos sombras e partículas.
func apply_quality(light: bool) -> void:
	light_mode = light
	var view := get_viewport()
	view.scaling_3d_scale = 0.7 if light else 1.0
	view.msaa_3d = Viewport.MSAA_DISABLED if light else Viewport.MSAA_2X
	for node in find_children("*", "OmniLight3D", true, false):
		if not node.has_meta("casts"):
			node.set_meta("casts", node.shadow_enabled)
		node.shadow_enabled = node.get_meta("casts") and not light
	for node in find_children("Dust*", "CPUParticles3D", true, false):
		node.visible = not light

func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "volume", db_to_linear(AudioServer.get_bus_volume_db(0)))
	c.set_value("camera", "sensitivity", player.look_sensitivity)
	c.set_value("video", "light_mode", light_mode)
	c.save("user://settings.cfg")

func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") != OK:
		apply_quality(false)
		return
	apply_quality(bool(c.get_value("video", "light_mode", false)))
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(float(c.get_value("audio", "volume", 1.0)), 0.0001, 1.0)))
	player.look_sensitivity = clampf(float(c.get_value("camera", "sensitivity", 1.0)), 0.4, 2.0)

func set_near_door(value: bool) -> void:
	near_door = value

func save_progress() -> void:
	_autosave = 0.0
	if playing:
		SAVE.write({"position": player.global_position, "yaw": player.rotation.y,
			"key_found": key_found, "door_open": door_open})

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if player and player.is_on_floor():
			save_progress()

func _set_playing(value: bool) -> void:
	playing = value
	controls.visible = value
	hud.visible = value
	player.control_enabled = value

func start_new_game() -> void:
	DirAccess.remove_absolute(SAVE.PATH)
	_start_opening_sequence()

func continue_game() -> void:
	var data := SAVE.read()
	if data.is_empty():
		start_new_game()
		return
	if data.key_found:
		_take_key()
	door_open = data.door_open
	if door_open:
		door_pivot.rotation.y = deg_to_rad(85.0)
	player.global_position = data.position
	player.rotation.y = data.yaw
	player.yaw = data.yaw
	player.snap_camera()
	_set_playing(true)

## Chamado ao fim da abertura.
func finish_opening() -> void:
	_set_playing(true)
	save_progress()

func _show_pause() -> void:
	if not playing or pause_panel:
		return
	save_progress()
	_set_playing(false)
	hud.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	pause_panel = ColorRect.new()
	pause_panel.color = Color(0.0, 0.004, 0.01, 0.82)
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pause_panel)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	for entry in [["CONTINUAR", _resume], ["SALVAR E VOLTAR AO MENU", func(): get_tree().reload_current_scene()]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(420, 72)
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(entry[1])
		column.add_child(button)

func _resume() -> void:
	pause_panel.get_parent().queue_free()
	pause_panel = null
	_set_playing(true)

func _build_decor() -> void:
	var cloth := _make_surface_material("DuvetFabric", Color(0.22, 0.27, 0.33))
	add_child(DECOR.duvet(cloth))
	DECOR.contact_shadows(self)
	DECOR.light_shafts(self)
	DECOR.dust(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	# estante com livros na parede da direita
	var shelf := Color(0.20, 0.14, 0.10)
	for y in [0.06, 0.52, 0.98, 1.44, 1.90]:
		_visual_box("ShelfWood", Vector3(8.70, y, -0.6), Vector3(0.34, 0.05, 2.0), shelf)
	for z in [-1.62, 0.42]:
		_visual_box("ShelfSideWood", Vector3(8.70, 0.98, z), Vector3(0.34, 1.90, 0.05), shelf)
	var spines := [Color(0.35, 0.12, 0.10), Color(0.12, 0.22, 0.30), Color(0.40, 0.34, 0.20), Color(0.16, 0.26, 0.18), Color(0.55, 0.50, 0.40), Color(0.10, 0.10, 0.11)]
	for y in [0.085, 0.545, 1.005, 1.465]:
		var z := -1.56
		while z < 0.30:
			var w := rng.randf_range(0.035, 0.075)
			var h := rng.randf_range(0.24, 0.38)
			if rng.randf() < 0.87:
				_visual_box("Book", Vector3(8.68 + rng.randf_range(-0.02, 0.02), y + h / 2.0, z + w / 2.0),
					Vector3(0.24, h, w - 0.004), spines[rng.randi() % spines.size()])
			z += w
	_blocker(Vector3(8.72, 1.0, -0.6), Vector3(0.4, 2.0, 2.1))
	# sapatos perto da saída, caneca e papéis usados
	for x in [1.35, 1.57]:
		_visual_box("ShoeLeather", Vector3(x, 0.06, -6.55), Vector3(0.13, 0.11, 0.31), Color(0.07, 0.055, 0.05))
	for at in [Vector3(4.25, 0.69, 3.35), Vector3(2.1, 0.92, -1.85)]:
		_visual_box("SofaMug", at, Vector3(0.10, 0.12, 0.10), Color(0.55, 0.22, 0.16))
	for i in 6:
		_visual_box("Paper", Vector3(5.0 + rng.randf_range(-0.5, 0.6), 0.622 + i * 0.002, 3.2 + rng.randf_range(-0.3, 0.3)),
			Vector3(0.21, 0.002, 0.29), Color(0.72, 0.70, 0.62))
	_visual_box("RugFabric", Vector3(4.9, 0.03, 2.4), Vector3(4.6, 0.02, 3.4), Color(0.30, 0.13, 0.12))

## Junta as caixas estáticas por tipo de superfície e região (a cor vai por
## vértice): muito menos chamadas de desenho no celular.
func _merge_static_meshes() -> void:
	var batches := {}
	var shared := {}
	var found: Array[MeshInstance3D] = []
	for child in get_children():
		if child is MeshInstance3D:
			found.append(child)
		elif child is StaticBody3D:
			for sub in child.get_children():
				if sub is MeshInstance3D:
					found.append(sub)
	for mi in found:
		if not mi.mesh is BoxMesh or mi.material_override == null:
			continue
		var source: StandardMaterial3D = mi.material_override
		var kind := [source.metallic, source.roughness, source.transparency, source.emission_enabled,
			source.emission if source.emission_enabled else Color.BLACK, source.emission_energy_multiplier,
			source.normal_scale, source.albedo_texture]
		if not shared.has(kind):
			var material: StandardMaterial3D = source.duplicate()
			material.albedo_color = Color.WHITE
			material.vertex_color_use_as_albedo = true
			material.vertex_color_is_srgb = true
			shared[kind] = material
		var at := mi.global_position
		var key := [shared[kind], int(floor(at.x / 9.0)), int(floor(at.z / 7.5)), mi.cast_shadow]
		if not batches.has(key):
			batches[key] = [PackedVector3Array(), PackedVector3Array(), null,
				null, PackedColorArray(), PackedInt32Array()]
		var batch: Array = batches[key]
		var arrays: Array = _rounded_box((mi.mesh as BoxMesh).size, str(mi.name) + " " + str(mi.get_parent().name))
		var xform := mi.global_transform
		var normal_basis := xform.basis.inverse().transposed()
		var base: int = batch[0].size()
		for v in arrays[Mesh.ARRAY_VERTEX]:
			batch[0].append(xform * v)
			batch[4].append(source.albedo_color)
		for n in arrays[Mesh.ARRAY_NORMAL]:
			batch[1].append((normal_basis * n).normalized())
		for i in arrays[Mesh.ARRAY_INDEX]:
			batch[5].append(base + i)
		mi.free()
	for key in batches:
		var data: Array = batches[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = data[0]
		arrays[Mesh.ARRAY_NORMAL] = data[1]
		arrays[Mesh.ARRAY_COLOR] = data[4]
		arrays[Mesh.ARRAY_INDEX] = data[5]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var merged := MeshInstance3D.new()
		merged.mesh = mesh
		merged.material_override = key[0]
		merged.cast_shadow = key[3]
		add_child(merged)

func _build_visual_details() -> void:
	# Non-colliding architectural trim and small set-dressing details.
	var trim := Color(0.16, 0.13, 0.11)
	var warm_wood := Color(0.31, 0.22, 0.16)
	var linen := Color(0.72, 0.68, 0.60)
	var metal := Color(0.34, 0.36, 0.37)

	# Baseboards make the apartment feel less like a bare blockout.
	_visual_box("BedroomBaseboard", Vector3(-5.5, 0.13, -6.82), Vector3(6.7, 0.18, 0.08), trim)
	_visual_box("LivingBaseboard", Vector3(5.4, 0.13, 6.82), Vector3(6.6, 0.18, 0.08), trim)
	_visual_box("LeftBaseboard", Vector3(-8.82, 0.13, 0.0), Vector3(0.08, 0.18, 13.6), trim)
	_visual_box("RightBaseboard", Vector3(8.82, 0.13, 0.0), Vector3(0.08, 0.18, 13.6), trim)

	# Bedside lamp, book and framed personal photograph.
	_visual_box("BedsideLampBase", Vector3(-8.0, 1.02, -4.0), Vector3(0.28, 0.06, 0.28), metal)
	_visual_box("BedsideLampShade", Vector3(-8.0, 1.22, -4.0), Vector3(0.34, 0.30, 0.34), Color(0.72, 0.57, 0.37))
	_visual_box("BedsideBook", Vector3(-7.72, 1.02, -3.92), Vector3(0.32, 0.06, 0.22), Color(0.24, 0.16, 0.14))
	_visual_box("BedroomPhotoFrame", Vector3(-3.2, 1.75, -6.82), Vector3(0.72, 0.92, 0.08), warm_wood)
	_visual_box("BedroomPhoto", Vector3(-3.2, 1.75, -6.76), Vector3(0.58, 0.76, 0.025), Color(0.30, 0.34, 0.34))

	# Living-room details: shelves, books and a low decorative plant.
	_visual_box("TVScreen", Vector3(5.2, 1.45, 5.80), Vector3(2.34, 1.29, 0.025), Color(0.012, 0.018, 0.025))
	_visual_box("TVIndicator", Vector3(5.2, 0.80, 5.79), Vector3(0.10, 0.025, 0.025), Color(0.55, 0.18, 0.12))
	_visual_box("ShelfTop", Vector3(7.45, 1.75, 5.95), Vector3(1.55, 0.10, 0.35), warm_wood)
	_visual_box("ShelfSideA", Vector3(6.72, 1.48, 5.95), Vector3(0.08, 0.55, 0.35), trim)
	_visual_box("ShelfSideB", Vector3(8.18, 1.48, 5.95), Vector3(0.08, 0.55, 0.35), trim)
	_visual_box("ShelfBookA", Vector3(7.0, 1.30, 5.90), Vector3(0.12, 0.32, 0.22), Color(0.34, 0.18, 0.16))
	_visual_box("ShelfBookB", Vector3(7.18, 1.30, 5.90), Vector3(0.12, 0.32, 0.22), Color(0.22, 0.28, 0.30))
	_visual_box("PlantPot", Vector3(3.0, 0.32, 4.9), Vector3(0.42, 0.58, 0.42), Color(0.28, 0.19, 0.14))
	_visual_box("PlantLeaves", Vector3(3.0, 0.86, 4.9), Vector3(0.72, 0.72, 0.72), Color(0.15, 0.25, 0.17))

	# Kitchen backsplash, cabinet divisions, hob and sink insert.
	_visual_box("KitchenBacksplash", Vector3(4.7, 1.48, -6.48), Vector3(5.55, 0.72, 0.06), Color(0.34, 0.35, 0.34))
	_visual_box("KitchenHob", Vector3(3.2, 1.12, -5.8), Vector3(1.05, 0.06, 0.72), Color(0.08, 0.09, 0.10))
	_visual_box("KitchenSinkBasin", Vector3(5.3, 1.12, -5.8), Vector3(1.05, 0.07, 0.62), Color(0.28, 0.31, 0.32))
	_visual_box("KitchenCabinetDividerA", Vector3(3.75, 0.48, -5.27), Vector3(0.045, 0.82, 0.025), trim)
	_visual_box("KitchenCabinetDividerB", Vector3(5.55, 0.48, -5.27), Vector3(0.045, 0.82, 0.025), trim)
	_visual_box("KitchenUpperDividerA", Vector3(3.75, 2.35, -6.40), Vector3(0.045, 1.12, 0.025), trim)
	_visual_box("KitchenUpperDividerB", Vector3(5.55, 2.35, -6.40), Vector3(0.045, 1.12, 0.025), trim)

	# Bathroom tile accents and mirror frame.
	_visual_box("BathroomMirrorFrameTop", Vector3(-8.0, 2.48, 1.07), Vector3(1.24, 0.07, 0.10), metal)
	_visual_box("BathroomMirrorFrameBottom", Vector3(-8.0, 1.22, 1.07), Vector3(1.24, 0.07, 0.10), metal)
	_visual_box("BathroomTowel", Vector3(-5.0, 1.65, 2.1), Vector3(0.48, 0.72, 0.06), linen)

func _visual_box(node_name: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = pos
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var material := _make_surface_material(node_name, color)
	if color.a < 0.99:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.12
		material.metallic = 0.12
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance



func _build_presentation_details() -> void:
	# Additional architectural dressing: layered curtains, ceiling coves,
	# floor transitions and small practical fixtures. All pieces remain lightweight.
	var dark_trim := Color(0.12, 0.11, 0.10)
	var oak := Color(0.27, 0.18, 0.13)
	var warm_white := Color(0.78, 0.73, 0.64)
	var tile := Color(0.39, 0.41, 0.40)
	var brass := Color(0.53, 0.40, 0.22)

	# Bedroom curtains and window sill.
	_visual_box("BedroomCurtainLeft", Vector3(-7.18, 1.95, -6.56), Vector3(0.72, 1.75, 0.12), Color(0.19, 0.20, 0.21))
	_visual_box("BedroomCurtainRight", Vector3(-5.02, 1.95, -6.56), Vector3(0.72, 1.75, 0.12), Color(0.19, 0.20, 0.21))
	_visual_box("BedroomWindowSill", Vector3(-6.1, 1.12, -6.68), Vector3(3.2, 0.12, 0.28), warm_white)

	# Living room curtains, skirting and ceiling light fixture.
	_visual_box("LivingCurtainLeft", Vector3(3.72, 2.0, 6.55), Vector3(0.58, 1.8, 0.12), Color(0.22, 0.22, 0.23))
	_visual_box("LivingCurtainRight", Vector3(6.68, 2.0, 6.55), Vector3(0.58, 1.8, 0.12), Color(0.22, 0.22, 0.23))
	_visual_box("LivingWindowSill", Vector3(5.2, 1.12, 6.68), Vector3(3.35, 0.12, 0.28), warm_white)
	_visual_box("LivingCeilingFixture", Vector3(4.8, 3.12, 2.0), Vector3(1.05, 0.08, 0.48), dark_trim)
	_visual_box("LivingCeilingDiffuser", Vector3(4.8, 3.06, 2.0), Vector3(0.82, 0.035, 0.30), warm_white)

	# Bedroom ceiling fixture and bedside wall detail.
	_visual_box("BedroomCeilingFixture", Vector3(-5.8, 3.12, -1.8), Vector3(0.9, 0.08, 0.42), dark_trim)
	_visual_box("BedroomCeilingDiffuser", Vector3(-5.8, 3.06, -1.8), Vector3(0.68, 0.035, 0.24), warm_white)
	_visual_box("BedsideDrawerFront", Vector3(-7.57, 0.53, -3.58), Vector3(0.06, 0.30, 0.48), oak)
	_visual_box("BedsideDrawerHandle", Vector3(-7.52, 0.55, -3.58), Vector3(0.035, 0.045, 0.14), brass)

	# Kitchen: tiled backsplash grid, cabinet pulls and appliances.
	for i in range(8):
		var x := 2.15 + float(i) * 0.72
		_visual_box("BacksplashVertical_%02d" % i, Vector3(x, 1.48, -6.435), Vector3(0.018, 0.70, 0.012), Color(0.48, 0.48, 0.45))
	for i in range(2):
		var z := 1.0 + float(i) * 0.46
		_visual_box("LowerCabinetPull_%02d" % i, Vector3(3.0 + float(i) * 1.8, 0.66, -5.255), Vector3(0.32, 0.035, 0.035), brass)
	_visual_box("OvenFront", Vector3(3.2, 0.48, -5.26), Vector3(0.92, 0.58, 0.035), dark_trim)
	_visual_box("OvenGlass", Vector3(3.2, 0.48, -5.235), Vector3(0.70, 0.34, 0.018), Color(0.035, 0.045, 0.05))
	_visual_box("KitchenExtractor", Vector3(3.2, 2.05, -6.18), Vector3(1.25, 0.18, 0.48), Color(0.26, 0.27, 0.28))
	_visual_box("FridgeFreezerSeam", Vector3(7.7, 1.25, -3.935), Vector3(1.02, 0.025, 0.025), Color(0.35, 0.37, 0.38))

	# Dining chairs: simple but readable silhouettes with wooden frames.
	for i in range(2):
		var x := 1.55 + float(i) * 1.9
		_visual_box("DiningChairSeat_%02d" % i, Vector3(x, 0.52, -0.95), Vector3(0.72, 0.12, 0.72), oak)
		_visual_box("DiningChairBack_%02d" % i, Vector3(x, 0.98, -0.62), Vector3(0.72, 0.85, 0.12), oak)
		_visual_box("DiningChairLegA_%02d" % i, Vector3(x - 0.26, 0.25, -1.18), Vector3(0.08, 0.5, 0.08), dark_trim)
		_visual_box("DiningChairLegB_%02d" % i, Vector3(x + 0.26, 0.25, -1.18), Vector3(0.08, 0.5, 0.08), dark_trim)

	# Bathroom tile lines, towel rail and shower hardware.
	for i in range(5):
		var x := -8.35 + float(i) * 0.78
		_visual_box("BathroomTileJoint_%02d" % i, Vector3(x, 1.5, 1.095), Vector3(0.018, 2.8, 0.018), tile)
	_visual_box("BathroomTowelRail", Vector3(-5.0, 2.08, 2.08), Vector3(0.62, 0.045, 0.06), brass)
	_visual_box("ShowerGlass", Vector3(-5.0, 1.45, 4.0), Vector3(0.045, 2.55, 1.48), Color(0.42, 0.52, 0.55, 0.24))
	_visual_box("ShowerGlassTopRail", Vector3(-5.02, 2.76, 4.0), Vector3(0.07, 0.06, 1.58), dark_trim)
	_visual_box("ShowerGlassFrontRail", Vector3(-5.02, 1.45, 4.78), Vector3(0.07, 2.65, 0.06), dark_trim)
	_visual_box("ShowerGlassBackRail", Vector3(-5.02, 1.45, 3.22), Vector3(0.07, 2.65, 0.06), dark_trim)

	# Fine floor seams create a subtle wood-plank rhythm without expensive textures.
	for i in range(35):
		var x := -8.5 + float(i) * 0.5
		_visual_box("FloorPlankSeam_%02d" % i, Vector3(x, 0.012, 0.0), Vector3(0.012, 0.012, 13.8), Color(0.18, 0.15, 0.13))
	for i in range(12):
		var z := -6.0 + float(i) * 1.1
		_visual_box("FloorBoardJoint_%02d" % i, Vector3(-5.5, 0.013, z), Vector3(6.6, 0.012, 0.012), Color(0.21, 0.17, 0.14))
		_visual_box("FloorBoardJointLiving_%02d" % i, Vector3(5.5, 0.013, z), Vector3(6.6, 0.012, 0.012), Color(0.21, 0.17, 0.14))

	# Bathroom tile grid is separate from the apartment's wood flooring.
	for i in range(6):
		var x := -8.45 + float(i) * 0.66
		_visual_box("BathroomFloorTileX_%02d" % i, Vector3(x, 0.058, 3.0), Vector3(0.018, 0.012, 3.65), Color(0.32, 0.34, 0.34))
	for i in range(6):
		var z := 1.2 + float(i) * 0.68
		_visual_box("BathroomFloorTileZ_%02d" % i, Vector3(-6.8, 0.059, z), Vector3(3.85, 0.012, 0.018), Color(0.32, 0.34, 0.34))

	# Wall art and a small entry console add lived-in scale to the hall.
	_visual_box("HallConsole", Vector3(1.0, 0.48, 5.95), Vector3(1.55, 0.82, 0.42), oak)
	_visual_box("HallConsoleTop", Vector3(1.0, 0.92, 5.95), Vector3(1.62, 0.08, 0.48), warm_white)
	_visual_box("HallArtworkFrame", Vector3(1.0, 1.95, 6.78), Vector3(0.92, 1.15, 0.08), dark_trim)
	_visual_box("HallArtwork", Vector3(1.0, 1.95, 6.73), Vector3(0.76, 0.98, 0.025), Color(0.25, 0.29, 0.30))

	# Warm accent lighting gives the practical fixtures a visual purpose.
	_add_room_light(Vector3(-8.0, 1.55, -4.0), Color(1.0, 0.68, 0.38), 0.28, 2.2)
	_add_room_light(Vector3(4.8, 2.9, 2.0), Color(1.0, 0.79, 0.58), 0.35, 3.0)


func _start_title_menu() -> void:
	var title_menu := CanvasLayer.new()
	title_menu.name = "TitleMenu"
	title_menu.set_script(load("res://scripts/title_menu.gd"))
	add_child(title_menu)
	title_menu.open(self)

func _start_opening_sequence() -> void:
	_set_playing(false)
	var opening := CanvasLayer.new()
	opening.name = "OpeningSequence"
	opening.set_script(load("res://scripts/opening_sequence.gd"))
	add_child(opening)
	opening.play(player)


func _build_exterior_view() -> void:
	# City atmosphere: dense mid-rise blocks,
	# weathered brick, fire escapes, rooftop tanks and a layered city street.
	var brick_colors := [Color(0.30, 0.17, 0.14), Color(0.35, 0.20, 0.16), Color(0.28, 0.25, 0.22), Color(0.24, 0.25, 0.25)]
	var sides := [-1.0, 1.0]
	for side_index in range(sides.size()):
		var side: float = sides[side_index]
		var near_z := side * 18.0
		var far_z := side * 29.0
		var toward_apartment := -side
		var facade_z := near_z + toward_apartment * 3.05
		var brick: Color = brick_colors[side_index]
		# Close residential building, deliberately taller than the window view.
		_visual_box("ResidentialBlock_%02d" % side_index, Vector3(-5.7 if side < 0 else 5.4, 6.0, near_z), Vector3(13.5, 20.0, 6.1), brick)
		# Stone lintels and floor bands give the facade a believable old-city rhythm.
		for floor_index in range(9):
			var y := -2.7 + float(floor_index) * 2.15
			_visual_box("FacadeBand_%02d_%02d" % [side_index, floor_index], Vector3(-5.7 if side < 0 else 5.4, y, facade_z + toward_apartment * 0.045), Vector3(13.35, 0.075, 0.10), Color(0.20, 0.19, 0.18))
			for column_index in range(6):
				var x := (-11.2 if side < 0 else -0.1) + float(column_index) * 2.18
				var window_y := y + 1.02
				var lit := (floor_index * 7 + column_index * 3 + side_index) % 5 == 0
				var glass := Color(0.78, 0.58, 0.34) if lit else Color(0.055, 0.10, 0.13)
				_visual_box("CityWindow_%02d_%02d_%02d" % [side_index, floor_index, column_index], Vector3(x, window_y, facade_z + toward_apartment * 0.085), Vector3(0.82, 1.25, 0.055), glass)
				_visual_box("WindowSill_%02d_%02d_%02d" % [side_index, floor_index, column_index], Vector3(x, window_y - 0.68, facade_z + toward_apartment * 0.13), Vector3(1.02, 0.09, 0.16), Color(0.18, 0.17, 0.16))
		# Fire escape: stacked landings, railings and alternating ladders.
		var escape_x := -7.7 if side < 0 else 6.9
		for level in range(5):
			var y := -1.3 + float(level) * 2.55
			_visual_box("FireEscapeLanding_%02d_%02d" % [side_index, level], Vector3(escape_x, y, facade_z + toward_apartment * 0.38), Vector3(2.25, 0.10, 0.85), Color(0.12, 0.14, 0.15))
			_visual_box("FireEscapeRail_%02d_%02d" % [side_index, level], Vector3(escape_x, y + 0.48, facade_z + toward_apartment * 0.72), Vector3(2.25, 0.07, 0.07), Color(0.10, 0.12, 0.13))
			_visual_box("FireEscapeSideA_%02d_%02d" % [side_index, level], Vector3(escape_x - 1.08, y + 0.24, facade_z + toward_apartment * 0.72), Vector3(0.07, 0.48, 0.07), Color(0.10, 0.12, 0.13))
			_visual_box("FireEscapeSideB_%02d_%02d" % [side_index, level], Vector3(escape_x + 1.08, y + 0.24, facade_z + toward_apartment * 0.72), Vector3(0.07, 0.48, 0.07), Color(0.10, 0.12, 0.13))
			if level < 4:
				_visual_box("FireEscapeLadder_%02d_%02d" % [side_index, level], Vector3(escape_x + 0.82, y + 1.25, facade_z + toward_apartment * 0.80), Vector3(0.07, 2.35, 0.07), Color(0.10, 0.12, 0.13))
		# Roofline, parapet and classic rooftop water tank silhouette.
		var roof_y := 16.1
		_visual_box("RooftopParapet_%02d" % side_index, Vector3(-5.7 if side < 0 else 5.4, roof_y, near_z), Vector3(13.6, 0.65, 6.2), Color(0.19, 0.20, 0.20))
		var tank_x := -7.4 if side < 0 else 7.2
		_visual_box("WaterTankBody_%02d" % side_index, Vector3(tank_x, 18.0, near_z), Vector3(2.2, 2.0, 2.2), Color(0.15, 0.17, 0.18))
		_visual_box("WaterTankCap_%02d" % side_index, Vector3(tank_x, 19.05, near_z), Vector3(2.3, 0.12, 2.3), Color(0.10, 0.12, 0.13))
		for leg in range(4):
			var lx := tank_x + (-0.72 if leg % 2 == 0 else 0.72)
			var lz := near_z + (-0.72 if leg < 2 else 0.72)
			_visual_box("WaterTankLeg_%02d_%02d" % [side_index, leg], Vector3(lx, 16.95, lz), Vector3(0.12, 2.1, 0.12), Color(0.10, 0.12, 0.13))
		# Further blocks layer the skyline behind the nearest facade.
		_visual_box("DistantCityBlock_%02d" % side_index, Vector3(9.0 * side, 7.0, side * 43.0), Vector3(17.0, 17.0, 7.0), Color(0.18, 0.21, 0.23))
		_visual_box("DistantRoof_%02d" % side_index, Vector3(9.0 * side, 15.8, side * 43.0), Vector3(17.2, 0.55, 7.2), Color(0.12, 0.14, 0.15))

	# Lower street canyon glimpsed between buildings, with lamps and traffic silhouettes.
	_visual_box("CityStreetSurface", Vector3(0.0, -5.0, 0.0), Vector3(42.0, 0.25, 58.0), Color(0.075, 0.085, 0.09))
	for i in range(6):
		var street_x := -15.0 + float(i) * 6.0
		_visual_box("StreetLaneMark_%02d" % i, Vector3(street_x, -4.86, 0.0), Vector3(0.10, 0.025, 45.0), Color(0.42, 0.39, 0.31))
	for i in range(4):
		var car_x := -9.0 + float(i) * 6.0
		var car_z := -2.0 if i % 2 == 0 else 3.0
		_visual_box("ParkedCarBody_%02d" % i, Vector3(car_x, -4.15, car_z), Vector3(2.0, 0.85, 3.7), Color(0.12, 0.15, 0.17) if i % 2 == 0 else Color(0.25, 0.16, 0.13))
		_visual_box("ParkedCarRoof_%02d" % i, Vector3(car_x, -3.70, car_z - 0.15), Vector3(1.55, 0.48, 1.75), Color(0.09, 0.12, 0.14))
	for i in range(4):
		var lamp_x := -13.0 + float(i) * 8.5
		_visual_box("StreetLampPole_%02d" % i, Vector3(lamp_x, -1.2, -8.0), Vector3(0.09, 7.4, 0.09), Color(0.12, 0.13, 0.14))
		_visual_box("StreetLampArm_%02d" % i, Vector3(lamp_x + 0.48, 2.45, -8.0), Vector3(1.0, 0.08, 0.08), Color(0.12, 0.13, 0.14))
		_add_room_light(Vector3(lamp_x + 0.9, 2.32, -8.0), Color(1.0, 0.68, 0.38), 0.22, 5.0)

	
	# Extra urban dressing: hanging utility cables, shop signs, AC units and car lights.
	for cable_index in range(3):
		var cable := _visual_box("OverheadUtilityCable_%02d" % cable_index, Vector3(0.0, 7.1 - float(cable_index) * 0.72, -4.5 + float(cable_index) * 4.5), Vector3(34.0, 0.035, 0.035), Color(0.035, 0.040, 0.043))
		cable.rotation.z = 0.018 if cable_index % 2 == 0 else -0.014
	for side_index in range(2):
		var sign_x := -10.5 if side_index == 0 else 10.0
		var sign_z := -14.7 if side_index == 0 else 14.7
		_visual_box("OldShopSignFrame_%02d" % side_index, Vector3(sign_x, 3.0, sign_z), Vector3(2.5, 0.72, 0.16), Color(0.075, 0.085, 0.09))
		_visual_box("OldShopSignFace_%02d" % side_index, Vector3(sign_x, 3.0, sign_z + (0.10 if side_index == 0 else -0.10)), Vector3(2.28, 0.52, 0.035), Color(0.30, 0.19, 0.12))
		for unit_index in range(3):
			var unit_y := 1.2 + float(unit_index) * 2.15
			_visual_box("FacadeACUnit_%02d_%02d" % [side_index, unit_index], Vector3(sign_x, unit_y, sign_z), Vector3(0.82, 0.48, 0.42), Color(0.16, 0.18, 0.19))
			_visual_box("FacadeACGrille_%02d_%02d" % [side_index, unit_index], Vector3(sign_x, unit_y, sign_z + (0.23 if side_index == 0 else -0.23)), Vector3(0.54, 0.25, 0.025), Color(0.07, 0.08, 0.085))
	for car_index in range(4):
		var car_x := -9.0 + float(car_index) * 6.0
		var car_z := -2.0 if car_index % 2 == 0 else 3.0
		var lamp_color := Color(0.72, 0.12, 0.08) if car_index % 2 == 0 else Color(0.82, 0.72, 0.48)
		for light_side in range(2):
			var light_x := car_x + (-0.68 if light_side == 0 else 0.68)
			_visual_box("ParkedCarLamp_%02d_%02d" % [car_index, light_side], Vector3(light_x, -4.12, car_z + (1.88 if car_index % 2 == 0 else -1.88)), Vector3(0.28, 0.14, 0.035), lamp_color)


func _build_cinematic_set_dressing() -> void:
	# Small, non-colliding props and layered details improve scale and lived-in character.
	var dark_metal := Color(0.075, 0.085, 0.09)
	var warm_brass := Color(0.48, 0.34, 0.17)
	var ceramic := Color(0.62, 0.61, 0.56)
	var linen := Color(0.58, 0.55, 0.50)

	# Bedroom: a folded duvet, stitched seams, bedside objects and a soft lamp glow.
	_visual_box("BedsidePhone", Vector3(-7.78, 1.025, -4.13), Vector3(0.13, 0.035, 0.24), dark_metal)
	_visual_box("PhoneScreen", Vector3(-7.78, 1.046, -4.13), Vector3(0.105, 0.008, 0.19), Color(0.12, 0.20, 0.24))
	_visual_box("BedsideClock", Vector3(-8.22, 1.10, -3.82), Vector3(0.25, 0.18, 0.12), dark_metal)
	_visual_box("BedsideClockDisplay", Vector3(-8.22, 1.11, -3.75), Vector3(0.17, 0.075, 0.012), Color(0.35, 0.55, 0.48))
	_visual_box("BedroomCeilingLightTrim", Vector3(-5.8, 3.02, -1.8), Vector3(1.08, 0.045, 0.58), warm_brass)

	# Living room: layered cushions, side table, remote and a floor lamp.
	_visual_box("SofaThrow", Vector3(5.25, 1.18, 0.83), Vector3(1.10, 0.055, 0.72), Color(0.29, 0.30, 0.30))
	_visual_box("SofaThrowFold", Vector3(5.25, 1.215, 1.10), Vector3(1.08, 0.035, 0.12), Color(0.39, 0.36, 0.31))
	_visual_box("SofaPillowSeamA", Vector3(4.55, 0.985, 1.08), Vector3(0.72, 0.018, 0.018), Color(0.24, 0.22, 0.20))
	_visual_box("SofaPillowSeamB", Vector3(5.65, 0.985, 1.08), Vector3(0.72, 0.018, 0.018), Color(0.24, 0.22, 0.20))
	_visual_box("CoffeeRemote", Vector3(5.45, 0.635, 3.20), Vector3(0.28, 0.035, 0.09), dark_metal)
	_visual_box("CoffeeMagazine", Vector3(4.12, 0.635, 3.12), Vector3(0.42, 0.035, 0.30), Color(0.36, 0.25, 0.19))
	_visual_box("SideTable", Vector3(7.45, 0.45, 1.35), Vector3(0.72, 0.10, 0.72), warm_brass)
	_visual_box("SideTableStem", Vector3(7.45, 0.23, 1.35), Vector3(0.10, 0.44, 0.10), dark_metal)
	_visual_box("FloorLampStem", Vector3(7.75, 1.35, 2.55), Vector3(0.055, 2.55, 0.055), dark_metal)
	_visual_box("FloorLampBase", Vector3(7.75, 0.12, 2.55), Vector3(0.42, 0.08, 0.42), dark_metal)
	_visual_box("FloorLampShade", Vector3(7.75, 2.62, 2.55), Vector3(0.48, 0.42, 0.48), Color(0.67, 0.54, 0.37))
	_add_room_light(Vector3(7.75, 2.45, 2.55), Color(1.0, 0.69, 0.43), 0.32, 3.0)

	# Kitchen: recognisable small appliances, containers and countertop clutter.
	_visual_box("CuttingBoard", Vector3(6.75, 1.105, -5.78), Vector3(0.72, 0.035, 0.42), Color(0.40, 0.27, 0.17))
	_visual_box("KettleBody", Vector3(6.0, 1.32, -5.82), Vector3(0.42, 0.40, 0.36), dark_metal)
	_visual_box("KettleHandle", Vector3(6.28, 1.34, -5.82), Vector3(0.08, 0.25, 0.22), dark_metal)
	_visual_box("KettleBase", Vector3(6.0, 1.115, -5.82), Vector3(0.48, 0.035, 0.40), warm_brass)
	_visual_box("KitchenJarA", Vector3(7.05, 1.30, -6.05), Vector3(0.20, 0.38, 0.20), Color(0.42, 0.36, 0.27))
	_visual_box("KitchenJarLidA", Vector3(7.05, 1.50, -6.05), Vector3(0.22, 0.045, 0.22), warm_brass)
	_visual_box("KitchenCup", Vector3(5.75, 1.22, -5.35), Vector3(0.18, 0.20, 0.18), ceramic)
	_visual_box("KitchenCupHandle", Vector3(5.88, 1.24, -5.35), Vector3(0.10, 0.11, 0.06), ceramic)
	_visual_box("FridgeTopTrim", Vector3(7.7, 2.52, -4.45), Vector3(1.12, 0.06, 1.02), dark_metal)
	_visual_box("FridgeMagnetA", Vector3(7.34, 1.75, -3.925), Vector3(0.10, 0.13, 0.025), Color(0.55, 0.24, 0.16))
	_visual_box("FridgeNote", Vector3(7.68, 1.70, -3.922), Vector3(0.28, 0.34, 0.018), Color(0.76, 0.70, 0.53))

	# Bathroom: taps, shower controls and a small bath mat.
	_visual_box("BathroomBathMat", Vector3(-6.7, 0.075, 4.65), Vector3(1.35, 0.035, 0.58), Color(0.34, 0.37, 0.37))
	_visual_box("SinkTapBase", Vector3(-8.0, 1.075, 1.30), Vector3(0.18, 0.06, 0.12), warm_brass)
	_visual_box("SinkTapNeck", Vector3(-8.0, 1.17, 1.30), Vector3(0.055, 0.18, 0.055), warm_brass)
	_visual_box("SinkTapSpout", Vector3(-8.0, 1.25, 1.39), Vector3(0.055, 0.055, 0.22), warm_brass)
	_visual_box("ShowerControlPlate", Vector3(-5.12, 1.55, 3.35), Vector3(0.07, 0.32, 0.32), dark_metal)
	_visual_box("ShowerControlHandle", Vector3(-5.06, 1.55, 3.35), Vector3(0.12, 0.055, 0.055), warm_brass)
	_visual_box("TowelFold", Vector3(-5.0, 1.30, 2.08), Vector3(0.50, 0.08, 0.10), Color(0.72, 0.69, 0.62))

	# Architectural lighting details: recessed trims and small warm wall sconces.
	_visual_box("KitchenCeilingTrim", Vector3(4.7, 3.17, -5.75), Vector3(5.9, 0.045, 0.72), dark_metal)
	_visual_box("KitchenCeilingDiffuser", Vector3(4.7, 3.135, -5.75), Vector3(5.5, 0.025, 0.42), Color(0.76, 0.69, 0.56))
	_visual_box("HallWallSconceBase", Vector3(1.2, 2.15, 6.78), Vector3(0.30, 0.42, 0.08), dark_metal)
	_visual_box("HallWallSconceGlow", Vector3(1.2, 2.15, 6.72), Vector3(0.18, 0.28, 0.035), Color(0.86, 0.61, 0.34))
	_add_room_light(Vector3(1.2, 2.15, 6.45), Color(1.0, 0.68, 0.39), 0.22, 2.4)

	# Narrow window mullions and handles give the glazing a more finished construction.
	_visual_box("BedroomWindowMullion", Vector3(-6.1, 1.95, -6.80), Vector3(0.065, 1.45, 0.08), dark_metal)
	_visual_box("LivingWindowMullion", Vector3(5.2, 2.0, 6.80), Vector3(0.065, 1.52, 0.08), dark_metal)
	_visual_box("BedroomWindowHandle", Vector3(-4.78, 1.95, -6.73), Vector3(0.045, 0.22, 0.045), warm_brass)
	_visual_box("LivingWindowHandle", Vector3(6.68, 2.0, 6.73), Vector3(0.045, 0.22, 0.045), warm_brass)

## Caixa com cantos suavizados. Peças macias (almofadas, colchão) ficam bem mais redondas.
func _rounded_box(size: Vector3, label: String) -> Array:
	var key := label.to_lower()
	var soft := false
	for word in ["pillow", "cushion", "mattress", "sofa", "mug", "shoe", "toilet", "sink"]:
		soft = soft or word in key
	var thin := minf(size.x, minf(size.y, size.z))
	var radius := minf(0.10, thin * 0.45) if soft else minf(0.022, thin * 0.3)
	if maxf(size.x, maxf(size.y, size.z)) > 6.0 or radius < 0.006:
		radius = 0.0
	var half := size / 2.0
	var core := half - Vector3.ONE * radius
	var stops := func(axis: int) -> PackedFloat32Array:
		if radius == 0.0:
			return PackedFloat32Array([-half[axis], half[axis]])
		if soft:
			return PackedFloat32Array([-half[axis], -half[axis] + radius * 0.45, -core[axis], core[axis], half[axis] - radius * 0.45, half[axis]])
		return PackedFloat32Array([-half[axis], -core[axis], core[axis], half[axis]])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for axis in 3:
		for side in [-1.0, 1.0]:
			var u: int = (axis + 1) % 3
			var v: int = (axis + 2) % 3
			var us: PackedFloat32Array = stops.call(u)
			var vs: PackedFloat32Array = stops.call(v)
			var base := verts.size()
			for j in vs.size():
				for i in us.size():
					var p := Vector3.ZERO
					p[axis] = half[axis] * side
					p[u] = us[i]
					p[v] = vs[j]
					var n := Vector3.ZERO
					n[axis] = side
					if radius > 0.0:
						var inner := p.clamp(-core, core)
						n = (p - inner).normalized()
						p = inner + n * radius
					verts.append(p)
					normals.append(n)
			for j in vs.size() - 1:
				for i in us.size() - 1:
					var a: int = base + j * us.size() + i
					var b: int = a + 1
					var c: int = a + us.size()
					var d: int = c + 1
					# Godot considera frente o sentido horário
					var tris: Array = [a, c, b, b, c, d] if side > 0.0 else [a, b, c, b, d, c]
					indices.append_array(PackedInt32Array(tris))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
