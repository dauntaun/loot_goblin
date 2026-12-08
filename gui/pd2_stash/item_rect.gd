class_name ItemRect
extends Control

signal rect_clicked(double_click: bool, right_click: bool)

@onready var quantity_label: Label = %QuantityLabel
@onready var background_texture: TextureRect = %BackgroundTexture
@onready var item_texture: TextureRect = %ItemTexture
@onready var highlight_rect: ColorRect = %HighlightColor
@onready var highlight_panel: Panel = %HighlightPanel

var _item: D2Item


func _ready() -> void:
	mouse_entered.connect(_show_tooltip)
	mouse_exited.connect(_hide_tooltip)


func init_rect(item: D2Item) -> void:
	z_index = 1
	_item = item
	item_texture.custom_maximum_size.x = item.inv_width * 38
	item_texture.custom_minimum_size.x = item.inv_width * 38
	item_texture.custom_maximum_size.y = item.inv_height * 38
	item_texture.custom_minimum_size.y = item.inv_height * 38
	if item.is_stackable and item.is_misc and item.item_type not in ["Bolts", "Arrows"]:
		quantity_label.text = str(item.quantity) + " "
		quantity_label.show()
	else:
		quantity_label.hide()
	item_texture.texture = TxtDB.get_item_invfile(item)
	if item.is_ethereal:
		item_texture.modulate.a = 0.5


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				rect_clicked.emit(event.double_click, false)
				TooltipHandler.hide_tooltip()
			elif Rect2(Vector2.ZERO, size).has_point(event.position) and GlobalSettings.show_pd2_tooltips:
				TooltipHandler.show_tooltip_above_target(_item, self)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				rect_clicked.emit(event.double_click, true)


func hide_background_texture() -> void:
	background_texture.hide()


func _show_tooltip() -> void:
	grab_click_focus()
	if GlobalSettings.show_pd2_tooltips and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		TooltipHandler.show_tooltip_above_target(_item, self)


func _hide_tooltip() -> void:
	TooltipHandler.hide_tooltip()


func select() -> void:
	highlight_rect.show()
	background_texture.hide()
	highlight_panel.show()


func deselect() -> void:
	highlight_rect.hide()
	background_texture.show()
	highlight_panel.hide()


func _exit_tree() -> void:
	if ItemSelection.get_last_selected_item() == _item:
		ItemSelection.clear_selection()
