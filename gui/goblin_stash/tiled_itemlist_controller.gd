class_name TiledItemListController
extends BasicItemListController

const ITEM_TOOLTIP_SCENE := preload("uid://dfqosv12wxnro")
const MASONRY_ITEM_TOOLTIP_STYLEBOX: StyleBox = preload("uid://c163oia6j5fbw")

var _container: Container
var _item_map: Dictionary[D2Item, Button]


func _init(container: Container) -> void:
	_container = container


func get_control() -> Control:
	return _container


func rebuild_display(items: Array[D2Item]) -> void:
	_item_map.clear()
	_container.get_children().map(func(x: Node) -> void: x.queue_free())
	for item: D2Item in items:
		_create_item_panel(item)


func select_all_items() -> void:
	_selected_items.clear()

	for item: D2Item in _item_map:
		_selected_items.append(item)
		_item_map[item].set_pressed_no_signal(true)

	items_selected.emit(_selected_items.duplicate())


func clear_selection() -> void:
	for button: Button in _item_map.values():
		button.set_pressed_no_signal(false)

	_selected_items.clear()


func _create_item_panel(item: D2Item) -> void:
	var tooltip: ItemTooltip = ITEM_TOOLTIP_SCENE.instantiate()
	var button := Button.new()
	var vbox := VBoxContainer.new()
	var texture_rect := TextureRect.new()
	texture_rect.texture = TxtDB.get_item_invfile(item)
	if item.is_ethereal:
		texture_rect.modulate.a = 0.5
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_item_map[item] = button
	button.toggle_mode = true
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.button_mask = MOUSE_BUTTON_MASK_LEFT
	tooltip.add_child(button)
	tooltip.move_child(button, 0)
	button.toggled.connect(_on_item_tooltip_pressed.bind(item, button))
	button.gui_input.connect(_monitor_double_click)
	_container.add_child(tooltip)
	vbox.add_child(texture_rect)
	tooltip.add_child(vbox)
	tooltip.label.reparent(vbox)
	tooltip.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	tooltip.set_compact_tooltip(true)
	tooltip.update_tooltip(item)
	tooltip.custom_minimum_size.y = 100
	tooltip.mouse_filter = Control.MOUSE_FILTER_PASS
	button.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
	if item.is_transfer_pending:
		var new_stylebox_normal := StyleBoxFlat.new()
		new_stylebox_normal.bg_color = Color.TRANSPARENT
		new_stylebox_normal.border_width_top = 2
		new_stylebox_normal.border_width_bottom = 2
		new_stylebox_normal.border_width_left = 2
		new_stylebox_normal.border_width_right = 2
		new_stylebox_normal.content_margin_bottom = 2
		new_stylebox_normal.content_margin_top = 2
		new_stylebox_normal.content_margin_left = 2
		new_stylebox_normal.content_margin_right = 2
		new_stylebox_normal.border_color = ItemTree.ROW_OUTLINE_COLOR
		tooltip.add_theme_stylebox_override("panel", new_stylebox_normal)


func clear_custom_draw() -> void:
	var empty := StyleBoxEmpty.new()
	for tooltip: ItemTooltip in _container.get_children():
		tooltip.add_theme_stylebox_override("panel", empty)


func _monitor_double_click(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			double_clicked.emit()


func _on_item_tooltip_pressed(_toggled: bool, item: D2Item, button: Button) -> void:
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT):
		if item in _selected_items:
			_selected_items.erase(item)
			button.set_pressed_no_signal(false)
		else:
			_selected_items.append(item)
	else:
		_selected_items.clear()
		_selected_items.append(item)

		for selected_item: D2Item in _item_map:
			_item_map[selected_item].set_pressed_no_signal(selected_item == item)

	items_selected.emit(_selected_items.duplicate())
