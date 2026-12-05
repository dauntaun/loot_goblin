class_name QuickFiltersGUI
extends Control

signal quick_filter_changed(quick_filter: String, values: Array[int])
signal numeric_filter_changed(keyword: String, min_valid: bool, max_valid: bool, min_value: int, max_value: int)
signal quick_filter_reset

@export var reset_button: Button

var _filters: Array[QuickFilterConfig]
var _numeric_filters: Array[QuickNumericFilterConfig]
var _active_filter_count: Dictionary[String, int]


func _ready() -> void:
	if reset_button:
		reset_button.hide()
		reset_button.pressed.connect(reset_all_filters)
	
	_filters.assign(find_children("", "QuickFilterConfig"))
	for filter: QuickFilterConfig in _filters:
		filter.filter_changed.connect(_update_filters)
	
	_numeric_filters.assign(find_children("", "QuickNumericFilterConfig"))
	for filter: QuickNumericFilterConfig in _numeric_filters:
		filter.filter_changed.connect(_update_numeric_filters)


func _update_filters(enum_string: String, values: Array[int]) -> void:
	_active_filter_count[enum_string] = values.size()
	_update_reset_button()
	quick_filter_changed.emit(enum_string, values)


func _update_numeric_filters(keyword: String, min_valid: bool, max_valid: bool, min_value: int, max_value: int) -> void:
	if min_valid or max_valid:
		_active_filter_count[keyword] = 1
	else:
		_active_filter_count[keyword] = 0
	_update_reset_button()
	numeric_filter_changed.emit(keyword, min_valid, max_valid, min_value, max_value)


func _get_active_filter_count() -> int:
	var count := 0
	for filter_count: int in _active_filter_count.values():
		count += filter_count
	return count


func _update_reset_button() -> void:
	var filter_count := _get_active_filter_count()
	if filter_count == 0:
		reset_button.hide()
	else:
		reset_button.show()
		reset_button.text = "Reset (%d filters)" % filter_count


func reset_all_filters() -> void:
	for filter: QuickFilterConfig in _filters:
		filter.reset_buttons()
	for filter: QuickNumericFilterConfig in _numeric_filters:
		filter.reset_edits()
	_active_filter_count.clear()
	reset_button.hide()
	quick_filter_reset.emit()
