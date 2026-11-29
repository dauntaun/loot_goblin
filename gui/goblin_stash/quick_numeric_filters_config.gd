class_name QuickNumericFilterConfig
extends Control

signal filter_changed(expression_string: String, min_valid: bool, max_valid: bool, min_value: int, max_value: int)

@export var expression_string: String

var _min_edit: LineEdit
var _max_edit: LineEdit


func _ready() -> void:
	_min_edit = find_child("MinEdit")
	_max_edit = find_child("MaxEdit")
	
	_min_edit.text_changed.connect(_emit_filters_changed)
	_max_edit.text_changed.connect(_emit_filters_changed)


func _emit_filters_changed(_new_text: String) -> void:
	var min_valid := _min_edit.text.is_valid_int()
	var max_valid := _max_edit.text.is_valid_int()
	var min_value := _min_edit.text.to_int()
	var max_value := _max_edit.text.to_int()
	filter_changed.emit(expression_string, min_valid, max_valid, min_value, max_value)


func reset_edits() -> void:
	_min_edit.text = ""
	_max_edit.text = ""
