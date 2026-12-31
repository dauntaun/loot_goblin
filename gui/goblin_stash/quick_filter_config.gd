class_name QuickFilterConfig
extends Control

signal filter_changed(quick_filter: String, values: Array[int])

@export var enum_string: String

var _buttons: Array[Button]


func _ready() -> void:
	for child: Button in get_children():
		_buttons.append(child)
	reset_buttons()
	for button: Button in _buttons:
		button.pressed.connect(_emit_filters_changed)


func _emit_filters_changed() -> void:
	var values := which_buttons_are_pressed()
	filter_changed.emit(enum_string, values)


func which_buttons_are_pressed() -> Array[int]:
	var pressed_buttons: Array[int]
	for index: int in _buttons.size():
		if _buttons[index].button_pressed:
			pressed_buttons.append(index)
	return pressed_buttons


func reset_buttons() -> void:
	for button: Button in _buttons:
		button.set_pressed_no_signal(false)


func add_button(button_text: String) -> void:
	var button := Button.new()
	button.text = button_text
	button.tooltip_text = button_text
	button.toggle_mode = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(button)
	_buttons.append(button)
	button.pressed.connect(_emit_filters_changed)


func is_anything_selected() -> bool:
	return not which_buttons_are_pressed().is_empty()


func remove_all_buttons() -> void:
	var emit_reset := is_anything_selected
	_buttons.clear()
	for child: Button in get_children():
		child.queue_free()
	if emit_reset:
		_emit_filters_changed()
