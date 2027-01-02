extends CanvasLayer
## Analógico à esquerda, câmera arrastando à direita e botão de interação,
## todos com multitoque (dá para andar, olhar e interagir ao mesmo tempo).

const STICK_RADIUS := 105.0

signal pause_requested

var move_vector := Vector2.ZERO
var can_interact := false
var pad: Control
var _stick_finger := -1
var _look_finger := -1
var _interact_finger := -1
var _origin := Vector2.ZERO

func _ready() -> void:
	pad = Control.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)
	visibility_changed.connect(release_all)

func release_all() -> void:
	_stick_finger = -1
	_look_finger = -1
	_interact_finger = -1
	move_vector = Vector2.ZERO

func interact_center() -> Vector2:
	return pad.size - Vector2(140, 150)

func pause_rect() -> Rect2:
	return Rect2(pad.size.x - 92, 18, 72, 60)

func get_move_vector() -> Vector2:
	return move_vector

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if pause_rect().grow(8).has_point(event.position):
				pause_requested.emit()
			elif event.position.distance_to(interact_center()) < 85.0:
				_interact_finger = event.index
				_interact()
			elif event.position.x < pad.size.x * 0.45:
				_stick_finger = event.index
				_origin = event.position
			else:
				_look_finger = event.index
		else:
			if event.index == _stick_finger:
				_stick_finger = -1
				move_vector = Vector2.ZERO
			if event.index == _look_finger:
				_look_finger = -1
			if event.index == _interact_finger:
				_interact_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			var v: Vector2 = (event.position - _origin) / STICK_RADIUS
			move_vector = v.limit_length(1.0) if v.length() > 0.15 else Vector2.ZERO
		elif event.index == _look_finger:
			var player := get_parent().get_node_or_null("Erick")
			if player:
				player.look(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			_interact()
		elif event.physical_keycode == KEY_ESCAPE:
			pause_requested.emit()

func _interact() -> void:
	var main := get_parent()
	if main and main.has_method("try_interact"):
		main.try_interact()

func _process(_delta: float) -> void:
	if visible:
		pad.queue_redraw()

func _draw_pad() -> void:
	var font := pad.get_theme_default_font()
	var base := _origin if _stick_finger >= 0 else Vector2(160, pad.size.y - 150)
	var ink := Color(0.86, 0.82, 0.72)
	pad.draw_circle(base, STICK_RADIUS, Color(0, 0, 0, 0.22))
	pad.draw_arc(base, STICK_RADIUS, 0, TAU, 64, Color(ink, 0.30), 2.0, true)
	pad.draw_circle(base + move_vector * STICK_RADIUS * 0.72, 40, Color(ink, 0.34))
	var c := interact_center()
	var alpha := 0.95 if can_interact else 0.30
	pad.draw_circle(c, 70, Color(0.10, 0.08, 0.05, 0.75 if _interact_finger >= 0 else 0.40))
	pad.draw_arc(c, 70, 0, TAU, 64, Color(0.72, 0.56, 0.32, alpha), 3.0 if can_interact else 1.5, true)
	pad.draw_string(font, c + Vector2(-70, 6), "INTERAGIR", HORIZONTAL_ALIGNMENT_CENTER, 140, 17, Color(ink, alpha))
	var p := pause_rect()
	pad.draw_rect(p, Color(0, 0, 0, 0.35))
	for x in [26.0, 41.0]:
		pad.draw_rect(Rect2(p.position + Vector2(x, 19), Vector2(6, 22)), Color(ink, 0.8))
