class_name PD2CharacterGUI
extends Control

signal item_rect_clicked(item_rect: ItemRect, double_click: bool, right_click: bool, container: Control)
signal grid_right_clicked(grid: StashPageGUI)
signal grid_left_clicked(grid: StashPageGUI)

@onready var char_inventory: StashPageGUI = %CharInventory
@onready var cube_inventory: StashPageGUI = %CubeInventory
@onready var char_equip: CharacterEquipGUI = %Character
@onready var merc_equip: CharacterEquipGUI = %Mercenary

var _char_view: CharacterStashView
var _merc_view: CharacterStashView


func _ready() -> void:
	char_inventory.item_rect_clicked.connect(_relay_item_rect_clicked.bind(char_inventory))
	cube_inventory.item_rect_clicked.connect(_relay_item_rect_clicked.bind(cube_inventory))
	char_inventory.right_clicked_grid.connect(_relay_right_clicked_grid.bind(char_inventory))
	char_inventory.left_clicked_grid.connect(func() -> void: grid_left_clicked.emit(char_inventory))
	cube_inventory.right_clicked_grid.connect(_relay_right_clicked_grid.bind(cube_inventory))
	cube_inventory.left_clicked_grid.connect(func() -> void: grid_left_clicked.emit(cube_inventory))
	char_equip.item_rect_clicked.connect(_relay_item_rect_clicked.bind(char_equip))
	merc_equip.item_rect_clicked.connect(_relay_item_rect_clicked.bind(merc_equip))


func init_character_inventory(char_stash_view: CharacterStashView, merc_stash_view: CharacterStashView = null) -> void:
	if not char_stash_view:
		_reset_character_inventory()
		return
	_cleanup_connections()
	char_stash_view.item_added.connect(_on_item_added_in_char_view)
	char_stash_view.item_removed.connect(_on_item_removed_from_char_view)
	_char_view = char_stash_view
	var equipped_items := char_stash_view.get_equipped_items()
	var inventory_items := char_stash_view.get_inventory_items()
	var cube_items := char_stash_view.get_cube_items()
	char_equip.init_equipped_items(equipped_items)
	char_inventory.init_page(inventory_items)
	cube_inventory.init_page(cube_items)
	
	if merc_stash_view:
		merc_stash_view.item_added.connect(_on_item_added_in_merc_view)
		merc_stash_view.item_removed.connect(_on_item_removed_from_merc_view)
		_merc_view = merc_stash_view
		var merc_items := merc_stash_view.get_equipped_items()
		merc_equip.init_equipped_items(merc_items)
	else:
		_merc_view = null
		merc_equip.init_equipped_items([])


func _reset_character_inventory() -> void:
	_cleanup_connections()
	_char_view = null
	_merc_view = null
	char_equip._reset()
	char_inventory._reset()
	cube_inventory._reset()


func _relay_item_rect_clicked(item_rect: ItemRect, double_click: bool, right_click: bool, container: Control) -> void:
	item_rect_clicked.emit(item_rect, double_click, right_click, container)


func _relay_right_clicked_grid(grid: StashPageGUI) -> void:
	grid_right_clicked.emit(grid)


func _on_item_added_in_char_view(item: D2Item) -> void:
	match item.location_id:
		D2Item.ItemLocation.STORED:
			match item.store_id:
				D2Item.StoreLocation.INVENTORY:
					char_inventory.add_item_rect(item)
				D2Item.StoreLocation.CUBE:
					cube_inventory.add_item_rect(item)
		D2Item.ItemLocation.EQUIPPED:
			char_equip.add_item_rect(item)


func _on_item_removed_from_char_view(item: D2Item) -> void:
	match item.location_id:
		D2Item.ItemLocation.STORED:
			match item.store_id:
				D2Item.StoreLocation.INVENTORY:
					char_inventory.remove_item(item)
				D2Item.StoreLocation.CUBE:
					cube_inventory.remove_item(item)
		D2Item.ItemLocation.EQUIPPED:
			char_equip.remove_item(item)


func _on_item_added_in_merc_view(item: D2Item) -> void:
	merc_equip.add_item_rect(item)


func _on_item_removed_from_merc_view(item: D2Item) -> void:
	merc_equip.remove_item(item)


func _cleanup_connections() -> void:
	if _char_view:
		_char_view.item_added.disconnect(_on_item_added_in_char_view)
		_char_view.item_removed.disconnect(_on_item_removed_from_char_view)
	if _merc_view:
		_merc_view.item_added.disconnect(_on_item_added_in_merc_view)
		_merc_view.item_removed.disconnect(_on_item_removed_from_merc_view)
