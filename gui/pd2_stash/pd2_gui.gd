class_name PD2GUI
extends Control

signal item_selected

var _selected_item_rects: Array[ItemRect]
var _context_menu: StashContextMenu
var _right_clicked_grid: StashPageGUI

@onready var _goblin_gui: GoblinStashGUI = %GoblinStash

@onready var _pd2_stash: PD2StashGUI = %PD2Stash
@onready var _materials_page: MaterialsPageGUI = %MaterialsPageGUI
@onready var _unique_page: CompendiumPageGUI = %UniquePage
@onready var _set_page: CompendiumPageGUI = %SetPage
@onready var _pd2_character: PD2CharacterGUI = %PD2Character
@onready var _pd2_character_select: CharacterSelectGUI = %CharacterSelect
@onready var _stash_tab_container: TabContainer = %StashTabContainer
@onready var _cube: PanelContainer = %Cube
@onready var _auto_destination: Button = %AutoDestination


func _ready() -> void:
	# Setup context menu
	_context_menu = StashContextMenu.new()
	add_child(_context_menu)
	_context_menu.option_picked.connect(_on_context_menu_picked)
	# Setup connections
	_goblin_gui.item_selected.connect(clear_selection)
	_pd2_stash.tab_changed.connect(set_destination_with_current_source.unbind(1))
	_pd2_stash.item_rect_clicked.connect(_on_item_rect_clicked)
	_pd2_stash.grid_right_clicked.connect(_on_grid_right_clicked)
	_pd2_stash.grid_left_clicked.connect(_on_grid_left_clicked)
	_pd2_character.item_rect_clicked.connect(_on_item_rect_clicked)
	_pd2_character.grid_right_clicked.connect(_on_grid_right_clicked)
	_pd2_character.grid_left_clicked.connect(_on_grid_left_clicked)
	_stash_tab_container.tab_changed.connect(_on_stash_tab_changed)
	_pd2_character_select.character_selected.connect(_init_character)
	ItemSelection.selection_cleared.connect(clear_selection)
	StashRegistry.registration_completed.connect(_init_pd2_gui)


func _on_item_rect_clicked(item_rect: ItemRect, double_click: bool, right_click: bool) -> void:
	if right_click:
		var parent := item_rect.get_parent()
		if parent is StashPageGUI:
			_on_grid_right_clicked(parent)
		return
	if double_click and ItemSelection.can_transfer_selection() and GlobalSettings.double_click_transfer:
		ItemSelection.transfer_selection()
		return
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT):
		if item_rect in _selected_item_rects:
			_deselect_item(item_rect)
		else:
			_select_item(item_rect)
	else:
		clear_selection()
		_select_item(item_rect)
	_update_selection()


func _select_item(item_rect: ItemRect) -> void:
	if not is_instance_valid(item_rect):
		return

	if item_rect in _selected_item_rects:
		return

	_selected_item_rects.append(item_rect)
	item_rect.select()

	if not item_rect.tree_exited.is_connected(_on_selected_item_tree_exited):
		item_rect.tree_exited.connect(_on_selected_item_tree_exited.bind(item_rect))


func _deselect_item(item_rect: ItemRect) -> void:
	if not is_instance_valid(item_rect):
		_selected_item_rects.erase(item_rect)
		return

	_selected_item_rects.erase(item_rect)
	item_rect.deselect()


func clear_selection() -> void:
	for item_rect: ItemRect in _selected_item_rects:
		if is_instance_valid(item_rect):
			item_rect.deselect()
	_context_menu.disable_option(StashContextMenu.ContextOption.SEND, true)
	_selected_item_rects.clear()


func set_destination_with_current_source() -> void:
	if not _auto_destination.button_pressed:
		return
	
	if _stash_tab_container.current_tab > 5:
		ItemSelection.set_destination(StashRegistry.StashType.PD2_COMPENDIUM)
		return
		
	if _pd2_stash.current_tab == 0:
		ItemSelection.set_destination(StashRegistry.StashType.PD2_PERSONAL)
		ItemSelection.set_destination_character(_pd2_character_select.get_selected_character_id())
	else:
		ItemSelection.set_destination(StashRegistry.StashType.PD2_SHARED)
		ItemSelection.set_destination_page_index(_pd2_stash.current_tab - 1)


func _on_selected_item_tree_exited(item_rect: ItemRect) -> void:
	if item_rect:
		_selected_item_rects.erase(item_rect)
		
	_update_selection()


func _update_selection() -> void:
	var selected_items: Array[D2Item]
	
	for item_rect: ItemRect in _selected_item_rects:
		if is_instance_valid(item_rect):
			selected_items.append(item_rect._item)
			
	ItemSelection.set_selection(selected_items)
	_goblin_gui.set_destination_with_current_source()
	_context_menu.disable_option(StashContextMenu.ContextOption.SEND, selected_items.is_empty())
	item_selected.emit()


func _on_context_menu_picked(option: StashContextMenu.ContextOption, _parameters: Dictionary = {}) -> void:
	match option:
		StashContextMenu.ContextOption.SEND:
			ItemSelection.transfer_selection()
		StashContextMenu.ContextOption.SELECT_ALL:
			clear_selection()
			for item_rect: ItemRect in _right_clicked_grid._item_rect_mapping.values():
				item_rect.select()
			_selected_item_rects = _right_clicked_grid._item_rect_mapping.values()
			ItemSelection.set_selection(_right_clicked_grid._item_rect_mapping.keys())
			_goblin_gui.set_destination_with_current_source()
			_context_menu.disable_option(StashContextMenu.ContextOption.SEND, _right_clicked_grid._item_rect_mapping.keys().is_empty())
			item_selected.emit()
		StashContextMenu.ContextOption.TOGGLE_TRANSFER:
			visible = not visible


func _on_grid_right_clicked(grid: StashPageGUI) -> void:
	_right_clicked_grid = grid
	_context_menu.disable_option(StashContextMenu.ContextOption.SEND, not ItemSelection.can_transfer_selection())
	_context_menu.position = get_global_mouse_position()
	_context_menu.popup()


func _on_grid_left_clicked(_grid: StashPageGUI) -> void:
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT):
		return
	clear_selection()
	ItemSelection.clear_selection()
	item_selected.emit()


func _on_stash_tab_changed(tab: int) -> void:
	set_destination_with_current_source()
	if tab > 0 and tab < 6:
		_cube.show()
	else:
		_cube.hide()


func _init_pd2_gui() -> void:
	_init_shared_pages()
	_init_characters()


func _init_shared_pages() -> void:
	var stash_id := StashRegistry.get_pd2_shared_stash_id()
	var pd2_pages: PagedStashView
	var materials_page: MaterialsPage
	if stash_id != -1:
		pd2_pages = StashRegistry.get_stash_view(stash_id)
		materials_page = StashRegistry.get_pd2_shared_save_file().materials_page
	_pd2_stash.init_shared_pages(pd2_pages)
	_materials_page.init_materials(materials_page)
	# Compendium
	Grail.update_grail()
	_unique_page.init_compendium_page()
	_set_page.init_compendium_page()


func _init_characters() -> void:
	_pd2_character_select.init_character_buttons()
	var char_view: CharacterStashView
	var merc_view: CharacterStashView
	var character_id := -1
	if StashRegistry.has_registered_characters():
		character_id = StashRegistry.get_character_ids()[0]
	_init_character(character_id)


func _init_character(character_id: int) -> void:
	var char_view: CharacterStashView
	var merc_view: CharacterStashView
	if character_id != -1:
		var char_stash_id := StashRegistry.get_character_stash_id(character_id)
		char_view = StashRegistry.get_stash_view(char_stash_id)
		var merc_stash_id := StashRegistry.get_mercenary_stash_id(character_id)
		if merc_stash_id != -1:
			merc_view = StashRegistry.get_stash_view(merc_stash_id)
	_pd2_character.init_character_inventory(char_view, merc_view)
	_pd2_stash.init_personal_page(char_view)
