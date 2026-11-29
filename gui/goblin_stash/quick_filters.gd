class_name QuickFiltersGUI
extends Control

signal quick_filter_changed(quick_filter: String, values: Array[int])
#signal numeric_filter_changed(numeric_expression: String)
signal quick_filter_reset

@export var reset_button: Button

var _filters: Array[QuickFilterConfig]
var _active_filter_count: Dictionary[String, int]


func _ready() -> void:
	if reset_button:
		reset_button.hide()
		reset_button.pressed.connect(reset_all_filters)
	
	_filters.assign(find_children("", "QuickFilterConfig"))
	for filter: QuickFilterConfig in _filters:
		filter.filter_changed.connect(_update_filters)


func _update_filters(enum_string: String, values: Array[int]) -> void:
	_active_filter_count[enum_string] = values.size()
	if reset_button:
		var filter_count := _get_active_filter_count()
		if filter_count == 0:
			reset_button.hide()
		else:
			reset_button.show()
			reset_button.text = "Reset (%d filters)" % filter_count
	
	quick_filter_changed.emit(enum_string, values)


func _get_active_filter_count() -> int:
	var count := 0
	for filter_count: int in _active_filter_count.values():
		count += filter_count
	return count


func reset_all_filters() -> void:
	for filter: QuickFilterConfig in _filters:
		filter.reset_buttons()
	_active_filter_count.clear()
	reset_button.hide()
	quick_filter_reset.emit()
