extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CONTROLS_SCRIPT = preload("res://scripts/mobile_controls.gd")

var player: CharacterBody3D
var prompt_label: Label
var status_label: Label
var key_found := false
var near_key := false
var near_door := false
var door_open := false
var key_area: Area3D
var door_pivot: Node3D
var opening_controller
var near_bathroom := false
var near_computer := false
var opening_stage := 0 # 0 wash face, 1 research, 2 find keys, 3 leave
var cutscene_busy := false

func _ready() -> void:
	_build_environment()
	_start_apartment_ambience()
	_build_player()
	_build_interface()
	_build_interactables()
	_build_computer_station()
	_start_title_menu()


func _start_apartment_ambience() -> void:
	var ambience := Node.new()
	ambience.name = "ApartmentAmbience"
	ambience.set_script(preload("res://scripts/apartment_ambience.gd"))
	add_child(ambience)

func _build_environment() -> void:
	# Apartment layout: bedroom on the left, living room on the right,
	# kitchen at the back and a compact bathroom beside the bedroom.
	var world_env := WorldEnvironment.new()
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
	env.ambient_light_energy = 0.70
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
	env.glow_intensity = 0.16
	env.glow_strength = 0.78
	env.glow_bloom = 0.06
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 0.90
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
	_box("BackWallLeftLower", Vector3(-8.3, 0.5875, -7), Vector3(1.4, 1.175, 0.25), Color(0.34, 0.34, 0.35))
	_box("BackWallLeftUpper", Vector3(-8.3, 3.0125, -7), Vector3(1.4, 0.575, 0.25), Color(0.34, 0.34, 0.35))
	_box("BackWallLeftWindowRight", Vector3(-3.1, 1.65, -7), Vector3(3.0, 3.3, 0.25), Color(0.34, 0.34, 0.35))
	_box("BackWallRight", Vector3(5.3, 1.65, -7), Vector3(7.4, 3.3, 0.25), Color(0.34, 0.34, 0.35))
	_box("LeftWall", Vector3(-9, 1.65, 0), Vector3(0.25, 3.3, 14), Color(0.29, 0.30, 0.31))
	_box("RightWall", Vector3(9, 1.65, 0), Vector3(0.25, 3.3, 14), Color(0.29, 0.30, 0.31))
	_box("FrontWallLeft", Vector3(-5.3, 1.65, 7), Vector3(7.4, 3.3, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightLower", Vector3(2.6, 0.5875, 7), Vector3(2.0, 1.175, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightUpper", Vector3(2.6, 3.0125, 7), Vector3(2.0, 0.575, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightFarLower", Vector3(7.9, 0.5875, 7), Vector3(2.2, 1.175, 0.25), Color(0.29, 0.30, 0.31))
	_box("FrontWallRightFarUpper", Vector3(7.9, 3.0125, 7), Vector3(2.2, 0.575, 0.25), Color(0.29, 0.30, 0.31))

	# Bedroom partition, with a wide opening toward the living room.
	_box("BedroomPartitionBack", Vector3(-2.0, 1.55, -4.6), Vector3(0.18, 3.1, 4.8), Color(0.38, 0.36, 0.33))
	_box("BedroomPartitionFront", Vector3(-2.0, 1.55, 4.8), Vector3(0.18, 3.1, 4.4), Color(0.38, 0.36, 0.33))
	_box("BedroomDoorHeader", Vector3(-2.0, 2.75, 0.2), Vector3(0.18, 0.7, 2.0), Color(0.38, 0.36, 0.33))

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
	_box("Mattress", Vector3(-6.1, 0.63, -2.4), Vector3(2.72, 0.20, 3.5), Color(0.70, 0.67, 0.61))
	_box("Headboard", Vector3(-6.1, 1.05, -4.18), Vector3(2.9, 1.0, 0.18), Color(0.22, 0.17, 0.14))
	_box("PillowLeft", Vector3(-6.85, 0.80, -3.75), Vector3(1.0, 0.18, 0.62), Color(0.82, 0.79, 0.72))
	_box("PillowRight", Vector3(-5.35, 0.80, -3.75), Vector3(1.0, 0.18, 0.62), Color(0.82, 0.79, 0.72))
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
	_box("ToiletBase", Vector3(-7.0, 0.35, 4.0), Vector3(0.7, 0.7, 1.0), Color(0.82, 0.81, 0.76))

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
	_build_quality_pass_60()
	_build_quality_pass_61()
	_build_quality_pass_62()
	_build_quality_pass_63()
	_build_apartment_finish_pass()

	# Safe exterior landing and short walkway beyond the exit door.
	# This prevents the player from stepping into empty space after leaving.
	_box("ExitLanding", Vector3(0, -0.18, -10.8), Vector3(8.0, 0.36, 7.6), Color(0.24, 0.25, 0.25))
	_box("ExitWalkway", Vector3(0, -0.20, -15.0), Vector3(4.5, 0.4, 3.0), Color(0.30, 0.30, 0.29))
	_box("LandingLeftRail", Vector3(-4.0, 0.55, -10.8), Vector3(0.18, 1.1, 7.6), Color(0.20, 0.21, 0.22))
	_box("LandingRightRail", Vector3(4.0, 0.55, -10.8), Vector3(0.18, 1.1, 7.6), Color(0.20, 0.21, 0.22))
	_box("LandingEndWall", Vector3(0, 1.0, -14.6), Vector3(8.0, 2.0, 0.18), Color(0.25, 0.26, 0.27))

func _add_room_light(pos: Vector3, tint: Color, energy: float, range_value: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = range_value
	light.shadow_enabled = true
	add_child(light)

var _surface_texture_cache: Dictionary = {}

func _surface_texture(kind: String) -> Texture2D:
	if _surface_texture_cache.has(kind):
		return _surface_texture_cache[kind]
	# Higher-resolution procedural maps keep close-up surfaces from looking flat.
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7319 + absi(kind.hash())
	for y in range(256):
		for x in range(256):
			var noise := rng.randf_range(-0.055, 0.055)
			var value := 0.92 + noise
			if kind == "wood":
				var grain := sin(float(y) * 0.17 + sin(float(x) * 0.027) * 2.4)
				var board_edge := 0.075 if x % 86 < 2 else 0.0
				var knot := sin(float(x) * 0.20) * sin(float(y) * 0.13) * 0.018
				value += grain * 0.052 + sin(float(y) * 0.038 + float(x) * 0.009) * 0.028
				value -= board_edge
				value += knot
			elif kind == "fabric":
				var thread_x := 0.034 if x % 6 == 0 else -0.009
				var thread_y := 0.030 if y % 6 == 0 else -0.008
				var diagonal_weave := sin(float(x + y) * 0.52) * 0.012
				var thread_variation := sin(float(x) * 0.11) * sin(float(y) * 0.09) * 0.010
				value += thread_x + thread_y + diagonal_weave + thread_variation
			elif kind == "paper":
				var paper_fiber := sin(float(x) * 0.31 + float(y) * 0.07) * 0.010
				var paper_cloud := sin(float(x) * 0.025) * sin(float(y) * 0.033) * 0.018
				value += paper_fiber + paper_cloud
			elif kind == "plaster":
				var broad_mottle := sin(float(x) * 0.055 + sin(float(y) * 0.021)) * sin(float(y) * 0.065)
				var fine_grain := sin(float(x) * 0.41 + float(y) * 0.27) * 0.010
				var scattered_pores := 0.018 if (x * 17 + y * 29) % 97 < 3 else -0.004
				value += broad_mottle * 0.042 + fine_grain + scattered_pores
			elif kind == "stone":
				var mineral_band := sin(float(x) * 0.095 + sin(float(y) * 0.04) * 2.0 + sin(float(x + y) * 0.018))
				var cloudy_variation := sin(float(x) * 0.031) * sin(float(y) * 0.047) * 0.026
				var mineral_grain := sin(float(x) * 0.63 + float(y) * 0.29) * 0.009
				value += mineral_band * 0.040 + cloudy_variation + mineral_grain
			elif kind == "tile":
				var tile_x := x % 64
				var tile_y := y % 64
				var grout := 0.055 if tile_x < 3 or tile_y < 3 else 0.0
				var ceramic_face := sin(float(x) * 0.12) * sin(float(y) * 0.12) * 0.012
				var tile_shade := sin(float(x / 64) * 1.7 + float(y / 64) * 2.3) * 0.012
				var ceramic_speckle := sin(float(x) * 0.73 + float(y) * 0.51) * 0.004
				value -= grout
				value += ceramic_face + tile_shade + ceramic_speckle
			elif kind == "concrete":
				var aggregate := sin(float(x) * 0.19 + float(y) * 0.07 + sin(float(y) * 0.025))
				var cloudy_patch := sin(float(x) * 0.043 + sin(float(y) * 0.037)) * sin(float(y) * 0.052)
				var fine_sand := sin(float(x) * 0.77 + float(y) * 0.61) * 0.008
				var pinholes := 0.014 if (x * 23 + y * 41) % 131 < 2 else -0.003
				value += aggregate * 0.022 + cloudy_patch * 0.032 + fine_sand + pinholes
			value = clampf(value, 0.68, 1.12)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	var texture := ImageTexture.create_from_image(image)
	_surface_texture_cache[kind] = texture
	return texture

func _surface_normal_texture(kind: String) -> Texture2D:
	var cache_key := "normal_" + kind
	if _surface_texture_cache.has(cache_key):
		return _surface_texture_cache[cache_key]
	var height_image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9127 + absi(kind.hash())
	for y in range(256):
		for x in range(256):
			var value := 0.5 + rng.randf_range(-0.12, 0.12)
			if kind == "wood":
				var grain := sin(float(y) * 0.17 + sin(float(x) * 0.027) * 2.4)
				value += grain * 0.12
				value += (0.16 if x % 86 < 2 else -0.015)
				value += sin(float(x) * 0.20) * sin(float(y) * 0.13) * 0.025
			elif kind == "fabric":
				var thread_x := 0.085 if x % 6 == 0 else -0.012
				var thread_y := 0.078 if y % 6 == 0 else -0.012
				value += thread_x + thread_y + sin(float(x + y) * 0.52) * 0.018
			elif kind == "paper":
				value += sin(float(x) * 0.31 + float(y) * 0.07) * 0.018
				value += sin(float(x) * 0.025) * sin(float(y) * 0.033) * 0.025
			elif kind == "plaster":
				var plaster_relief := sin(float(x) * 0.055 + sin(float(y) * 0.021)) * sin(float(y) * 0.065) * 0.075
				var tiny_pores := 0.035 if (x * 17 + y * 29) % 97 < 3 else -0.006
				value += plaster_relief + tiny_pores + sin(float(x + y) * 0.39) * 0.012
			elif kind == "tile":
				var tile_x := x % 64
				var tile_y := y % 64
				var grout_ridge := 0.13 if tile_x < 3 or tile_y < 3 else -0.018
				var bevel_x := 0.035 if tile_x == 3 or tile_x == 60 else 0.0
				var bevel_y := 0.035 if tile_y == 3 or tile_y == 60 else 0.0
				var ceramic_relief := sin(float(x) * 0.12) * sin(float(y) * 0.12) * 0.025
				value += grout_ridge + bevel_x + bevel_y + ceramic_relief
			elif kind == "concrete":
				var aggregate_relief := sin(float(x) * 0.19 + float(y) * 0.07 + sin(float(y) * 0.025)) * 0.060
				var cloudy_relief := sin(float(x) * 0.043 + sin(float(y) * 0.037)) * sin(float(y) * 0.052) * 0.055
				var tiny_grit := sin(float(x) * 0.77 + float(y) * 0.61) * 0.018
				var pinhole_relief := 0.026 if (x * 23 + y * 41) % 131 < 2 else -0.005
				value += aggregate_relief + cloudy_relief + tiny_grit + pinhole_relief
			elif kind == "stone":
				var vein := sin(float(x) * 0.095 + sin(float(y) * 0.04) * 2.0 + sin(float(x + y) * 0.018)) * 0.075
				value += vein + sin(float(x) * 0.031) * sin(float(y) * 0.047) * 0.035
				value += sin(float(x) * 0.63 + float(y) * 0.29) * 0.018
			else:
				value += sin(float(x) * 0.095 + sin(float(y) * 0.04)) * 0.07
			value = clampf(value, 0.0, 1.0)
			height_image.set_pixel(x, y, Color(value, value, value, 1.0))
	height_image.bump_map_to_normal_map(2.0)
	var normal_texture := ImageTexture.create_from_image(height_image)
	_surface_texture_cache[cache_key] = normal_texture
	return normal_texture
func _surface_roughness_texture(kind: String) -> Texture2D:
	var cache_key := "roughness_" + kind
	if _surface_texture_cache.has(cache_key):
		return _surface_texture_cache[cache_key]
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 18421 + absi(kind.hash())
	for y in range(256):
		for x in range(256):
			var roughness := 0.72 + rng.randf_range(-0.10, 0.10)
			if kind == "wood":
				roughness += sin(float(y) * 0.17 + sin(float(x) * 0.027) * 2.4) * 0.07
				roughness += 0.14 if x % 86 < 2 else -0.015
			elif kind == "fabric":
				var thread_roughness := 0.075 if x % 6 == 0 or y % 6 == 0 else -0.018
				roughness += thread_roughness + sin(float(x + y) * 0.52) * 0.018
			elif kind == "stone":
				var stone_vein := sin(float(x) * 0.095 + sin(float(y) * 0.04) * 2.0) * 0.055
				var cloudy_roughness := sin(float(x) * 0.031) * sin(float(y) * 0.047) * 0.035
				roughness += stone_vein + cloudy_roughness + sin(float(x) * 0.63 + float(y) * 0.29) * 0.014
			elif kind == "paper":
				roughness += sin(float(x) * 0.31 + float(y) * 0.07) * 0.025
				roughness += sin(float(x) * 0.025) * sin(float(y) * 0.033) * 0.020
			elif kind == "plaster":
				var plaster_variation := sin(float(x) * 0.055 + sin(float(y) * 0.021)) * sin(float(y) * 0.065) * 0.065
				var pore_roughness := 0.045 if (x * 17 + y * 29) % 97 < 3 else -0.008
				roughness += plaster_variation + pore_roughness + sin(float(x + y) * 0.39) * 0.018
			elif kind == "tile":
				var tile_x := x % 64
				var tile_y := y % 64
				var grout_roughness := 0.12 if tile_x < 3 or tile_y < 3 else -0.025
				var ceramic_variation := sin(float(x) * 0.12) * sin(float(y) * 0.12) * 0.018
				roughness += grout_roughness + ceramic_variation
			elif kind == "concrete":
				var aggregate_roughness := sin(float(x) * 0.19 + float(y) * 0.07 + sin(float(y) * 0.025)) * 0.045
				var cloudy_roughness := sin(float(x) * 0.043 + sin(float(y) * 0.037)) * sin(float(y) * 0.052) * 0.040
				var grit_roughness := sin(float(x) * 0.77 + float(y) * 0.61) * 0.012
				roughness += aggregate_roughness + cloudy_roughness + grit_roughness
			roughness = clampf(roughness, 0.38, 0.98)
			image.set_pixel(x, y, Color(roughness, roughness, roughness, 1.0))
	var texture := ImageTexture.create_from_image(image)
	_surface_texture_cache[cache_key] = texture
	return texture

func _make_surface_material(node_name: String, color: Color) -> StandardMaterial3D:
	# Small, generated surface maps add grain and subtle material variation
	# without downloading assets or adding a heavy texture pack to the mobile build.
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.02
	material.roughness = 0.72
	var key := node_name.to_lower()
	var texture_kind := "plaster"
	if "paper" in key or "book" in key or "magazine" in key or "envelope" in key or "placemat" in key or "napkin" in key or "note" in key or "placecard" in key:
		material.metallic = 0.0
		material.roughness = 0.86
		texture_kind = "paper"
	elif "ceramic" in key or "plate" in key or "bowl" in key or "mug" in key or "cup" in key or "sink" in key or "toilet" in key:
		material.metallic = 0.0
		material.roughness = 0.30
		texture_kind = "tile"
	elif "metal" in key or "handle" in key or "rail" in key or "pull" in key or "brass" in key:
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
	elif "fabric" in key or "sofa" in key or "pillow" in key or "mattress" in key or "curtain" in key or "rug" in key or "towel" in key or "leaf" in key or "duvet" in key or "throw" in key or "mat" in key:
		material.metallic = 0.0
		material.roughness = 0.94
		texture_kind = "fabric"
	elif "countertop" in key or "sinkbasin" in key or "showerbase" in key:
		material.metallic = 0.0
		material.roughness = 0.42
		texture_kind = "stone"
	elif "wood" in key or "wardrobe" in key or "cabinet" in key or "table" in key or "shelf" in key or "bed" in key or "drawer" in key or "vanity" in key or "door" in key:
		material.metallic = 0.0
		material.roughness = 0.58
		texture_kind = "wood"
	elif "tile" in key or "bathroomfloor" in key or "backsplash" in key or "showerbase" in key:
		material.metallic = 0.0
		material.roughness = 0.38
		texture_kind = "tile"
	elif "floor" in key or "landing" in key or "walkway" in key:
		material.metallic = 0.0
		material.roughness = 0.68
		texture_kind = "wood"
	elif "wall" in key or "ceiling" in key or "partition" in key:
		material.metallic = 0.0
		material.roughness = 0.88
		texture_kind = "concrete"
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
	elif "lampshade" in key or "spotlens" in key or "lightlens" in key:
		# Small emissive fixtures read as powered light sources without extra
		# real-time lights, keeping the apartment friendly to mobile GPUs.
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.48
		material.roughness = 0.46
	material.albedo_texture = _surface_texture(texture_kind)
	# Per-pixel roughness variation breaks up the uniform plastic sheen of flat primitives.
	material.roughness_texture = _surface_roughness_texture(texture_kind)
	material.normal_enabled = true
	material.normal_texture = _surface_normal_texture(texture_kind)
	material.normal_scale = 0.18 if texture_kind == "fabric" else (0.10 if texture_kind == "tile" else 0.13)
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 3.0
	# Tune projection density by material so tile grout, wood grain and fabric weave
	# remain readable at the scale of the apartment props.
	var projection_scale := 2.8
	match texture_kind:
		"wood":
			projection_scale = 2.1
		"fabric":
			projection_scale = 3.4
		"tile":
			projection_scale = 1.9
		"stone":
			projection_scale = 2.3
		"paper":
			projection_scale = 3.0
		"concrete":
			projection_scale = 2.6
		"plaster":
			projection_scale = 2.4
	material.uv1_scale = Vector3(projection_scale, projection_scale, projection_scale)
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
	var mat := _make_surface_material(node_name, color)
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mesh.material_override = mat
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
	player.position = Vector3(1.0, 0.1, 1.5)
	add_child(player)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileControls"
	layer.set_script(CONTROLS_SCRIPT)
	add_child(layer)

	var hud := CanvasLayer.new()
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
	key_area.position = Vector3(-4.2, 0.95, -1.0)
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
	sphere.radius = 1.0
	key_collision.shape = sphere
	key_area.add_child(key_collision)
	key_area.body_entered.connect(_on_key_entered)
	key_area.body_exited.connect(_on_key_exited)
	add_child(key_area)

	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-0.85, 0, -6.85)
	add_child(door_pivot)
	var door := _box("ExitDoor", Vector3.ZERO, Vector3(1.7, 2.8, 0.16), Color(0.16, 0.13, 0.11))
	door.reparent(door_pivot)
	door.position = Vector3(0.85, 1.4, 0)
	# Subtle raised panels and brass hardware make the exit door readable up close.
	var upper_panel := _visual_box("ExitDoorUpperPanel", Vector3(0.85, 2.02, -0.095), Vector3(1.34, 1.12, 0.035), Color(0.20, 0.16, 0.13))
	upper_panel.reparent(door_pivot, false)
	var lower_panel := _visual_box("ExitDoorLowerPanel", Vector3(0.85, 0.72, -0.095), Vector3(1.34, 1.02, 0.035), Color(0.19, 0.15, 0.12))
	lower_panel.reparent(door_pivot, false)
	var handle_plate := _visual_box("ExitDoorHandlePlate", Vector3(1.48, 1.38, -0.125), Vector3(0.12, 0.28, 0.035), Color(0.42, 0.32, 0.16))
	handle_plate.reparent(door_pivot, false)
	var handle := _visual_box("ExitDoorHandle", Vector3(1.38, 1.38, -0.17), Vector3(0.22, 0.045, 0.045), Color(0.72, 0.58, 0.30))
	handle.reparent(door_pivot, false)

func _on_key_entered(body: Node3D) -> void:
	if body == player:
		near_key = true

func _on_key_exited(body: Node3D) -> void:
	if body == player:
		near_key = false

func _process(_delta: float) -> void:
	if not is_instance_valid(player) or cutscene_busy:
		return
	if is_instance_valid(key_area) and not key_found:
		var key_time := Time.get_ticks_msec() * 0.001
		key_area.position.y = 0.95 + sin(key_time * 1.7) * 0.055
		key_area.rotation.y = sin(key_time * 0.65) * 0.12
	near_bathroom = player.global_position.distance_to(Vector3(-7.1, 0.0, 2.0)) < 1.65
	near_computer = player.global_position.distance_to(Vector3(-1.05, 0.0, -4.65)) < 1.8
	near_key = player.global_position.distance_to(key_area.global_position) < 1.35 if is_instance_valid(key_area) and not key_found else false
	near_door = player.global_position.distance_to(Vector3(0, 0, -6.85)) < 2.0
	match opening_stage:
		0:
			status_label.text = "Lave o rosto no banheiro."
			prompt_label.text = "Toque em INTERAGIR para lavar o rosto" if near_bathroom else "Vá até o banheiro."
		1:
			status_label.text = "Pesquise no computador sobre o lugar do sonho."
			prompt_label.text = "Toque em INTERAGIR para pesquisar" if near_computer else "Vá até o computador."
		2:
			status_label.text = "Pegue suas chaves antes de sair."
			prompt_label.text = "Toque em INTERAGIR para pegar as chaves" if near_key else ("Encontre as chaves no quarto." if not key_found else "Vá até a porta.")
		_:
			status_label.text = "Saia do apartamento."
			prompt_label.text = "Toque em INTERAGIR para abrir a porta" if near_door else "Vá até a porta."

func try_interact() -> void:
	if cutscene_busy:
		return
	if opening_stage == 0 and near_bathroom:
		cutscene_busy = true
		opening_controller.play_face_wash(player)
		await opening_controller.cutscene_finished
		cutscene_busy = false
		opening_stage = 1
	elif opening_stage == 1 and near_computer:
		cutscene_busy = true
		opening_controller.play_research(player)
		await opening_controller.cutscene_finished
		cutscene_busy = false
		opening_stage = 2
	elif opening_stage >= 2 and near_key and not key_found:
		key_found = true
		key_area.queue_free()
		near_key = false
		opening_stage = 3
		status_label.text = "Você encontrou as chaves."
	elif opening_stage >= 3 and near_door and key_found and not door_open:
		cutscene_busy = true
		status_label.text = "Erick está abrindo a porta..."
		# Aim the hand toward the actual handle, then animate the handle and door.
		var handle := door_pivot.get_node_or_null("ExitDoorHandle") as Node3D
		if player.has_method("play_door_reach_animation") and is_instance_valid(handle):
			await player.play_door_reach_animation(handle.global_position)
		if is_instance_valid(handle):
			var handle_tween := create_tween()
			handle_tween.set_trans(Tween.TRANS_SINE)
			handle_tween.set_ease(Tween.EASE_IN_OUT)
			handle_tween.tween_property(handle, "rotation:z", deg_to_rad(-24.0), 0.16)
			await handle_tween.finished
			var handle_return := create_tween()
			handle_return.tween_property(handle, "rotation:z", 0.0, 0.18)
			await handle_return.finished
		door_open = true
		var door_tween := create_tween()
		door_tween.set_trans(Tween.TRANS_SINE)
		door_tween.set_ease(Tween.EASE_OUT)
		door_tween.tween_property(door_pivot, "rotation:y", deg_to_rad(-85.0), 0.9)
		await door_tween.finished
		cutscene_busy = false
		status_label.text = "A saída está aberta."
	elif near_door and not key_found:
		status_label.text = "A porta está trancada. Preciso das chaves."

func _build_computer_station() -> void:
	# Compact desk and monitor placed in the open bedroom/living-room passage.
	_visual_box("ResearchDesk", Vector3(-1.10, 0.78, -5.15), Vector3(1.75, 0.12, 0.82), Color(0.20, 0.14, 0.10))
	_visual_box("ResearchDeskLegA", Vector3(-1.78, 0.39, -4.86), Vector3(0.08, 0.78, 0.08), Color(0.10, 0.08, 0.07))
	_visual_box("ResearchDeskLegB", Vector3(-0.42, 0.39, -4.86), Vector3(0.08, 0.78, 0.08), Color(0.10, 0.08, 0.07))
	_visual_box("ResearchDeskLegC", Vector3(-1.78, 0.39, -5.44), Vector3(0.08, 0.78, 0.08), Color(0.10, 0.08, 0.07))
	_visual_box("ResearchDeskLegD", Vector3(-0.42, 0.39, -5.44), Vector3(0.08, 0.78, 0.08), Color(0.10, 0.08, 0.07))
	var monitor_mat := StandardMaterial3D.new()
	monitor_mat.albedo_color = Color(0.018, 0.035, 0.052)
	monitor_mat.emission_enabled = true
	monitor_mat.emission = Color(0.035, 0.10, 0.15)
	monitor_mat.emission_energy_multiplier = 0.65
	var monitor := _visual_box("ResearchMonitor", Vector3(-1.10, 1.38, -5.40), Vector3(0.92, 0.62, 0.07), Color(0.018, 0.035, 0.052))
	monitor.material_override = monitor_mat
	_visual_box("ResearchMonitorStand", Vector3(-1.10, 1.02, -5.37), Vector3(0.12, 0.28, 0.12), Color(0.12, 0.13, 0.14))
	_visual_box("ResearchKeyboard", Vector3(-1.10, 0.87, -4.98), Vector3(0.56, 0.035, 0.20), Color(0.055, 0.06, 0.065))
	_add_room_light(Vector3(-1.10, 1.65, -5.65), Color(0.32, 0.55, 0.78), 0.32, 2.6)

func set_near_door(value: bool) -> void:
	near_door = value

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
	# Everyday bedside objects: alarm clock, phone and a closed book.
	_visual_box("BedsideAlarmClockBody", Vector3(-7.57, 0.78, -3.48), Vector3(0.25, 0.18, 0.10), dark_trim)
	_visual_box("BedsideAlarmClockFace", Vector3(-7.57, 0.79, -3.422), Vector3(0.19, 0.12, 0.012), warm_white)
	_visual_box("BedsidePhone", Vector3(-7.28, 0.75, -3.62), Vector3(0.12, 0.018, 0.22), Color(0.035, 0.045, 0.055))
	_visual_box("BedsidePhoneScreen", Vector3(-7.28, 0.761, -3.62), Vector3(0.095, 0.006, 0.18), Color(0.12, 0.18, 0.20))
	_visual_box("BedsideBook", Vector3(-7.82, 0.75, -3.62), Vector3(0.28, 0.045, 0.20), Color(0.30, 0.12, 0.10))
	_visual_box("BedsideBookPages", Vector3(-7.82, 0.776, -3.62), Vector3(0.25, 0.008, 0.18), warm_white)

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

	# Dining table setting: simple plates, placemats and cutlery.
	_visual_box("DiningPlacematLeft", Vector3(2.05, 0.86, -2.0), Vector3(0.72, 0.018, 0.82), Color(0.20, 0.21, 0.20))
	_visual_box("DiningPlacematRight", Vector3(2.95, 0.86, -2.0), Vector3(0.72, 0.018, 0.82), Color(0.20, 0.21, 0.20))
	_visual_box("DiningPlateLeft", Vector3(2.05, 0.885, -2.0), Vector3(0.48, 0.025, 0.48), Color(0.72, 0.70, 0.64))
	_visual_box("DiningPlateRight", Vector3(2.95, 0.885, -2.0), Vector3(0.48, 0.025, 0.48), Color(0.72, 0.70, 0.64))
	_visual_box("DiningNapkinLeft", Vector3(1.72, 0.89, -2.0), Vector3(0.12, 0.018, 0.28), Color(0.48, 0.45, 0.39))
	_visual_box("DiningNapkinRight", Vector3(3.28, 0.89, -2.0), Vector3(0.12, 0.018, 0.28), Color(0.48, 0.45, 0.39))
	_visual_box("DiningForkLeft", Vector3(1.72, 0.91, -1.72), Vector3(0.025, 0.012, 0.24), Color(0.56, 0.57, 0.55))
	_visual_box("DiningKnifeRight", Vector3(3.28, 0.91, -1.72), Vector3(0.025, 0.012, 0.24), Color(0.56, 0.57, 0.55))
	_visual_box("DiningCenterBowl", Vector3(2.5, 0.90, -2.0), Vector3(0.30, 0.06, 0.30), Color(0.38, 0.40, 0.39))

	# Small dining-table details: condiment set and folded place cards.
	_visual_box("DiningSaltShaker", Vector3(2.38, 1.00, -2.0), Vector3(0.10, 0.18, 0.10), Color(0.78, 0.76, 0.69))
	_visual_box("DiningSaltCap", Vector3(2.38, 1.10, -2.0), Vector3(0.11, 0.025, 0.11), dark_trim)
	_visual_box("DiningPepperShaker", Vector3(2.58, 1.00, -2.0), Vector3(0.10, 0.18, 0.10), Color(0.30, 0.27, 0.23))
	_visual_box("DiningPepperCap", Vector3(2.58, 1.10, -2.0), Vector3(0.11, 0.025, 0.11), brass)
	_visual_box("DiningPlaceCardLeft", Vector3(1.55, 0.94, -2.34), Vector3(0.22, 0.012, 0.14), Color(0.78, 0.75, 0.67))
	_visual_box("DiningPlaceCardRight", Vector3(3.45, 0.94, -2.34), Vector3(0.22, 0.012, 0.14), Color(0.78, 0.75, 0.67))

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

	# Small entryway belongings make the apartment feel recently inhabited.
	_visual_box("HallKeyTray", Vector3(0.62, 0.985, 5.92), Vector3(0.34, 0.035, 0.22), Color(0.12, 0.13, 0.13))
	_visual_box("HallKeysRing", Vector3(0.60, 1.012, 5.91), Vector3(0.11, 0.018, 0.11), brass)
	_visual_box("HallKeyStem", Vector3(0.72, 1.012, 5.91), Vector3(0.18, 0.018, 0.035), brass)
	_visual_box("HallMailEnvelope", Vector3(1.18, 0.982, 5.86), Vector3(0.30, 0.025, 0.20), Color(0.62, 0.56, 0.43))
	_visual_box("HallMailFold", Vector3(1.18, 0.999, 5.86), Vector3(0.22, 0.008, 0.012), Color(0.38, 0.34, 0.28))
	_visual_box("HallSmallBowl", Vector3(1.55, 0.99, 5.96), Vector3(0.22, 0.045, 0.22), Color(0.30, 0.32, 0.32))
	_visual_box("HallConsoleDrawer", Vector3(1.0, 0.66, 5.725), Vector3(1.18, 0.24, 0.025), oak)
	_visual_box("HallConsolePull", Vector3(1.0, 0.68, 5.70), Vector3(0.22, 0.035, 0.035), brass)

	# Kitchen counter: a kettle, fruit bowl and everyday cups.
	_visual_box("KitchenKettleBase", Vector3(6.45, 1.08, -5.82), Vector3(0.34, 0.30, 0.30), Color(0.34, 0.37, 0.38))
	_visual_box("KitchenKettleLid", Vector3(6.45, 1.245, -5.82), Vector3(0.24, 0.035, 0.24), brass)
	_visual_box("KitchenKettleHandle", Vector3(6.45, 1.30, -5.82), Vector3(0.20, 0.045, 0.16), dark_trim)
	_visual_box("KitchenFruitBowl", Vector3(5.35, 1.03, -5.82), Vector3(0.48, 0.12, 0.38), Color(0.32, 0.25, 0.18))
	_visual_box("KitchenFruitApple", Vector3(5.23, 1.15, -5.82), Vector3(0.16, 0.16, 0.16), Color(0.55, 0.16, 0.12))
	_visual_box("KitchenFruitOrange", Vector3(5.43, 1.14, -5.78), Vector3(0.16, 0.15, 0.16), Color(0.72, 0.36, 0.10))
	_visual_box("KitchenCupA", Vector3(4.75, 1.05, -5.82), Vector3(0.16, 0.18, 0.16), warm_white)
	_visual_box("KitchenCupB", Vector3(4.98, 1.05, -5.82), Vector3(0.16, 0.18, 0.16), Color(0.38, 0.42, 0.43))

	# Living-room coffee table: everyday objects with restrained silhouettes.
	_visual_box("CoffeeTableCoaster", Vector3(4.18, 0.635, 3.02), Vector3(0.34, 0.025, 0.34), Color(0.22, 0.19, 0.16))
	_visual_box("CoffeeTableMugBody", Vector3(4.18, 0.72, 3.02), Vector3(0.20, 0.15, 0.20), Color(0.48, 0.45, 0.39))
	_visual_box("CoffeeTableMugTop", Vector3(4.18, 0.80, 3.02), Vector3(0.16, 0.012, 0.16), Color(0.12, 0.09, 0.07))
	_visual_box("CoffeeTableMugHandle", Vector3(4.31, 0.73, 3.02), Vector3(0.07, 0.09, 0.045), Color(0.48, 0.45, 0.39))
	_visual_box("CoffeeTableRemote", Vector3(5.18, 0.635, 3.05), Vector3(0.16, 0.035, 0.42), Color(0.045, 0.05, 0.055))
	_visual_box("CoffeeTableRemoteButtonA", Vector3(5.18, 0.657, 2.91), Vector3(0.045, 0.012, 0.045), Color(0.48, 0.16, 0.12))
	_visual_box("CoffeeTableMagazine", Vector3(5.35, 0.64, 3.52), Vector3(0.58, 0.035, 0.42), Color(0.28, 0.31, 0.32))
	_visual_box("CoffeeTableMagazineCover", Vector3(5.35, 0.662, 3.52), Vector3(0.54, 0.012, 0.38), Color(0.38, 0.27, 0.20))
	_visual_box("CoffeeTableMagazineSpine", Vector3(5.35, 0.672, 3.33), Vector3(0.54, 0.012, 0.025), Color(0.16, 0.14, 0.12))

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
	var controls := get_node_or_null("MobileControls")
	var hud := get_node_or_null("HUD")
	if controls:
		controls.visible = false
	if hud:
		hud.visible = false
	opening_controller = CanvasLayer.new()
	opening_controller.name = "OpeningSequence"
	opening_controller.set_script(load("res://scripts/opening_sequence.gd"))
	add_child(opening_controller)
	opening_controller.play(player)


func _build_exterior_view() -> void:
	# Raccoon City-inspired opening atmosphere: dense mid-rise blocks,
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
		_visual_box("RaccoonResidentialBlock_%02d" % side_index, Vector3(-5.7 if side < 0 else 5.4, 6.0, near_z), Vector3(13.5, 20.0, 6.1), brick)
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
	_visual_box("RaccoonStreetSurface", Vector3(0.0, -5.0, 0.0), Vector3(42.0, 0.25, 58.0), Color(0.075, 0.085, 0.09))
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
	_visual_box("BedDuvet", Vector3(-6.1, 0.755, -1.65), Vector3(2.62, 0.12, 1.85), Color(0.43, 0.45, 0.46))
	_visual_box("DuvetFold", Vector3(-6.1, 0.825, -2.42), Vector3(2.58, 0.045, 0.18), Color(0.51, 0.52, 0.51))
	for seam_index in range(5):
		_visual_box("DuvetStitch_%02d" % seam_index, Vector3(-7.18 + float(seam_index) * 0.54, 0.818, -1.72), Vector3(0.012, 0.012, 1.35), linen)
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


func _build_quality_pass_60() -> void:
	# Visual polish pass: layered architectural trim and small environmental details.
	# All additions are lightweight, non-colliding meshes for Android compatibility.
	var trim := Color(0.105, 0.095, 0.085)
	var warm_oak := Color(0.31, 0.22, 0.16)
	var aged_brass := Color(0.48, 0.36, 0.20)
	var fabric_dark := Color(0.16, 0.17, 0.18)

	# Continuous skirting and upper wall trim make the apartment feel constructed.
	_visual_box("BedroomSkirtingBack", Vector3(-5.5, 0.13, -6.82), Vector3(6.8, 0.16, 0.08), trim)
	_visual_box("LivingSkirtingFront", Vector3(5.2, 0.13, 6.80), Vector3(6.8, 0.16, 0.08), trim)
	_visual_box("KitchenSkirting", Vector3(4.7, 0.13, -6.78), Vector3(6.0, 0.16, 0.08), trim)
	_visual_box("BedroomCeilingCove", Vector3(-5.5, 3.25, -6.78), Vector3(6.8, 0.10, 0.10), warm_oak)
	_visual_box("LivingCeilingCove", Vector3(5.2, 3.25, 6.78), Vector3(6.8, 0.10, 0.10), warm_oak)

	# Bedside lamp, books and a framed photograph add scale and a lived-in story.
	_visual_box("BedsideLampBase", Vector3(-8.0, 1.02, -3.72), Vector3(0.28, 0.05, 0.28), aged_brass)
	_visual_box("BedsideLampStem", Vector3(-8.0, 1.18, -3.72), Vector3(0.045, 0.28, 0.045), aged_brass)
	_visual_box("BedsideLampShade", Vector3(-8.0, 1.38, -3.72), Vector3(0.34, 0.28, 0.34), Color(0.56, 0.43, 0.29))
	_visual_box("BedsideBookBottom", Vector3(-7.55, 1.01, -4.18), Vector3(0.30, 0.045, 0.22), Color(0.22, 0.12, 0.10))
	_visual_box("BedsideBookTop", Vector3(-7.55, 1.06, -4.18), Vector3(0.27, 0.045, 0.20), Color(0.34, 0.27, 0.19))
	_visual_box("BedsidePhotoFrame", Vector3(-8.0, 1.04, -4.32), Vector3(0.28, 0.34, 0.045), aged_brass)
	_visual_box("BedsidePhoto", Vector3(-8.0, 1.04, -4.29), Vector3(0.22, 0.27, 0.012), Color(0.24, 0.29, 0.30))

	# Sofa fabric gains visible panel breaks and stitched cushion edges.
	_visual_box("SofaSeatSeamFront", Vector3(5.3, 0.86, 1.83), Vector3(2.45, 0.018, 0.018), fabric_dark)
	_visual_box("SofaBackSeam", Vector3(5.3, 1.10, 0.465), Vector3(2.55, 0.018, 0.018), fabric_dark)
	_visual_box("SofaArmPanelLeft", Vector3(3.56, 0.82, 1.2), Vector3(0.025, 0.42, 0.82), Color(0.23, 0.25, 0.26))
	_visual_box("SofaArmPanelRight", Vector3(7.04, 0.82, 1.2), Vector3(0.025, 0.42, 0.82), Color(0.23, 0.25, 0.26))

	# Kitchen cabinetry receives door divisions and matching hardware.
	for cabinet_index in range(5):
		var cabinet_x := 2.55 + float(cabinet_index) * 1.08
		_visual_box("UpperCabinetSeam_%02d" % cabinet_index, Vector3(cabinet_x, 2.35, -6.405), Vector3(0.018, 1.12, 0.025), trim)
		_visual_box("UpperCabinetHandle_%02d" % cabinet_index, Vector3(cabinet_x + 0.38, 2.32, -6.37), Vector3(0.045, 0.22, 0.035), aged_brass)
		_visual_box("LowerCabinetSeam_%02d" % cabinet_index, Vector3(cabinet_x, 0.48, -5.285), Vector3(0.018, 0.78, 0.025), trim)

	# Small ceiling spots create depth without adding expensive real-time lights.
	for spot_index in range(3):
		var spot_x := 2.9 + float(spot_index) * 1.8
		_visual_box("KitchenSpotTrim_%02d" % spot_index, Vector3(spot_x, 3.285, -5.75), Vector3(0.28, 0.035, 0.28), trim)
		_visual_box("KitchenSpotLens_%02d" % spot_index, Vector3(spot_x, 3.263, -5.75), Vector3(0.19, 0.018, 0.19), Color(0.72, 0.65, 0.52))

	# More believable bathroom fittings and a defined shower threshold.
	_visual_box("ShowerThreshold", Vector3(-5.85, 0.22, 3.18), Vector3(1.65, 0.10, 0.12), Color(0.58, 0.58, 0.54))
	_visual_box("BathroomMirrorFrameTop", Vector3(-8.0, 2.47, 1.075), Vector3(1.18, 0.055, 0.055), aged_brass)
	_visual_box("BathroomMirrorFrameBottom", Vector3(-8.0, 1.23, 1.075), Vector3(1.18, 0.055, 0.055), aged_brass)
	_visual_box("BathroomMirrorFrameLeft", Vector3(-8.57, 1.85, 1.075), Vector3(0.055, 1.25, 0.055), aged_brass)
	_visual_box("BathroomMirrorFrameRight", Vector3(-7.43, 1.85, 1.075), Vector3(0.055, 1.25, 0.055), aged_brass)

	# Subtle warm practical illumination; restrained count protects mobile frame time.
	_add_room_light(Vector3(-8.0, 1.52, -3.72), Color(1.0, 0.69, 0.42), 0.18, 2.2)
	_add_room_light(Vector3(3.2, 2.65, -5.6), Color(0.92, 0.78, 0.58), 0.12, 3.2)


func _build_quality_pass_61() -> void:
	# Curtain depth pass: layered folds, hems and hardware catch the practical
	# light more naturally while keeping the geometry inexpensive on Android.
	var curtain_light := Color(0.255, 0.265, 0.275)
	var curtain_shadow := Color(0.145, 0.155, 0.165)
	var rail_metal := Color(0.16, 0.17, 0.18)
	var warm_brass := Color(0.43, 0.32, 0.18)

	# Bedroom: visible vertical folds break up the two flat curtain panels.
	for panel_index in range(2):
		var center_x := -7.18 if panel_index == 0 else -5.02
		for fold_index in range(4):
			var fold_x := center_x - 0.24 + float(fold_index) * 0.16
			var fold_color := curtain_light if fold_index % 2 == 0 else curtain_shadow
			_visual_box("BedroomCurtainFold_%02d_%02d" % [panel_index, fold_index], Vector3(fold_x, 1.95, -6.475), Vector3(0.055, 1.64, 0.035), fold_color)
		_visual_box("BedroomCurtainHem_%02d" % panel_index, Vector3(center_x, 1.105, -6.475), Vector3(0.70, 0.055, 0.045), curtain_shadow)
	_visual_box("BedroomCurtainRod", Vector3(-6.1, 2.91, -6.48), Vector3(3.35, 0.045, 0.045), rail_metal)
	_visual_box("BedroomCurtainRodCapLeft", Vector3(-7.82, 2.91, -6.48), Vector3(0.10, 0.10, 0.10), warm_brass)
	_visual_box("BedroomCurtainRodCapRight", Vector3(-4.38, 2.91, -6.48), Vector3(0.10, 0.10, 0.10), warm_brass)

	# Living room: matching folds use a slightly cooler fabric to complement
	# the blue-grey window light and the warmer interior lamps.
	for panel_index in range(2):
		var center_x := 3.72 if panel_index == 0 else 6.68
		for fold_index in range(3):
			var fold_x := center_x - 0.18 + float(fold_index) * 0.18
			var fold_color := Color(0.285, 0.285, 0.295) if fold_index % 2 == 0 else Color(0.17, 0.18, 0.19)
			_visual_box("LivingCurtainFold_%02d_%02d" % [panel_index, fold_index], Vector3(fold_x, 2.0, 6.485), Vector3(0.060, 1.68, 0.035), fold_color)
		_visual_box("LivingCurtainHem_%02d" % panel_index, Vector3(center_x, 1.105, 6.485), Vector3(0.56, 0.055, 0.045), Color(0.15, 0.16, 0.17))
	_visual_box("LivingCurtainRod", Vector3(5.2, 2.94, 6.49), Vector3(3.45, 0.045, 0.045), rail_metal)
	_visual_box("LivingCurtainRodCapLeft", Vector3(3.43, 2.94, 6.49), Vector3(0.10, 0.10, 0.10), warm_brass)
	_visual_box("LivingCurtainRodCapRight", Vector3(6.97, 2.94, 6.49), Vector3(0.10, 0.10, 0.10), warm_brass)

	# Fine inner window stops and sill shadow lines add a second architectural
	# layer around the glazing without introducing extra real-time lights.
	_visual_box("BedroomWindowInnerStopTop", Vector3(-6.1, 2.70, -6.735), Vector3(2.82, 0.035, 0.035), rail_metal)
	_visual_box("BedroomWindowInnerStopBottom", Vector3(-6.1, 1.20, -6.735), Vector3(2.82, 0.035, 0.035), rail_metal)
	_visual_box("LivingWindowInnerStopTop", Vector3(5.2, 2.74, 6.735), Vector3(2.98, 0.035, 0.035), rail_metal)
	_visual_box("LivingWindowInnerStopBottom", Vector3(5.2, 1.25, 6.735), Vector3(2.98, 0.035, 0.035), rail_metal)


func _build_quality_pass_62() -> void:
	# Architectural finish pass: restrained skirting, door casing, switches,
	# sockets and window mullions make the apartment feel less like a blockout.
	var trim := Color(0.20, 0.19, 0.17)
	var trim_highlight := Color(0.34, 0.30, 0.24)
	var socket_dark := Color(0.075, 0.080, 0.085)
	var socket_inner := Color(0.32, 0.32, 0.30)

	# Window mullions add a clear frame rhythm to the bedroom and living room.
	_visual_box("BedroomWindowMullionLeft", Vector3(-6.82, 1.96, -6.72), Vector3(0.035, 1.45, 0.035), trim)
	_visual_box("BedroomWindowMullionRight", Vector3(-5.38, 1.96, -6.72), Vector3(0.035, 1.45, 0.035), trim)
	_visual_box("BedroomWindowMullionCenter", Vector3(-6.10, 1.96, -6.72), Vector3(0.035, 1.45, 0.035), trim)
	_visual_box("LivingWindowMullionLeft", Vector3(4.48, 1.99, 6.72), Vector3(0.035, 1.48, 0.035), trim)
	_visual_box("LivingWindowMullionCenter", Vector3(5.20, 1.99, 6.72), Vector3(0.035, 1.48, 0.035), trim)
	_visual_box("LivingWindowMullionRight", Vector3(5.92, 1.99, 6.72), Vector3(0.035, 1.48, 0.035), trim)

	# Low skirting boards and a fine upper edge give the plaster walls scale.
	_visual_box("BedroomSkirtingNorth", Vector3(-5.80, 0.13, -6.30), Vector3(7.30, 0.20, 0.055), trim)
	_visual_box("BedroomSkirtingNorthEdge", Vector3(-5.80, 0.245, -6.30), Vector3(7.30, 0.025, 0.065), trim_highlight)
	_visual_box("LivingSkirtingSouth", Vector3(4.90, 0.13, 6.30), Vector3(7.20, 0.20, 0.055), trim)
	_visual_box("LivingSkirtingSouthEdge", Vector3(4.90, 0.245, 6.30), Vector3(7.20, 0.025, 0.065), trim_highlight)

	# Wall switches and outlets are simple readable details, not interactive
	# devices. Their placement stays above the floor and away from door swings.
	for switch_index in range(2):
		var sx := -3.05 + float(switch_index) * 0.42
		_visual_box("BedroomSwitchPlate_%02d" % switch_index, Vector3(sx, 1.12, -6.37), Vector3(0.14, 0.20, 0.025), socket_dark)
		_visual_box("BedroomSwitchKey_%02d" % switch_index, Vector3(sx, 1.12, -6.35), Vector3(0.045, 0.075, 0.012), socket_inner)
	_visual_box("LivingSwitchPlate", Vector3(0.65, 1.12, 6.37), Vector3(0.14, 0.20, 0.025), socket_dark)
	_visual_box("LivingSwitchKey", Vector3(0.65, 1.12, 6.35), Vector3(0.045, 0.075, 0.012), socket_inner)
	_visual_box("BedroomOutletPlate", Vector3(-4.15, 0.34, -6.37), Vector3(0.18, 0.12, 0.025), socket_dark)
	_visual_box("BedroomOutletInset", Vector3(-4.15, 0.34, -6.35), Vector3(0.12, 0.065, 0.012), socket_inner)
	_visual_box("LivingOutletPlate", Vector3(7.10, 0.34, 6.37), Vector3(0.18, 0.12, 0.025), socket_dark)
	_visual_box("LivingOutletInset", Vector3(7.10, 0.34, 6.35), Vector3(0.12, 0.065, 0.012), socket_inner)

	# Subtle door casing and threshold strips improve the transition between rooms.
	_visual_box("BedroomDoorCasingLeft", Vector3(-1.85, 1.40, -6.34), Vector3(0.11, 2.8, 0.09), trim)
	_visual_box("BedroomDoorCasingRight", Vector3(0.15, 1.40, -6.34), Vector3(0.11, 2.8, 0.09), trim)
	_visual_box("BedroomDoorCasingTop", Vector3(-0.85, 2.78, -6.34), Vector3(2.10, 0.11, 0.09), trim)
	_visual_box("BedroomThreshold", Vector3(-0.85, 0.055, -6.30), Vector3(2.0, 0.07, 0.18), trim_highlight)
	_visual_box("BathroomThresholdTrim", Vector3(-5.75, 0.06, 1.18), Vector3(1.75, 0.08, 0.16), trim_highlight)

	# Cabinet and appliance detailing: thin seams and control knobs catch light.
	_visual_box("OvenControlStrip", Vector3(3.20, 0.83, -5.235), Vector3(0.88, 0.12, 0.035), trim)
	for knob_index in range(3):
		var knob_x := 2.91 + float(knob_index) * 0.29
		_visual_box("OvenControlKnob_%02d" % knob_index, Vector3(knob_x, 0.83, -5.205), Vector3(0.075, 0.075, 0.035), trim_highlight)
	_visual_box("FridgeHandleUpper", Vector3(8.23, 1.78, -3.88), Vector3(0.045, 0.48, 0.055), trim_highlight)
	_visual_box("FridgeHandleLower", Vector3(8.23, 0.78, -3.88), Vector3(0.045, 0.48, 0.055), trim_highlight)


func _build_apartment_finish_pass() -> void:
	# Focused finish pass: functional-looking fixtures and readable construction
	# details. Avoids adding another layer of random clutter to the apartment.
	var dark_metal := Color(0.095, 0.105, 0.11)
	var brushed_steel := Color(0.38, 0.40, 0.40)
	var warm_wood := Color(0.28, 0.19, 0.13)
	var ceramic := Color(0.78, 0.77, 0.71)
	var warm_light := Color(0.78, 0.63, 0.43)

	# Living room: restrained framed artwork and visible sofa feet.
	_visual_box("LivingArtworkFrame", Vector3(3.10, 2.02, 6.79), Vector3(1.05, 0.82, 0.055), dark_metal)
	_visual_box("LivingArtworkMat", Vector3(3.10, 2.02, 6.75), Vector3(0.91, 0.68, 0.025), warm_wood)
	_visual_box("LivingArtworkCanvas", Vector3(3.10, 2.02, 6.73), Vector3(0.79, 0.56, 0.018), Color(0.28, 0.34, 0.35))
	for foot_index in range(4):
		var foot_x := 4.05 if foot_index % 2 == 0 else 6.55
		var foot_z := 0.72 if foot_index < 2 else 1.68
		_visual_box("SofaFoot_%02d" % foot_index, Vector3(foot_x, 0.16, foot_z), Vector3(0.10, 0.28, 0.10), dark_metal)

	# Kitchen: faucet and a subtle backsplash under-cabinet light strip.
	_visual_box("KitchenFaucetBase", Vector3(4.25, 1.17, -5.55), Vector3(0.16, 0.045, 0.16), brushed_steel)
	_visual_box("KitchenFaucetStem", Vector3(4.25, 1.31, -5.55), Vector3(0.045, 0.28, 0.045), brushed_steel)
	_visual_box("KitchenFaucetSpout", Vector3(4.25, 1.43, -5.70), Vector3(0.045, 0.045, 0.30), brushed_steel)
	_visual_box("KitchenUnderCabinetDiffuser", Vector3(4.7, 1.70, -6.39), Vector3(5.25, 0.025, 0.035), warm_light)

	# Bathroom: towel rail mounts, toilet roll and a small vanity light.
	_visual_box("BathroomTowelRailMountLeft", Vector3(-5.30, 1.94, 2.42), Vector3(0.08, 0.10, 0.08), brushed_steel)
	_visual_box("BathroomTowelRailMountRight", Vector3(-4.74, 1.94, 2.42), Vector3(0.08, 0.10, 0.08), brushed_steel)
	_visual_box("BathroomToiletRollHolder", Vector3(-7.50, 1.05, 4.35), Vector3(0.28, 0.045, 0.045), brushed_steel)
	_visual_box("BathroomToiletRoll", Vector3(-7.50, 1.15, 4.35), Vector3(0.18, 0.18, 0.18), ceramic)
	_visual_box("BathroomVanityLight", Vector3(-8.0, 2.58, 1.12), Vector3(0.72, 0.07, 0.07), warm_light)

	# Bedroom: a subtle bedside charging point adds a small lived-in touch.
	_visual_box("BedsideChargingBase", Vector3(-7.55, 1.015, -3.82), Vector3(0.12, 0.025, 0.12), dark_metal)


func _build_quality_pass_63() -> void:
	# Apartment lived-in detail pass: bedroom, bathroom and kitchen touchpoints.
	# Lightweight non-colliding meshes keep the added detail suitable for Android.
	var dark_wood := Color(0.105, 0.075, 0.055)
	var warm_oak := Color(0.34, 0.235, 0.155)
	var brushed_metal := Color(0.29, 0.30, 0.30)
	var linen_light := Color(0.68, 0.65, 0.59)
	var linen_shadow := Color(0.39, 0.40, 0.40)
	var tile_grout := Color(0.34, 0.35, 0.34)

	# Bedroom: layered bed construction, stitched textile edges and bedside clutter.
	_visual_box("BedBaseFrontTrim", Vector3(-6.1, 0.48, -0.56), Vector3(2.72, 0.12, 0.055), dark_wood)
	_visual_box("BedBaseSideTrimLeft", Vector3(-7.48, 0.48, -2.38), Vector3(0.055, 0.12, 3.55), dark_wood)
	_visual_box("BedBaseSideTrimRight", Vector3(-4.72, 0.48, -2.38), Vector3(0.055, 0.12, 3.55), dark_wood)
	_visual_box("HeadboardInset", Vector3(-6.1, 1.08, -4.075), Vector3(2.55, 0.72, 0.035), warm_oak)
	for panel_index in range(5):
		var panel_x := -7.12 + float(panel_index) * 0.51
		_visual_box("HeadboardVerticalPanel_%02d" % panel_index, Vector3(panel_x, 1.08, -4.045), Vector3(0.018, 0.60, 0.018), dark_wood)
	_visual_box("PillowSeamLeft", Vector3(-6.85, 0.895, -3.75), Vector3(0.82, 0.012, 0.48), linen_shadow)
	_visual_box("PillowSeamRight", Vector3(-5.35, 0.895, -3.75), Vector3(0.82, 0.012, 0.48), linen_shadow)
	for fold_index in range(6):
		var fold_x := -7.12 + float(fold_index) * 0.41
		_visual_box("DuvetSoftFold_%02d" % fold_index, Vector3(fold_x, 0.826, -1.72), Vector3(0.025, 0.018, 1.42), linen_light if fold_index % 2 == 0 else linen_shadow)
	_visual_box("BedsideDrawerSeam", Vector3(-7.59, 0.52, -3.585), Vector3(0.58, 0.018, 0.018), dark_wood)
	_visual_box("BedsideDrawerHandle", Vector3(-7.59, 0.53, -3.555), Vector3(0.18, 0.035, 0.035), brushed_metal)

	# Bathroom: tile grid, shower fittings, glass edge and practical storage.
	for tile_x_index in range(7):
		var tile_x := -8.48 + float(tile_x_index) * 0.56
		_visual_box("BathroomFloorGroutX_%02d" % tile_x_index, Vector3(tile_x, 0.055, 3.0), Vector3(0.018, 0.012, 3.62), tile_grout)
	for tile_z_index in range(7):
		var tile_z := 1.34 + float(tile_z_index) * 0.55
		_visual_box("BathroomFloorGroutZ_%02d" % tile_z_index, Vector3(-6.8, 0.055, tile_z), Vector3(3.82, 0.012, 0.018), tile_grout)
	_visual_box("ShowerGlassPanel", Vector3(-5.02, 1.48, 4.0), Vector3(0.035, 2.42, 1.42), Color(0.56, 0.68, 0.70, 0.20))
	_visual_box("ShowerGlassTopRail", Vector3(-5.02, 2.72, 4.0), Vector3(0.07, 0.055, 1.48), brushed_metal)
	_visual_box("ShowerGlassHandle", Vector3(-4.97, 1.45, 4.0), Vector3(0.10, 0.32, 0.055), warm_oak)
	_visual_box("ShowerHeadArm", Vector3(-5.18, 2.55, 3.55), Vector3(0.48, 0.045, 0.045), brushed_metal)
	_visual_box("ShowerHead", Vector3(-5.38, 2.52, 3.55), Vector3(0.24, 0.07, 0.24), brushed_metal)
	_visual_box("BathroomShelf", Vector3(-5.03, 1.92, 2.12), Vector3(0.52, 0.055, 0.22), warm_oak)
	_visual_box("BathroomBottleA", Vector3(-5.16, 2.08, 2.12), Vector3(0.12, 0.25, 0.12), Color(0.34, 0.43, 0.40))
	_visual_box("BathroomBottleB", Vector3(-4.98, 2.07, 2.12), Vector3(0.12, 0.23, 0.12), Color(0.52, 0.39, 0.28))
	_visual_box("BathroomTowelRail", Vector3(-5.02, 1.95, 2.42), Vector3(0.56, 0.035, 0.035), brushed_metal)
	_visual_box("BathroomToiletLid", Vector3(-7.0, 0.73, 4.0), Vector3(0.68, 0.10, 0.88), linen_light)

	# Kitchen: cabinet toe-kick, counter edge and subtle appliance details.
	_visual_box("KitchenToeKick", Vector3(4.7, 0.10, -5.27), Vector3(5.72, 0.16, 0.08), dark_wood)
	_visual_box("KitchenCounterFrontEdge", Vector3(4.7, 1.045, -5.245), Vector3(5.90, 0.045, 0.045), linen_light)
	for handle_index in range(5):
		var handle_x := 2.55 + float(handle_index) * 1.08
		_visual_box("LowerCabinetHandle_%02d" % handle_index, Vector3(handle_x + 0.36, 0.50, -5.265), Vector3(0.16, 0.035, 0.035), brushed_metal)
	_visual_box("KitchenSinkBasin", Vector3(4.25, 1.105, -5.82), Vector3(1.12, 0.035, 0.62), Color(0.27, 0.29, 0.29))
	_visual_box("KitchenSinkInner", Vector3(4.25, 1.126, -5.82), Vector3(0.94, 0.018, 0.44), Color(0.42, 0.44, 0.43))
	_visual_box("KitchenHob", Vector3(3.05, 1.115, -5.82), Vector3(1.05, 0.035, 0.70), Color(0.055, 0.060, 0.065))
	for burner_index in range(4):
		var burner_x := 2.78 + float(burner_index % 2) * 0.52
		var burner_z := -5.60 - float(burner_index / 2) * 0.42
		var burner := _visual_box("HobBurner_%02d" % burner_index, Vector3(burner_x, 1.14, burner_z), Vector3(0.30, 0.018, 0.30), brushed_metal)
		burner.rotation.y = deg_to_rad(0.0)
	_visual_box("FridgeLowerSeam", Vector3(7.7, 0.78, -3.925), Vector3(1.02, 0.025, 0.025), brushed_metal)
	_visual_box("FridgeControlDisplay", Vector3(7.68, 2.18, -3.925), Vector3(0.26, 0.12, 0.018), Color(0.10, 0.20, 0.22))
