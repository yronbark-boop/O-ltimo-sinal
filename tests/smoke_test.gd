extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/smoke_test.gd

var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASSOU  " if ok else "FALHOU  ") + what)
	if not ok:
		failures += 1

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Anda até um ponto usando o analógico (respeita as colisões).
func _walk(main: Node, to: Vector3, seconds := 8.0) -> bool:
	var p: CharacterBody3D = main.player
	for i in int(seconds * 60):
		var d := to - p.global_position
		d.y = 0
		if d.length() < 0.25:
			break
		var v := d.normalized().rotated(Vector3.UP, -p.yaw) * 0.8
		main.controls.move_vector = Vector2(v.x, v.z)
		await physics_frame
	main.controls.move_vector = Vector2.ZERO
	await _frames(20)
	return Vector2(p.global_position.x - to.x, p.global_position.z - to.z).length() < 0.5

func _initialize() -> void:
	_run()

func _run() -> void:
	DirAccess.remove_absolute("user://savegame.cfg")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(5)
	var menu := main.get_node_or_null("TitleMenu")
	check(menu != null and menu.get_child_count() > 0, "menu principal abre")
	check(not main.controls.visible, "controles escondidos no menu")
	if menu:
		menu.queue_free()
	main.apply_quality(true)
	main.start_new_game()
	await _frames(120)
	main.get_children().filter(func(n): return n.has_method("finish")).front().finish()
	await _frames(10)
	check(main.playing and root.scaling_3d_scale < 1.0, "abertura funciona no modo leve")
	main.playing = false
	main.apply_quality(false)
	# pular a abertura já no sonho também deixa tudo no lugar
	main.start_new_game()
	await _frames(200)
	var opening: Node = main.get_children().filter(func(n): return n.has_method("finish")).front()
	check(not main.playing and not main.controls.visible, "sem controle durante o sonho")
	opening.finish()
	await _frames(30)
	check(main.playing and main.player.visible and main.player.camera.current, "pular a abertura funciona")
	main.playing = false
	main.start_new_game()
	var granted_at := -1.0
	var seconds := 0.0
	while seconds < 75.0:
		await process_frame
		seconds += 1.0 / 60.0
		if main.playing:
			granted_at = seconds
			break
	check(granted_at > 55.0, "controle só depois de Erick levantar (%.1f s)" % granted_at)
	await _frames(30)
	var p: CharacterBody3D = main.player
	check(p.is_on_floor() and p.global_position.y < 0.1, "Erick em pé no chão ao lado da cama")

	var steps := [0]
	p.character_visual.stepped.connect(func(_s): steps[0] += 1)
	var start := p.global_position
	main.controls.move_vector = Vector2(0, -0.8)
	await _frames(20)
	var moved := p.global_position - start
	var forward := -p.global_basis.z
	main.controls.move_vector = Vector2.ZERO
	check(moved.length() > 0.2 and forward.dot(moved.normalized()) > 0.8, "Erick anda de frente, não de costas")
	await _frames(30)
	check(Vector2(p.velocity.x, p.velocity.z).length() < 0.05, "para sem deslizar")

	# não atravessa a porta trancada nem as janelas
	for target in [[Vector3(1.2, 0, -6.2), Vector3(1.2, 0, -9.0), "ao lado da porta"],
			[Vector3(0, 0, -6.2), Vector3(0, 0, -9.0), "porta trancada"]]:
		p.global_position = target[0]
		await _frames(5)
		await _walk(main, target[1], 3.0)
		check(p.global_position.z > -7.0, "não atravessa: " + target[2])
	p.global_position = Vector3(5.2, 0, 5.0)
	await _frames(5)
	await _walk(main, Vector3(5.2, 0, 9.0), 3.0)
	check(p.global_position.z < 7.0, "não atravessa: janela da sala")

	# caminho real: quarto -> chaves -> sala -> porta -> saída
	p.global_position = Vector3(-4.2, 0, -2.0)
	await _frames(10)
	var route_ok := true
	for point in [Vector3(-4.2, 0, 0.3), Vector3(-8.3, 0, 0.3), Vector3(-8.3, 0, -3.2)]:
		route_ok = await _walk(main, point) and route_ok
	check(route_ok, "caminho livre até o criado-mudo")
	check(steps[0] >= 4, "passos soam ao andar (%d)" % steps[0])
	check(main.near_key, "chaves alcançáveis")
	main.try_interact()
	check(main.key_found, "pega as chaves")
	AudioServer.set_bus_volume_db(0, linear_to_db(0.5))
	main.save_settings()
	AudioServer.set_bus_volume_db(0, 0.0)
	main._load_settings()
	check(absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.5) < 0.01, "configurações salvas")
	DirAccess.remove_absolute("user://settings.cfg")
	route_ok = true
	for point in [Vector3(-8.3, 0, 0.3), Vector3(-1.0, 0, 0.2), Vector3(0.2, 0, -3.0), Vector3(0.2, 0, -5.9)]:
		route_ok = await _walk(main, point) and route_ok
	check(route_ok, "passa pela porta do quarto até a saída")
	main.try_interact()
	await create_timer(1.5).timeout
	check(main.door_open, "porta abre")
	check(await _walk(main, Vector3(0.1, 0, -10.0), 6.0), "sai pela porta aberta")

	main.save_progress()
	var data: Dictionary = load("res://scripts/save_game.gd").read()
	check(data.get("key_found", false) and data.get("door_open", false), "progresso salvo")

	p.global_position = Vector3(-6.8, 0, 6.0)
	await _frames(5)
	check(await _walk(main, Vector3(-6.8, 0, 3.0), 6.0), "entra no banheiro")
	print("FALHAS: %d" % failures)
	DirAccess.remove_absolute("user://savegame.cfg")
	quit(1 if failures else 0)
