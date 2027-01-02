extends CanvasLayer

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
	content.anchor_top = 0.20
	content.anchor_bottom = 0.82
	content.offset_left = 0
	content.offset_right = 0
	content.custom_minimum_size = Vector2(0, 0)
	content.add_theme_constant_override("separation", 15)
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

	var start := _make_button("NOVO JOGO", true)
	start.pressed.connect(_start_game)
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

	# Soft entrance keeps the menu cinematic without delaying input.
	content.modulate.a = 0.0
	content.position.y += 14.0
	var entrance := create_tween()
	entrance.set_parallel(true)
	entrance.tween_property(content, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	entrance.tween_property(content, "position:y", content.position.y - 14.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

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

	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.18, 0.14, 0.085, 0.96)
	pressed.border_color = Color(0.86, 0.68, 0.38, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)
	button.focus_mode = Control.FOCUS_NONE
	var hover := normal.duplicate()
	hover.bg_color = Color(0.12, 0.10, 0.075, 0.92)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", Color(0.88, 0.84, 0.75))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.72))
	return button

func _start_game() -> void:
	queue_free()
	game_root.call_deferred("_start_opening_sequence")

func _show_settings() -> void:
	var dialog := Window.new()
	dialog.title = "CONFIGURAÇÕES"
	dialog.size = Vector2i(430, 210)
	dialog.min_size = Vector2i(360, 190)
	dialog.transient = true
	dialog.exclusive = true
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 12)
	layout.add_theme_constant_override("margin_left", 22)
	layout.add_theme_constant_override("margin_right", 22)
	layout.add_theme_constant_override("margin_top", 18)
	layout.add_theme_constant_override("margin_bottom", 18)
	dialog.add_child(layout)
	var heading := Label.new()
	heading.text = "VOLUME GERAL"
	heading.add_theme_color_override("font_color", Color(0.82, 0.78, 0.69))
	layout.add_child(heading)
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 100.0
	volume.step = 1.0
	var master_bus := AudioServer.get_bus_index("Master")
	volume.value = db_to_linear(AudioServer.get_bus_volume_db(master_bus)) * 100.0 if master_bus >= 0 else 80.0
	volume.value_changed.connect(_set_master_volume)
	layout.add_child(volume)
	var note := Label.new()
	note.text = "As opções de legenda e qualidade gráfica serão adicionadas quando esses sistemas estiverem integrados."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.58, 0.60, 0.60))
	layout.add_child(note)
	add_child(dialog)
	dialog.popup_centered()

func _set_master_volume(value: float) -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(value / 100.0, 0.0001)))

func _show_credits() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "O ÚLTIMO SINAL"
	dialog.dialog_text = "Uma experiência original de terror e mistério.\nDesenvolvimento em andamento."
	add_child(dialog)
	dialog.popup_centered()
