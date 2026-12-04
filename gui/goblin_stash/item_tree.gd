class_name ItemTree
extends Tree

const ROW_OUTLINE_COLOR := Color(0.8, 0.337, 0.337)

var _pending_rows: Array[TreeItem]


func _ready() -> void:
	mouse_exited.connect(TooltipHandler.hide_tooltip)
	focus_exited.connect(TooltipHandler.hide_tooltip)


func _draw() -> void:
	for row: TreeItem in _pending_rows:
		var rect := get_item_area_rect(row, 4)
		draw_rect(rect, ROW_OUTLINE_COLOR, false, 2.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			TooltipHandler.hide_tooltip()
		elif GlobalSettings.show_goblin_tooltips:
			var item: D2Item = get_item_at_mouse_pos(event.position)
			if item:
				TooltipHandler.show_tooltip_at_pos(item, get_tooltip_position())
			else:
				TooltipHandler.hide_tooltip()
	else:
		TooltipHandler.hide_tooltip()


func add_row_outline(row: TreeItem) -> void:
	if not _pending_rows.has(row):
		_pending_rows.append(row)
	queue_redraw()


func clear_row_outlines() -> void:
	_pending_rows.clear()


func get_item_at_mouse_pos(pos: Vector2) -> D2Item:
	var row: TreeItem = get_item_at_position(pos)
	if not row:
		return null
	return row.get_metadata(0)


func get_tooltip_position() -> Vector2:
	var row: TreeItem = get_item_at_position(get_local_mouse_position())
	if not row:
		return Vector2.ZERO
	
	var row_rect: Rect2 = get_item_area_rect(row)
	var row_top: Vector2 = global_position + row_rect.position
	var row_bottom: Vector2 = row_top + Vector2(0, row_rect.size.y)
	
	var tooltip_height: float = TooltipHandler._tooltip.size.y
	var screen_bottom: float = get_viewport_rect().end.y
	
	# If the tooltip would extend beyond the bottom of the viewport,
	# place it entirely above the row instead.
	if row_bottom.y + tooltip_height > screen_bottom:
		return row_top - Vector2(0, tooltip_height)
		
	return row_bottom
