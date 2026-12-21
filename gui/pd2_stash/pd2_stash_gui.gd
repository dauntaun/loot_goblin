class_name PD2StashGUI
extends TabContainer

signal item_rect_clicked(item_rect: ItemRect, double_click: bool, right_click: bool, container: Control)
signal grid_right_clicked(grid: StashPageGUI)
signal grid_left_clicked(grid: StashPageGUI)

@onready var _unloaded_label: Control = %PD2UnloadedLabel

var _initialized_shared: bool
var _initialized_personal: bool
var _pd2_pages: PagedStashView
var _char_view: CharacterStashView
var _item_page_map: Dictionary[D2Item, int]

var _personal_page: StashPageGUI # tab index 0
var _personal_view: CharacterStashView
var _shared_pages: Array[StashPageGUI] # tab indeces 1-10


func _ready() -> void:
	for i: int in get_tab_count():
		set("tab_%d/disabled" % i, true)
	
	#for i: int in %StashTabContainer.get_tab_count():
		#%StashTabContainer.set("tab_%d/disabled" % i, true)
	
	current_tab = GlobalSettings.pd2_stash_page
	_personal_page = get_child(0)
	for i: int in range(1, 10):
		var stash_page := get_child(i) as StashPageGUI
		stash_page.item_rect_clicked.connect(_relay_item_rect_clicked.bind(stash_page))
		stash_page.right_clicked_grid.connect(_relay_right_clicked_grid.bind(stash_page))
		stash_page.left_clicked_grid.connect(func() -> void: grid_left_clicked.emit(stash_page))
		_shared_pages.append(stash_page)
	
	tab_changed.connect(_on_tab_changed)
	_personal_page.item_rect_clicked.connect(_relay_item_rect_clicked.bind(_personal_page))
	_personal_page.right_clicked_grid.connect(_relay_right_clicked_grid.bind(_personal_page))
	_personal_page.left_clicked_grid.connect(func() -> void: grid_left_clicked.emit(_personal_page))


func init_shared_pages(pd2_pages: PagedStashView) -> void:
	reset_shared_pages()
	if not pd2_pages:
		return
	if _initialized_shared:
		cleanup_shared_connections()
	_pd2_pages = pd2_pages
	_populate_shared_stash_pages(_pd2_pages)
	for i: int in range(1, get_tab_count()):
		set("tab_%d/disabled" % i, false)
	emit_signal("active_tabs_changed")
	_pd2_pages.item_added.connect(_on_item_added_in_shared_stash)
	_pd2_pages.item_removed.connect(_on_item_removed_from_shared_stash)
	_initialized_shared = true
	if current_tab > 0:
		_unloaded_label.hide()


func reset_shared_pages() -> void:
	if _initialized_shared:
		cleanup_shared_connections()
	_pd2_pages = null
	for page_index: int in _shared_pages.size():
		var stash_page: StashPageGUI = _shared_pages[page_index]
		stash_page._reset()
	_item_page_map.clear()
	_initialized_shared = false
	for i: int in range(1, get_tab_count()):
		set("tab_%d/disabled" % i, true)
	emit_signal("active_tabs_changed")
	if current_tab > 0:
		_unloaded_label.show()


func cleanup_shared_connections() -> void:
	_pd2_pages.item_added.disconnect(_on_item_added_in_shared_stash)
	_pd2_pages.item_removed.disconnect(_on_item_removed_from_shared_stash)


func cleanup_personal_connections() -> void:
	_personal_view.item_added.disconnect(_on_item_added_in_personal_stash)
	_personal_view.item_removed.disconnect(_on_item_removed_from_personal_stash)


func init_personal_page(stash_view: CharacterStashView) -> void:
	if not stash_view:
		reset_personal_page()
		return
	if _initialized_personal:
		cleanup_personal_connections()
	_char_view = stash_view
	set("tab_0/disabled", false)
	emit_signal("active_tabs_changed")
	stash_view.item_added.connect(_on_item_added_in_personal_stash)
	stash_view.item_removed.connect(_on_item_removed_from_personal_stash)
	_personal_page.init_page(stash_view.get_stashed_items())
	_personal_view = stash_view
	_initialized_personal = true
	if current_tab == 0:
		_unloaded_label.hide()


func reset_personal_page() -> void:
	if _initialized_personal:
		cleanup_personal_connections()
	_char_view = null
	_personal_page._reset()
	_personal_view = null
	_initialized_personal = false
	set("tab_0/disabled", true)
	emit_signal("active_tabs_changed")
	if current_tab == 0:
		_unloaded_label.show()


func _populate_shared_stash_pages(pd2_pages: PagedStashView) -> void:
	for page_index: int in _shared_pages.size():
		var stash_page: StashPageGUI = _shared_pages[page_index]
		var items := pd2_pages.get_items_in_page(page_index)
		stash_page.init_page(items)
		for item: D2Item in items:
			_item_page_map[item] = page_index


func _on_item_added_in_shared_stash(item: D2Item) -> void:
	var page_index := item.equipped_id - 1
	_shared_pages[page_index].add_item_rect(item)
	_item_page_map[item] = page_index


func _on_item_removed_from_shared_stash(item: D2Item) -> void:
	var page_index := _item_page_map[item]
	_shared_pages[page_index].remove_item(item)
	_item_page_map.erase(item)


func _on_item_added_in_personal_stash(item: D2Item) -> void:
	if item.location_id == D2Item.ItemLocation.STORED and item.store_id in [D2Item.StoreLocation.PD2_STASH, D2Item.StoreLocation.STASH]:
		_personal_page.add_item_rect(item)


func _on_item_removed_from_personal_stash(item: D2Item) -> void:
	if item.location_id == D2Item.ItemLocation.STORED and item.store_id in [D2Item.StoreLocation.PD2_STASH, D2Item.StoreLocation.STASH]:
		_personal_page.remove_item(item)


func _on_tab_changed(tab: int) -> void:
	if tab == 0:
		_unloaded_label.visible = not _initialized_personal
	else:
		_unloaded_label.visible = not _initialized_shared


func _relay_item_rect_clicked(item_rect: ItemRect, double_click: bool, right_click: bool, container: Control) -> void:
	item_rect_clicked.emit(item_rect, double_click, right_click, container)


func _relay_right_clicked_grid(grid: StashPageGUI) -> void:
	grid_right_clicked.emit(grid)
