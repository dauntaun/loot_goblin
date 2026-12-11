class_name CollectionManager
extends Control


@onready var _tree: Tree = %Tree
@onready var _rename_button: Button = %RenameButton
@onready var _remove_button: Button = %RemoveButton
@onready var _add_button: Button = %AddButton
@onready var _move_up_button: Button = %MoveUpButton
@onready var _move_down_button: Button = %MoveDownButton


func _ready() -> void:
	_rename_button.pressed.connect(_rename_selected_collection)
	_add_button.pressed.connect(_add_new_collection)
	_remove_button.pressed.connect(_remove_collection)
	_move_up_button.pressed.connect(_move_collection.bind(-1))
	_move_down_button.pressed.connect(_move_collection.bind(1))
	_tree.set_column_title(0, "Collection")
	_tree.set_column_title(1, "Items")
	_tree.set_column_title_alignment(0, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.set_column_title_alignment(1, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.set_column_expand_ratio(0, 3)
	refresh()
	_tree.item_selected.connect(_on_item_selected)
	_tree.item_activated.connect(_rename_selected_collection)
	_tree.item_edited.connect(_on_collection_renamed)


func refresh() -> void:
	_tree.clear()
	_tree.create_item() # Root
	_disable_conditional_buttons(true)
	_add_button.disabled = CommandQueue.is_command_queue_blocked()
	var collection_ids := StashRegistry.get_goblin_collection_ids()
	for collection_id: int in collection_ids:
		var row := _tree.create_item()
		row.set_text(0, StashRegistry.get_collection_name(collection_id))
		var stash_id := StashRegistry.get_collection_stash_id(collection_id)
		var stash_view := StashRegistry.get_stash_view(stash_id)
		row.set_text(1, str(stash_view.get_item_count()))
		row.set_metadata(0, collection_id)


func _add_new_collection() -> void:
	var row := _tree.create_item()
	var new_name := _get_new_collection_name()
	row.set_text(0, new_name)
	row.set_text(1, "0")
	row.select(0)
	var add_collection_record := CommandQueue.AddCollectionCommand.new(new_name)
	CommandQueue.record_command(add_collection_record)
	row.set_metadata(0, add_collection_record.collection_id)
	_on_item_selected()


func _get_new_collection_name() -> String:
	var existing_names: Array[String]
	for collection_id: int in StashRegistry.get_goblin_collection_ids():
		existing_names.append(StashRegistry.get_collection_name(collection_id))
	
	var base_name := "New collection"
	if not existing_names.has(base_name):
		return base_name
	
	var suffix := 2
	while existing_names.has("%s %d" % [base_name, suffix]):
		suffix += 1
	return "%s %d" % [base_name, suffix]


func _rename_selected_collection() -> void:
	if _tree.get_selected().get_index() == 0:
		return
	if _tree.get_selected_column() != 0:
		return
	_tree.edit_selected(true)


func _on_collection_renamed() -> void:
	var row := _tree.get_selected()
	if not row.get_metadata(0) or _tree.get_selected_column() != 0:
		return
	var chosen_name := row.get_text(0)
	
	var collection_id: int = row.get_metadata(0)
	if chosen_name == StashRegistry.get_collection_name(collection_id):
		return
	var rename_collection_record := CommandQueue.RenameCollectionCommand.new(collection_id, chosen_name)
	CommandQueue.record_command(rename_collection_record)


func _on_item_selected() -> void:
	var row := _tree.get_selected()
	if not row.get_metadata(0):
		_disable_conditional_buttons(true)
	var item_count := row.get_text(1).to_int()
	var main_index := row.get_index() == 0
	_rename_button.disabled = main_index
	_remove_button.disabled = main_index or item_count > 0
	_move_up_button.disabled = main_index or row.get_index() == 1
	_move_down_button.disabled = main_index or row.get_index() == _tree.get_root().get_child_count() - 1


func _remove_collection() -> void:
	var row := _tree.get_selected()
	if not row.get_metadata(0):
		return
	var collection_id: int = row.get_metadata(0)
	var delete_collection_record := CommandQueue.DeleteCollectionCommand.new(collection_id)
	CommandQueue.record_command(delete_collection_record)
	row.free()
	_disable_conditional_buttons(true)


func _move_collection(direction: int) -> void:
	var row := _tree.get_selected()
	var collection_id: int = row.get_metadata(0)
	if not collection_id:
		return
	
	var index := row.get_index()
	var new_index := index + direction
	if new_index < 1 or new_index >= _tree.get_root().get_child_count():
		return
	var move_collection_record := CommandQueue.MoveCollectionCommand.new(collection_id, new_index)
	CommandQueue.record_command(move_collection_record)
	refresh()
	var next_row := _tree.get_root().get_child(new_index)
	_tree.set_selected(next_row, 0)


func _disable_conditional_buttons(disable: bool) -> void:
	_rename_button.disabled = disable
	_remove_button.disabled = disable
	_move_up_button.disabled = disable
	_move_down_button.disabled = disable
