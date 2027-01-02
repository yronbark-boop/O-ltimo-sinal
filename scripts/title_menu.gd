extends CanvasLayer

const SAVE = preload("res://scripts/save_game.gd")

var game_root: Node
var backdrop: Control

class CinematicBackdrop extends Control:
	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.012, 0.016, 0.022))
		# Distant mountain and ruined-village silhouettes.
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, s.y * 0.58), Vector2(s.x * 0.17, s.y * 0.43),
			Vector2(s.x * 0.31, s.y * 0.56), Vector2(s.x * 0.48, s.y * 0.39),
			Vector2(s.x * 0.66, s.y * 0.57), Vector2(s.x * 0.84, s.y * 0.42),
			Vector2(s.x, s.y * 0.55), Vector2(s.x, s.y), Vector2(0, s.y)
		]), Color(0.035, 0.045, 0.052))
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, s.y * 0.77), Vector2(s.x * 0.18, s.y * 0.68),
			Vector2(s.x * 0.35, s.y * 0.76), Vector2(s.x * 0.55, s.y * 0.64),
			Vector2(s.x * 0.78, s.y * 0.75), Vector2(s.x, s.y * 0.66),
			Vector2(s.x, s.y), Vector2(0, s.y)
		]), Color(0.018, 0.024, 0.029))
		# Cold atmospheric haze.
		for i in range(7):
			var y := s.y * (0.48 + float(i) * 0.055)
			draw_line(Vector2(0, y), Vector2(s.x, y - s.y * 0.025), Color(0.42, 0.45, 0.44, 0.035), 28.0)
		# Original "signal" sigil: broken rings crossed by a vertical pulse.
		var center := Vector2(s.x * 0.76, s.y * 0.43)
		var gold := Color(0.62, 0.49, 0.29, 0.78)
		draw_arc(center, s.y * 0.19, -2.72, 2.62, 72, Color(0.46, 0.39, 0.28, 0.55), 2.0, true)
		draw_arc(center, s.y * 0.145, -2.35, 2.25, 64, gold, 1.7, true)
		draw_line(center + Vector2(0, -s.y * 0.25), center + Vector2(0, s.y * 0.25), gold, 2.2)
		draw_line(center + Vector2(-s.y * 0.105, -s.y * 0.11), center + Vector2(s.y * 0.105, s.y * 0.11), gold, 1.8)
		draw_line(center + Vector2(s.y * 0.105, -s.y * 0.11), center + Vector2(-s.y * 0.105, s.y * 0.11), gold, 1.8)
		draw_circle(center, 4.0, Color(0.82, 0.66, 0.39, 0.9))
		# Vignette-like side bands.
		draw_rect(Rect2(Vector2.ZERO, Vector2(s.x * 0.42, s.y)), Color(0.008, 0.011, 0.016, 0.52))
		draw_rect(Rect2(Vector2(s.x * 0.91, 0), Vector2(s.x * 0.09, s.y)), Color(0.008, 0.011, 0.016, 0.25))

func open(root: Node) -> void:
	game_root = root
	var screen := Control.new()
	screen.name = "TitleScreen"
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(screen)

	backdrop = CinematicBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(backdrop)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.008, 0.012, 0.20)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)

	var content := VBoxContainer.new()
	content.anchor_left = 0.08
	content.anchor_right = 0.92
	content.anchor_top = 0.05
	content.anchor_bottom = 0.92
	content.offset_left = 0
	content.offset_right = 0
	content.custom_minimum_size = Vector2(0, 0)
	content.add_theme_constant_override("separation", 10)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	screen.add_child(content)

	var eyebrow := Label.new()
	eyebrow.text = "UMA HISTÓRIA DE DESAPARECIMENTO"
	eyebrow.add_theme_font_size_override("font_size", 13)
	eyebrow.add_theme_color_override("font_color", Color(0.65, 0.58, 0.45))
	content.add_child(eyebrow)

	var title := Label.new()
	title.text = "O ÚLTIMO\nSINAL"
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "UM ANO DEPOIS..."
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.66, 0.63, 0.57))
	content.add_child(subtitle)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(230, 1)
	divider.color = Color(0.55, 0.43, 0.27, 0.8)
	content.add_child(divider)

	var has_save := not SAVE.read().is_empty()
	if has_save:
		var resume := _make_button("CONTINUAR", true)
		resume.pressed.connect(_continue_game)
		content.add_child(resume)

	var start := _make_button("NOVO JOGO", not has_save)
	start.pressed.connect(_ask_new_game.bind(has_save))
	content.add_child(start)

	var settings := _make_button("CONFIGURAÇÕES")
	settings.pressed.connect(_show_settings)
	content.add_child(settings)

	var credits := _make_button("CRÉDITOS")
	credits.pressed.connect(_show_credits)
	content.add_child(credits)

	var footer := Label.new()
	footer.text = "UMA VERDADE ENTERRADA NUNCA DESAPARECE."
	footer.add_theme_font_size_override("font_size", 10)
	footer.add_theme_color_override("font_color", Color(0.43, 0.44, 0.43))
	footer.position = Vector2(64, 0)
	footer.anchor_top = 0.93
	footer.anchor_bottom = 0.93
	screen.add_child(footer)

func _make_button(caption: String, selected := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(270, 48)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 17)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.043, 0.047, 0.78) if selected else Color(0.015, 0.02, 0.025, 0.45)
	normal.border_width_left = 2 if selected else 1
	normal.border_color = Color(0.62, 0.48, 0.28, 0.9) if selected else Color(0.32, 0.34, 0.34, 0.55)
	normal.content_margin_left = 18
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.12, 0.10, 0.075, 0.92)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", Color(0.88, 0.84, 0.75))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.72))
	return button

func _ask_new_game(has_save: bool) -> void:
	if not has_save:
		_start_game()
		return
	var panel := _open_panel("COMEÇAR DE NOVO?")
	var note := Label.new()
	note.text = "O progresso salvo será substituído."
	panel.add_child(note)
	var yes := _make_button("SIM, NOVO JOGO", true)
	yes.pressed.connect(_start_game)
	panel.add_child(yes)
	_add_back(panel, "CANCELAR")

func _start_game() -> void:
	queue_free()
	game_root.call_deferred("start_new_game")

func _continue_game() -> void:
	queue_free()
	game_root.call_deferred("continue_game")

## Painéis desenhados na própria tela (janelas do sistema ficam minúsculas no celular).
func _open_panel(heading: String) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.004, 0.008, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(460, 0)
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	var title := Label.new()
	title.text = heading
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.86, 0.80, 0.66))
	column.add_child(title)
	return column

func _add_back(column: VBoxContainer, caption := "VOLTAR") -> void:
	var back := _make_button(caption)
	back.pressed.connect(func():
		game_root.save_settings()
		column.get_parent().get_parent().queue_free())
	column.add_child(back)

func _add_slider(column: VBoxContainer, caption: String, from: float, to: float, value: float, changed: Callable) -> void:
	var label := Label.new()
	label.text = caption
	column.add_child(label)
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(460, 44)
	slider.value_changed.connect(changed)
	column.add_child(slider)

func _show_settings() -> void:
	var panel := _open_panel("CONFIGURAÇÕES")
	var bus := AudioServer.get_bus_index("Master")
	_add_slider(panel, "Volume geral", 0.0, 1.0, db_to_linear(AudioServer.get_bus_volume_db(bus)),
		func(v: float): AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001))))
	_add_slider(panel, "Sensibilidade da câmera", 0.4, 2.0, game_root.player.look_sensitivity,
		func(v: float): game_root.player.look_sensitivity = v)
	var quality := _make_button("")
	var caption := func(): quality.text = "GRÁFICOS: " + ("LEVE" if game_root.light_mode else "ALTOS")
	caption.call()
	quality.pressed.connect(func():
		game_root.apply_quality(not game_root.light_mode)
		caption.call())
	panel.add_child(quality)
	_add_back(panel)

func _show_credits() -> void:
	var panel := _open_panel("O ÚLTIMO SINAL")
	var text := Label.new()
	text.text = "Uma experiência original de terror e mistério.\nDesenvolvimento em andamento.\n\nPersonagens: base MakeHuman (CC0). Vozes provisórias: Kokoro (Apache 2.0).\nMotor: Godot Engine (licença MIT)."
	panel.add_child(text)
	_add_back(panel)
