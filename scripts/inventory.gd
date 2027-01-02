extends CanvasLayer

const CAPACITY := 12
const GOLD := Color(0.78, 0.64, 0.36)
const TEXT := Color(0.91, 0.90, 0.85)
var items: Array[Dictionary] = []
var inventory_panel: PanelContainer
var item_list: VBoxContainer
var count_label: Label
var opened := false
var key_was_found := false

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_interface()

func _process(_delta: float) -> void:
	var main := get_tree().current_scene
	if is_instance_valid(main) and "key_found" in main and main.key_found and not key_was_found:
		key_was_found = true
		add_item("Chaves do apartamento", "Chaves", "Abrem a porta de saída do apartamento.", 1)
	if Input.is_action_just_pressed("inventory"):
		toggle_inventory()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		toggle_inventory()
		get_viewport().set_input_as_handled()

func _build_interface() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var open_button := Button.new()
	open_button.name = "InventoryButton"
	open_button.text = "INVENTÁRIO"
	open_button.custom_minimum_size = Vector2(142, 48)
	open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	open_button.position = Vector2(-162, 20)
	open_button.add_theme_font_size_override("font_size", 15)
	_style_button(open_button)
	open_button.pressed.connect(toggle_inventory)
	root.add_child(open_button)

	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inventory_panel.offset_left = -260
	inventory_panel.offset_top = -230
	inventory_panel.offset_right = 260
	inventory_panel.offset_bottom = 230
	inventory_panel.visible = false
	inventory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.024, 0.031, 0.97)
	panel_style.border_color = GOLD
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	inventory_panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(inventory_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	inventory_panel.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "INVENTÁRIO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", GOLD)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "FECHAR"
	close_button.custom_minimum_size = Vector2(90, 38)
	_style_button(close_button)
	close_button.pressed.connect(toggle_inventory)
	header.add_child(close_button)

	count_label = Label.new()
	count_label.add_theme_color_override("font_color", TEXT)
	column.add_child(count_label)

	var separator := HSeparator.new()
	column.add_child(separator)

	var categories := Label.new()
	categories.text = "ARMAS     |     CURA     |     CHAVES     |     DOCUMENTOS     |     OBJETOS"
	categories.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	categories.add_theme_font_size_override("font_size", 12)
	categories.add_theme_color_override("font_color", GOLD)
	column.add_child(categories)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 275)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	item_list = VBoxContainer.new()
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_list.add_theme_constant_override("separation", 7)
	scroll.add_child(item_list)
	_refresh()

func _style_button(button: Button) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.052, 0.94)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	button.add_theme_stylebox_override("normal", style)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.15, 0.12, 0.075, 0.98)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.focus_mode = Control.FOCUS_NONE

func toggle_inventory() -> void:
	if not is_instance_valid(inventory_panel):
		return
	opened = not opened
	inventory_panel.visible = opened
	if opened:
		_refresh()

func add_item(item_name: String, category: String, description: String, quantity: int = 1) -> bool:
	for item in items:
		if item.name == item_name:
			item.quantity += quantity
			_refresh()
			return true
	if items.size() >= CAPACITY:
		return false
	items.append({"name": item_name, "category": category, "description": description, "quantity": quantity})
	_refresh()
	return true

func remove_item(item_name: String, quantity: int = 1) -> bool:
	for index in range(items.size()):
		if items[index].name == item_name:
			items[index].quantity -= quantity
			if items[index].quantity <= 0:
				items.remove_at(index)
			_refresh()
			return true
	return false

func _refresh() -> void:
	if not is_instance_valid(item_list):
		return
	count_label.text = "ESPAÇOS OCUPADOS: %d / %d" % [items.size(), CAPACITY]
	for child in item_list.get_children():
		child.queue_free()
	if items.is_empty():
		var empty := Label.new()
		empty.text = "Nenhum item encontrado."
		empty.add_theme_color_override("font_color", Color(0.65, 0.67, 0.68))
		item_list.add_child(empty)
		return
	for item in items:
		var card := PanelContainer.new()
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.055, 0.065, 0.072, 0.96)
		card_style.border_color = Color(0.30, 0.28, 0.22)
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(6)
		card_style.content_margin_left = 12
		card_style.content_margin_right = 12
		card_style.content_margin_top = 8
		card_style.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", card_style)
		item_list.add_child(card)
		var details := VBoxContainer.new()
		card.add_child(details)
		var heading := Label.new()
		heading.text = "%s  ×%d" % [item.name, item.quantity]
		heading.add_theme_color_override("font_color", GOLD)
		heading.add_theme_font_size_override("font_size", 16)
		details.add_child(heading)
		var category := Label.new()
		category.text = item.category
		category.add_theme_font_size_override("font_size", 11)
		category.add_theme_color_override("font_color", Color(0.68, 0.70, 0.70))
		details.add_child(category)
		var description := Label.new()
		description.text = item.description
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_color_override("font_color", TEXT)
		details.add_child(description)
