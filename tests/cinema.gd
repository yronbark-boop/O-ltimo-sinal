extends SceneTree
## Capturas da abertura em instantes escolhidos (xvfb-run, opengl3, --fixed-fps 20).
const TIMES := [2.0, 7.0, 12.0, 18.0, 23.5, 27.0, 32.0, 37.8, 44.5, 47.0, 50.5, 54.5, 57.5, 61.0]

func _initialize() -> void:
	_run()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/cine")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 3:
		await process_frame
	main.get_node("TitleMenu").queue_free()
	main.start_new_game()
	var opening: Node = main.get_children().filter(func(n): return n.has_method("finish")).front()
	for at in TIMES:
		if not is_instance_valid(opening):
			break
		RenderingServer.render_loop_enabled = false
		while is_instance_valid(opening) and opening.t < at - 0.2:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/cine/%05.1f.png" % at)
		print(at, " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
