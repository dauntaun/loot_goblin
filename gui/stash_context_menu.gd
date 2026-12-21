class_name StashContextMenu
extends PopupMenu

signal option_picked(option: ContextOption, parameters: Dictionary)

enum ContextOption {SEND, SELECT_ALL, TOGGLE_TRANSFER, SORT}

var _sort_menu: PopupMenu


func _ready() -> void:
	add_item("Send", 33)
	add_item("Select All", 99)
	add_item("Show Transfer", 50)
	set_item_disabled(0, true)
	id_pressed.connect(_on_id_pressed)


func enable_sort_submenu() -> void:
	_sort_menu = PopupMenu.new()
	add_submenu_node_item("Sort by", _sort_menu, 999)
	_sort_menu.add_radio_check_item("Name", ItemSorter.SortKey.NAME)
	_sort_menu.add_radio_check_item("Ethereal", ItemSorter.SortKey.ETH)
	_sort_menu.add_radio_check_item("Corruption", ItemSorter.SortKey.CORRUPT)
	_sort_menu.add_radio_check_item("Sockets", ItemSorter.SortKey.SOCKETS)
	_sort_menu.add_radio_check_item("Stash", ItemSorter.SortKey.STASH)
	_sort_menu.add_radio_check_item("Type", ItemSorter.SortKey.TYPE)
	_sort_menu.add_radio_check_item("Base", ItemSorter.SortKey.BASE)
	_sort_menu.add_radio_check_item("Average damage", ItemSorter.SortKey.DAM)
	_sort_menu.add_radio_check_item("Defense", ItemSorter.SortKey.DEF)
	_sort_menu.add_radio_check_item("Total resistance", ItemSorter.SortKey.RES)
	_sort_menu.add_radio_check_item("ilvl", ItemSorter.SortKey.ILVL)
	_sort_menu.add_separator("")
	_sort_menu.add_check_item("Ascending", 100)
	_sort_menu.set_item_checked(0, true)
	_sort_menu.set_item_checked(-1, true)
	_sort_menu.id_pressed.connect(_on_sort_menu_pressed)


func disable_option(option: ContextOption, disabled: bool) -> void:
	match option:
		ContextOption.SEND:
			set_item_disabled(0, disabled)
		ContextOption.SELECT_ALL:
			set_item_disabled(1, disabled)


func sync_sort_options(sort_key: ItemSorter.SortKey, sort_ascending: bool) -> void:
	for index: int in ItemSorter.SortKey.size():
		var key: ItemSorter.SortKey = _sort_menu.get_item_id(index) as ItemSorter.SortKey
		_sort_menu.set_item_checked(index, sort_key == key)
	_sort_menu.set_item_checked(-1, sort_ascending)


func _on_id_pressed(id: int) -> void:
	if id == 33:
		option_picked.emit(ContextOption.SEND)
	elif id == 99:
		option_picked.emit(ContextOption.SELECT_ALL)
	elif id == 50:
		option_picked.emit(ContextOption.TOGGLE_TRANSFER)


func _on_sort_menu_pressed(id: int) -> void:
	if id == 100:
		option_picked.emit(ContextOption.SORT, {"ascending": true})
	else:
		option_picked.emit(ContextOption.SORT, {"sort_key": id})
