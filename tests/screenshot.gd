extends SceneTree
## Capturas para revisão visual (rodar com xvfb-run e --rendering-driver opengl3).
var main: Node

func _initialize() -> void:
	_run()

func _wait(s: float) -> void:
	# sem desenhar enquanto espera (renderização por software é lenta); requer --fixed-fps 20
	RenderingServer.render_loop_enabled = false
	for i in int(s * 20):
		await process_frame

func _shot(name: String) -> void:
	await _wait(0.5)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func _view(pos: Vector3, yaw: float, pitch := -16.0) -> void:
	var p = main.player
	p.global_position = pos
	p.rotation.y = deg_to_rad(yaw)
	p.yaw = deg_to_rad(yaw)
	p.pitch = deg_to_rad(pitch)
	p.snap_camera()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	DirAccess.remove_absolute("user://savegame.cfg")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(1.0)
	await _shot("menu")
	main.get_node("TitleMenu").queue_free()
	main.start_new_game()
	await _wait(3.0)
	await _shot("sonho")
	RenderingServer.render_loop_enabled = false
	var seq_wait := 0
	while main.player.character_visual.top_level == false and seq_wait < 900:
		await process_frame
		seq_wait += 1
	await _wait(1.0)
	await _shot("deitado")
	await _wait(2.2)
	await _shot("sentado")
	RenderingServer.render_loop_enabled = false
	while not main.playing:
		await process_frame
	await _shot("jogo")
	print("draw calls: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_view(Vector3(1, 0, 2), 0)
	await _shot("sala_cozinha")
	print("draw calls: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_view(Vector3(1, 0, 0), -130)
	await _shot("sala_sofa")
	_view(Vector3(-6.8, 0, 6.3), 0)
	await _shot("banheiro")
	_view(Vector3(0.5, 0, -2), 180, -6)
	await _shot("frente_erick_a")
	# close do rosto e da roupa
	var cam := Camera3D.new()
	main.add_child(cam)
	main.player.global_position = Vector3(1, 0, 1.5)
	main.player.rotation.y = 0
	main.controls.visible = false
	main.hud.visible = false
	cam.look_at_from_position(Vector3(1.5, 1.35, -0.5), Vector3(1, 0.95, 1.5))
	cam.fov = 55
	cam.current = true
	await _shot("erick_frente")
	cam.look_at_from_position(Vector3(1.25, 1.72, 0.8), Vector3(1, 1.63, 1.5))
	await _shot("erick_rosto")
	cam.look_at_from_position(Vector3(3.2, 1.2, 1.5), Vector3(1, 0.9, 1.5))
	main.player.set_physics_process(false)
	for i in 14:
		main.player.character_visual.animate(0.05, Vector3(0, 0, -1.7))
	await _shot("erick_andando")
	quit()
