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
