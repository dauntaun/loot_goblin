class_name ItemTree
extends Tree

enum Highlight { NONE, HOVER, SELECTED }

const ROW_OUTLINE_COLOR := Color(0.8, 0.337, 0.337)

const SORT_COLUMN_HIGHLIGHT: Color = Color(0.808, 0.847, 0.922, 0.027)
const SELECTED_ROW_COLOR := Color("71717198")
const HOVERED_ROW_COLOR := Color("ffffff12")

var sort_column: int
var _row_outlines: Array[TreeItem]
var _row_highlights: Dictionary[TreeItem, Highlight]


func _ready() -> void:
	mouse_exited.connect(TooltipHandler.hide_tooltip)
	focus_exited.connect(TooltipHandler.hide_tooltip)


func _draw() -> void:
	# Row outline
	for row: TreeItem in _row_outlines:
		var rect := get_item_area_rect(row, 4)
		draw_rect(rect, ROW_OUTLINE_COLOR, false, 2.0)
	
	# Sort column accent
	var x := -get_scroll().x
	for col: int in range(sort_column):
		x += get_column_width(col)
	var sort_width := get_column_width(sort_column)
	var visible_rect := Rect2(
		Vector2(x, 0),
		Vector2(sort_width, size.y))
	draw_rect(visible_rect, SORT_COLUMN_HIGHLIGHT)
	
	# Row highlights
	for row: TreeItem in _row_highlights:
		if not row or not row.is_visible():
			continue
		var color: Color
		match _row_highlights[row]:
			Highlight.HOVER:
				color = HOVERED_ROW_COLOR
			Highlight.SELECTED:
				color = SELECTED_ROW_COLOR
			_:
				continue
		draw_rect(get_item_area_rect(row), color)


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
	if not _row_outlines.has(row):
		_row_outlines.append(row)
	queue_redraw()


func clear_custom_draw() -> void:
	_row_outlines.clear()
	_row_highlights.clear()
	queue_redraw()


func set_row_highlight(row: TreeItem, highlight: Highlight) -> void:
	if highlight == Highlight.NONE:
		_row_highlights.erase(row)
	else:
		_row_highlights[row] = highlight
	queue_redraw()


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
