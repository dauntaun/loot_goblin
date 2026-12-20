class_name SourceSelector
extends Control

signal source_changed(new_source: Source, new_id: int)

enum Source {ALL, GOBLIN, PD2}
enum GoblinSource {ALL, COLLECTION}
enum PD2Source {ALL, SHARED, COMPENDIUM, CHARACTER}

var _selected_source := Source.GOBLIN
var _selected_goblin_source := GoblinSource.COLLECTION
var _selected_collection_id := -1
var _selected_pd2_source := PD2Source.ALL
var _selected_character_id := -1

@onready var _source_select_option: OptionButton = %StashSelectOption
@onready var _subsource_select_tab: TabContainer = %StashSelectTabs
@onready var _collection_select_option: OptionButton = %GoblinSelectOption
@onready var _pd2_select_option: OptionButton = %PD2SelectOption


func _ready() -> void:
	_source_select_option.item_selected.connect(_on_source_selected)
	_collection_select_option.item_selected.connect(_on_collection_option_selected)
	_pd2_select_option.item_selected.connect(_on_pd2_option_selected)


func _update_stash_select_options() -> void:
	_pd2_select_option.clear()
	
	var pd2_shared_stash_id := StashRegistry.get_pd2_shared_stash_id()
	var character_names := StashRegistry.get_character_names()
	var character_ids := StashRegistry.get_character_ids()
	var compendium_stash_id := StashRegistry.get_compendium_stash_id()
	
	_pd2_select_option.add_item("All")
	_pd2_select_option.add_item("PD2 Shared")
	_pd2_select_option.add_item("Compendium")
	_pd2_select_option.add_separator()
	for i: int in character_ids.size():
		_pd2_select_option.add_item(character_names[i])
		_pd2_select_option.set_item_metadata(-1, character_ids[i])
	
	_collection_select_option.clear()
	_collection_select_option.add_item("All")
	_collection_select_option.add_separator()
	var collection_ids := StashRegistry.get_goblin_collection_ids()
	for i: int in collection_ids.size():
		var collection_id := collection_ids[i]
		_collection_select_option.add_item(StashRegistry.get_collection_name(collection_id))
		_collection_select_option.set_item_metadata(-1, collection_id)


func _sync_selected_options() -> void:
	_source_select_option.selected = _selected_source
	match _selected_goblin_source:
		GoblinSource.ALL:
			_collection_select_option.selected = 0
		GoblinSource.COLLECTION:
			for i: int in _collection_select_option.item_count:
				if _collection_select_option.get_item_metadata(i) == _selected_collection_id:
					_collection_select_option.select(i)
					break
	match _selected_pd2_source:
		PD2Source.ALL:
			_pd2_select_option.selected = 0
		PD2Source.SHARED:
			_pd2_select_option.selected = 1
		PD2Source.COMPENDIUM:
			_pd2_select_option.selected = 2
		PD2Source.CHARACTER:
			for i: int in _pd2_select_option.item_count:
				if _pd2_select_option.get_item_metadata(i) == _selected_character_id:
					_pd2_select_option.select(i)
					break


func _on_source_selected(option_index: int) -> void:
	_selected_source = option_index as Source
	match option_index:
		0:
			_subsource_select_tab.hide()
		1:
			_subsource_select_tab.show()
			_subsource_select_tab.current_tab = 0
		2:
			_subsource_select_tab.show()
			_subsource_select_tab.current_tab = 1
	source_changed.emit()


func _on_pd2_option_selected(option_index: int) -> void:
	match option_index:
		0:
			_selected_pd2_source = PD2Source.ALL
		1:
			_selected_pd2_source = PD2Source.SHARED
		2:
			_selected_pd2_source = PD2Source.COMPENDIUM
		_:
			_selected_pd2_source = PD2Source.CHARACTER
			_selected_character_id = _pd2_select_option.get_item_metadata(option_index)
	source_changed.emit()


func _on_collection_option_selected(option_index: int) -> void:
	if option_index == 0:
		_selected_goblin_source = GoblinSource.ALL
	else:
		_selected_goblin_source = GoblinSource.COLLECTION
		_selected_collection_id = _collection_select_option.get_item_metadata(option_index)
	source_changed.emit()


func get_source_stash_ids() -> Array[int]:
	var stash_ids: Array[int]
	match _selected_source:
		SourceSelector.Source.ALL:
			stash_ids.append_array(StashRegistry.get_all_collection_stash_ids())
			stash_ids.append(StashRegistry.get_pd2_shared_stash_id())
			stash_ids.append(StashRegistry.get_compendium_stash_id())
			stash_ids.append_array(StashRegistry.get_all_character_stash_ids())
		SourceSelector.Source.GOBLIN:
			match _selected_goblin_source:
				SourceSelector.GoblinSource.ALL:
					stash_ids.append_array(StashRegistry.get_all_collection_stash_ids())
				SourceSelector.GoblinSource.COLLECTION:
					stash_ids.append(StashRegistry.get_collection_stash_id(_selected_collection_id))
		SourceSelector.Source.PD2:
			match _selected_pd2_source:
				SourceSelector.PD2Source.ALL:
					stash_ids.append(StashRegistry.get_pd2_shared_stash_id())
					stash_ids.append(StashRegistry.get_compendium_stash_id())
					stash_ids.append_array(StashRegistry.get_all_character_stash_ids())
				SourceSelector.PD2Source.SHARED:
					stash_ids.append(StashRegistry.get_pd2_shared_stash_id())
				SourceSelector.PD2Source.COMPENDIUM:
					stash_ids.append(StashRegistry.get_compendium_stash_id())
				SourceSelector.PD2Source.CHARACTER:
					stash_ids.append(StashRegistry.get_character_stash_id(_selected_character_id))
					stash_ids.append(StashRegistry.get_mercenary_stash_id(_selected_character_id))
	return stash_ids


func get_source_stash_type() -> StashRegistry.StashType:
	match _selected_source:
		Source.ALL, Source.GOBLIN:
			return StashRegistry.StashType.GOBLIN
		Source.PD2:
			match _selected_pd2_source:
				PD2Source.ALL, PD2Source.SHARED:
					return StashRegistry.StashType.PD2_SHARED
				PD2Source.CHARACTER:
					return StashRegistry.StashType.PD2_PERSONAL
				PD2Source.COMPENDIUM:
					return StashRegistry.StashType.PD2_COMPENDIUM
					
	return StashRegistry.StashType.UNKNOWN


func select_default_source() -> void:
	_selected_source = GlobalSettings.default_source as Source
	_selected_goblin_source = GlobalSettings.default_goblin_source as GoblinSource
	var collection_ids := StashRegistry.get_goblin_collection_ids()
	if collection_ids.size() - 1 >= GlobalSettings.default_collection:
		_selected_collection_id = collection_ids[GlobalSettings.default_collection]
	else:
		_selected_collection_id = StashRegistry.get_main_collection_id()
	_update_stash_select_options()
	_sync_selected_options()
	_on_source_selected(_selected_source)


func is_source_virtual() -> bool:
	match _selected_source:
		SourceSelector.Source.ALL:
			return true
		SourceSelector.Source.GOBLIN:
			match _selected_goblin_source:
				SourceSelector.GoblinSource.ALL:
					return true
		SourceSelector.Source.PD2:
			match _selected_pd2_source:
				SourceSelector.PD2Source.ALL:
					return true
	return false
