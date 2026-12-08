@tool
class_name StashPageGUI
extends Control


signal item_rect_clicked(item_rect: ItemRect, double_click: bool, right_click: bool)
signal right_clicked_grid
signal left_clicked_grid

const ITEM_RECT_SCENE = preload("uid://dmcf3j2822imo")
const MIN_CELL_SIZE := 40

const LINE_COLOR := Color("#545454ff")
const BACKGROUND_COLOR := Color("#1d1d1dff")
const DISABLE_COLOR := Color("ffffff00")

@export var disabled: bool:
	set(new):
		disabled = new
		queue_redraw()
@export_range(1, 10) var grid_width: int = 10: 
	set(new):
		grid_width = new
		_remake_grid()
@export_range(1, 15) var grid_height: int = 15:
	set(new):
		grid_height = new
		_remake_grid()

var _item_rect_mapping: Dictionary[D2Item, ItemRect]
var _prev_selected_item: D2Item
var _initialized := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	CommandQueue.queue_committed.connect(func() -> void:
		for item_rect: ItemRect in _item_rect_mapping.values():
			item_rect.add_theme_stylebox_override("panel", StyleBoxEmpty.new()))
	pass
	#var test_item := D2Item.new()
	#test_item.x_coord = 9
	#test_item.y_coord = 3
	#test_item.inv_height = 2
	#test_item.inv_width = 1
	#add_item_rect(test_item)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			right_clicked_grid.emit()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			left_clicked_grid.emit()


func _notification(what):
	if what == NOTIFICATION_RESIZED:
		_update_item_layout()
		queue_redraw()


func _draw() -> void:
	if grid_width <= 0 or grid_height <= 0:
		return

	var cell_size: Vector2 = size / Vector2(grid_width, grid_height)

	var line_width := 2.0
	var line_color := DISABLE_COLOR if disabled else LINE_COLOR 
	var bg_color := DISABLE_COLOR if disabled else BACKGROUND_COLOR

	# Draw background
	draw_rect(Rect2(Vector2.ZERO, size), bg_color)
	
	# Draw borders
	draw_rect(
		Rect2(
			Vector2(line_width/4.0, line_width/4.0),
			size - Vector2(line_width/2.0, line_width/2.0)
			),
		line_color,
		false,
		line_width / 2
		)
		
	# Vertical lines
	for x: int in range(1, grid_width):
		var xpos := roundi(x * cell_size.x)
		draw_line(
			Vector2(xpos, 0),
			Vector2(xpos, size.y),
			line_color,
			line_width
		)

	# Horizontal lines
	for y: int in range(1, grid_height):
		var ypos := roundi(y * cell_size.y)
		draw_line(
			Vector2(0, ypos),
			Vector2(size.x, ypos),
			line_color,
			line_width
		)


func _remake_grid() -> void:
	# Minimum size = 40px per cell
	custom_minimum_size = Vector2(
		grid_width * MIN_CELL_SIZE,
		grid_height * MIN_CELL_SIZE
	)

	_update_item_layout()
	queue_redraw()


func _update_item_layout() -> void:
	if grid_width <= 0 or grid_height <= 0:
		return

	var cell_size := _get_cell_size()

	for item: D2Item in _item_rect_mapping:
		var rect: ItemRect = _item_rect_mapping[item]

		rect.position = item.get_coord() as Vector2 * cell_size
		rect.size = Vector2(item.inv_width, item.inv_height) * cell_size


func _get_cell_size() -> Vector2:
	return size / Vector2(grid_width, grid_height)


func init_page(init_items: Array[D2Item]) -> void:
	if _initialized:
		_reset()
	for item: D2Item in init_items:
		add_item_rect(item)
	_initialized = true


func _reset() -> void:
	for item: D2Item in _item_rect_mapping:
		_item_rect_mapping[item].queue_free()
	_item_rect_mapping.clear()


func add_item_rect(item: D2Item) -> void:
	var item_rect: ItemRect = ITEM_RECT_SCENE.instantiate()
	item_rect.rect_clicked.connect(_relay_item_rect_clicked.bind(item_rect))
	# Setup
	
	add_child(item_rect)
	item_rect.position = item.get_coord() as Vector2 * _get_cell_size()
	item_rect.size = Vector2(item.inv_width, item.inv_height) * _get_cell_size()
	item_rect.init_rect(item)
	_item_rect_mapping[item] = item_rect
	
	if item.is_transfer_pending:
		var new_stylebox_normal := StyleBoxFlat.new()
		new_stylebox_normal.bg_color = Color.TRANSPARENT
		new_stylebox_normal.border_width_top = 2
		new_stylebox_normal.border_width_bottom = 2
		new_stylebox_normal.border_width_left = 2
		new_stylebox_normal.border_width_right = 2
		new_stylebox_normal.border_color = ItemTree.ROW_OUTLINE_COLOR
		item_rect.add_theme_stylebox_override("panel", new_stylebox_normal)


func get_item_at_mouse_pos(pos: Vector2) -> D2Item:
	var item_rect := get_item_rect_at_mouse_pos(pos)
	if item_rect == null:
		return null
	return _item_rect_mapping.find_key(item_rect)


func get_item_rect_at_mouse_pos(pos: Vector2) -> ItemRect:
	pos = get_global_mouse_position()
	for item_rect: ItemRect in _item_rect_mapping.values():
		if item_rect.get_global_rect().has_point(pos):
			return item_rect
	return null


func remove_item(item: D2Item) -> void:
	if not _item_rect_mapping.has(item):
		push_error("Trying to remove a non-existing item in grid")
		return
	_item_rect_mapping[item].queue_free()
	_item_rect_mapping.erase(item)


func _relay_item_rect_clicked(double_click: bool, right_click: bool, item_rect: ItemRect) -> void:
	item_rect_clicked.emit(item_rect, double_click, right_click)
	_prev_selected_item = item_rect._item
