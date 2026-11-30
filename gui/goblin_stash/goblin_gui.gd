class_name GoblinStashGUI
extends Control

signal item_selected

@onready var _pd2_gui: PD2GUI = %PD2GUI
# Main panel
@onready var tree: Tree = %TreeView
@onready var tiled_container: MasonryContainer = %GridView
@onready var table_view_button: Button = %TableView
@onready var tile_view_button: Button = %TileView
@onready var _search_bar: SearchBar = %SearchBar
@onready var _unloaded_label: Control = %GoblinUnloadedLabel

# Left panel
@onready var _quick_filters: QuickFiltersGUI = %QuickFilters
# Bottom panel
@onready var _prev_page_button: Button = %PagePrev
@onready var _next_page_button: Button = %PageNext
@onready var _page_label: Label = %PageLabel
@onready var _item_count_label: Label = %ItemCount

@onready var _source_selector: SourceSelector = %StashSelector
@onready var _auto_destination: Button = %AutoDestination

var _context_menu: StashContextMenu

var _item_searcher: ItemSearcher
var _current_page: int
var _items_in_page: Array[D2Item]

var _current_itemlist_controller: BasicItemListController
var _table_controller: BasicItemListController
var _tiled_controller: TiledItemListController


func _ready() -> void:
	# Setup context menu
	_context_menu = StashContextMenu.new()
	add_child(_context_menu)
	_context_menu.enable_sort_submenu()
	_context_menu.option_picked.connect(_on_context_menu_picked)
	# Setup item list controllers
	_table_controller = TableItemListController.new(tree)
	_table_controller.items_selected.connect(_on_items_selected)
	_table_controller.sort_requested.connect(_on_sort_requested)
	_table_controller.double_clicked.connect(_on_item_double_clicked)
	_tiled_controller = TiledItemListController.new(tiled_container)
	_tiled_controller.items_selected.connect(_on_items_selected)
	_tiled_controller.double_clicked.connect(_on_item_double_clicked)
	_current_itemlist_controller = _table_controller
	table_view_button.pressed.connect(_switch_itemlist_controller.bind(_table_controller))
	tile_view_button.pressed.connect(_switch_itemlist_controller.bind(_tiled_controller))
	# Setup buttons
	_next_page_button.pressed.connect(_next_page)
	_prev_page_button.pressed.connect(_prev_page)
	# Setup searcher
	_item_searcher = ItemSearcher.new()
	_search_bar.query_submitted.connect(_submit_new_query)
	_quick_filters.quick_filter_changed.connect(_on_quick_filters_changed)
	_quick_filters.quick_filter_reset.connect(_on_quick_filters_reset)
	# Setup remaining
	CommandQueue.queue_undone.connect(_reset_page_and_refresh_filters)
	StashRegistry.registration_completed.connect(_init_stash)
	StashRegistry.collections_changed.connect(_source_selector.select_default_source)
	ItemSelection.items_transferred.connect(_on_items_transferred)
	_source_selector.source_changed.connect(_on_source_changed)
	_pd2_gui.item_selected.connect(clear_selection)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_context_menu.position = get_global_mouse_position()
			var disable_send := not _pd2_gui.visible or not ItemSelection.can_transfer_selection()
			_context_menu.disable_option(StashContextMenu.ContextOption.SEND, disable_send)
			_context_menu.popup()


func _init_stash() -> void:
	_item_searcher = ItemSearcher.new()
	_item_searcher.filter_outdated.connect(_reset_page_and_refresh_filters)
	_quick_filters.reset_all_filters()
	_search_bar.text = ""
	_search_bar.grab_focus()
	_search_bar.release_focus()
	_table_controller.accept_sort(ItemSorter.SortKey.NAME, true)
	_context_menu.sync_sort_options(ItemSorter.SortKey.NAME, true)
	_reset_page_and_refresh_filters()
	_source_selector.select_default_source()


func set_destination_with_current_source() -> void:
	if not _auto_destination.button_pressed:
		return
	match _source_selector.get_source_stash_type():
		StashRegistry.StashType.GOBLIN:
			ItemSelection.set_destination(StashRegistry.StashType.GOBLIN)
			ItemSelection.set_destination_collection(_source_selector._selected_collection_id)
		StashRegistry.StashType.PD2_SHARED:
			ItemSelection.set_destination(StashRegistry.StashType.PD2_SHARED)
		StashRegistry.StashType.PD2_PERSONAL:
			ItemSelection.set_destination(StashRegistry.StashType.PD2_PERSONAL)
			ItemSelection.set_destination_character(_source_selector._selected_character_id)


func _on_source_changed() -> void:
	var stash_ids := _source_selector.get_source_stash_ids()
	_unloaded_label.visible = stash_ids.is_empty() or (stash_ids.size() == 1 and stash_ids[0] == -1)
	var stash_views: Array[BasicStashView]
	for stash_id: int in stash_ids:
		if stash_id != -1:
			stash_views.append(StashRegistry.get_stash_view(stash_id))
	_item_searcher.set_source_stashes(stash_views)
	ItemSelection.clear_selection()
	var is_virtual := _source_selector.is_source_virtual()
	ItemSelection.set_virtual(is_virtual)
	if _auto_destination.button_pressed:
		ItemSelection.set_destination_collection(_source_selector._selected_collection_id)


func _on_quick_filters_changed(quick_filter: String, values: Array[int]) -> void:
	var key = ItemSearchQuery.QuickFilter[quick_filter.to_upper()]
	_item_searcher.set_quick_filters(key, values)
	_reset_page_and_refresh_filters()


func _on_quick_filters_reset() -> void:
	_item_searcher.reset_quick_filters()
	_reset_page_and_refresh_filters()


func _submit_new_query(string_query: String) -> void:
	_item_searcher.set_typed_filter(string_query)
	_reset_page_and_refresh_filters()


func _reset_page_and_refresh_filters() -> void:
	_current_page = 0
	_item_searcher.filter_and_sort()
	_refresh_current_page()


func _refresh_current_page() -> void:
	var items := _item_searcher.get_filtered_items()
	var start := _current_page * _current_itemlist_controller.get_max_items_per_page()
	var end: int = min(start + _current_itemlist_controller.get_max_items_per_page(), items.size())

	_items_in_page = items.slice(start, end)
	_current_itemlist_controller.rebuild_display(_items_in_page)
	_refresh_buttons()


func _next_page() -> void:
	if _current_page < _get_max_page():
		_current_page += 1
		_refresh_current_page()


func _prev_page() -> void:
	if _current_page > 0:
		_current_page -= 1
		_refresh_current_page()


func _get_max_page() -> int:
	return maxi(0, (_item_searcher.get_filtered_items().size() - 1) / _current_itemlist_controller.get_max_items_per_page())


func _clamp_current_page_index() -> void:
	_current_page = clamp(_current_page, 0, _get_max_page())


func _on_items_transferred(to_stash_id: int) -> void:
	var affects_to := _item_searcher.has_stash_id(to_stash_id)

	if affects_to:
		_on_items_stored()
	else:
		_on_items_retrieved()


func _on_items_retrieved() -> void:
	_clamp_current_page_index()
	_refresh_current_page()


func _on_items_stored() -> void:
	_item_searcher.apply_sort()
	_refresh_current_page()


func _on_sort_requested(sort_key: ItemSorter.SortKey, sort_ascending: bool) -> void:
	_context_menu.sync_sort_options(sort_key, sort_ascending)
	_item_searcher.set_sort(sort_key, sort_ascending)
	_item_searcher.apply_sort()
	_table_controller.accept_sort(sort_key, sort_ascending)
	ItemSelection.clear_selection()
	_refresh_current_page()


func _on_context_menu_picked(option: StashContextMenu.ContextOption, parameters: Dictionary = {}) -> void:
	match option:
		StashContextMenu.ContextOption.SEND:
			ItemSelection.transfer_selection()
			_context_menu.disable_option(StashContextMenu.ContextOption.SEND, true)
		StashContextMenu.ContextOption.SELECT_ALL:
			_current_itemlist_controller.select_all_items()
		StashContextMenu.ContextOption.TOGGLE_TRANSFER:
			_pd2_gui.visible = not _pd2_gui.visible
		StashContextMenu.ContextOption.SORT:
			if parameters.has("sort_key"):
				var sort_ascending := _item_searcher.get_sort_ascending()
				_on_sort_requested(parameters["sort_key"], sort_ascending)
			elif parameters.has("ascending"):
				var sort_ascending := not _item_searcher.get_sort_ascending()
				_on_sort_requested(_item_searcher.get_sort_key(), sort_ascending)


func _refresh_buttons() -> void:
	var max_page := _get_max_page()
	_page_label.text = "Page %d of %d" % [_current_page + 1, max_page + 1]
	
	_prev_page_button.disabled = _current_page == 0
	_next_page_button.disabled = _current_page >= max_page
	var item_count := _item_searcher.get_filtered_items().size()
	var start := _current_page * _current_itemlist_controller.get_max_items_per_page()
	var end: int = min(start + _current_itemlist_controller.get_max_items_per_page(), item_count)
	if max_page > 0:
		_item_count_label.text = "%d items" % item_count
	else:
		_item_count_label.text = "%d items" % item_count


func _on_items_selected(items: Array[D2Item]) -> void:
	ItemSelection.set_selection(items)
	_pd2_gui.set_destination_with_current_page()
	item_selected.emit()
	_context_menu.disable_option(StashContextMenu.ContextOption.SEND, not ItemSelection.can_transfer_selection())


func _on_item_double_clicked() -> void:
	if _pd2_gui.visible and ItemSelection.can_transfer_selection():
		ItemSelection.transfer_selection()
		_context_menu.disable_option(StashContextMenu.ContextOption.SEND, true)


func clear_selection() -> void:
	_current_itemlist_controller.clear_selection()
	_context_menu.disable_option(StashContextMenu.ContextOption.SEND, true)


func _switch_itemlist_controller(controller: BasicItemListController) -> void:
	clear_selection()
	ItemSelection.clear_selection()
	_current_itemlist_controller = controller
	_reset_page_and_refresh_filters()
