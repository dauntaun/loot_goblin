class_name ToggleCategoryButton
extends Button

@export var target_control: Control
@export var adjust_size: bool
@export var change_name: bool
@export var enabled_name: String

var _min_size: Vector2
var _name: String


func _ready() -> void:
	if not target_control:
		return
	toggled.connect(_toggle_visibility)
	_min_size = custom_minimum_size
	_name = text
	_toggle_visibility(button_pressed)
	target_control.visibility_changed.connect(func() -> void: set_pressed_no_signal(target_control.visible))


func _toggle_visibility(toggled_on: bool) -> void:
	target_control.visible = toggled_on
	if adjust_size:
		custom_minimum_size.x = target_control.size.x if toggled_on else _min_size.x
	if toggled_on:
		if change_name:
			text = enabled_name
			icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		text = _name
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
