@tool
class_name PageControls
extends Control

signal page_changed

@export var display_item_count: bool = true:
	set(new):
		display_item_count = new
		if _item_count_label:
			_item_count_label.visible = display_item_count

var current_page: int = 0
var items_per_page: int = 50
var total_items: int = 0

@onready var _page_label: Label = %PageLabel
@onready var _item_count_label: Label = %ItemCount
@onready var _prev_page_button: Button = %PagePrev
@onready var _next_page_button: Button = %PageNext


func _ready() -> void:
	_item_count_label.visible = display_item_count
	_prev_page_button.pressed.connect(prev_page)
	_next_page_button.pressed.connect(next_page)


func get_max_page() -> int:
	return maxi(0, ceili(float(total_items) / items_per_page) - 1)


func set_item_count(count: int) -> void:
	total_items = count
	clamp_page()


func set_items_per_page(count: int) -> void:
	items_per_page = maxi(1, count)


func next_page() -> void:
	set_page(current_page + 1)


func prev_page() -> void:
	set_page(current_page - 1)


func set_page(page: int) -> void:
	var new_page := clampi(page, 0, get_max_page())
	if new_page == current_page:
		_update_labels()
		return
		
	current_page = new_page
	_update_labels()
	page_changed.emit()


func reset() -> void:
	set_page(0)


func clamp_page() -> void:
	set_page(current_page)


func get_page_items(items: Array) -> Array:
	var start := current_page * items_per_page
	var end := mini(start + items_per_page, items.size())
	return items.slice(start, end)


func _update_labels() -> void:
	var max_page := get_max_page()
	_page_label.text = "Page %d of %d" % [current_page + 1, max_page + 1]
	_prev_page_button.disabled = current_page == 0
	_next_page_button.disabled = current_page >= max_page
	_item_count_label.text = "%d items" % total_items
