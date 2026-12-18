class_name CompendiumPageGUI
extends Control

@export var type: Grail.GrailType
@export var main_filters: Control

@onready var _tree: Tree = %Tree
@onready var _owned_filter: OptionButton = %OwnedFilter
@onready var _discovered_filter: OptionButton = %DiscoveredFilter
@onready var _completion_label: Label = %CompletionLabel
@onready var _page_controls: PageControls = %PageControls


func _ready() -> void:
	# Setup page controls
	_page_controls.page_changed.connect(_apply_grail_filters)
	# Setup filters
	for i: int in main_filters.get_child_count():
		var button: Button = main_filters.get_child(i)
		button.pressed.connect(_apply_grail_filters)
	_owned_filter.item_selected.connect(_apply_grail_filters.unbind(1))
	_discovered_filter.item_selected.connect(_apply_grail_filters.unbind(1))
	Grail.compendium_changed.connect(_apply_grail_filters)
	# Setup tree
	_tree.set_column_title(0, "◇") # ⯁ ◇ ⟡ ❖ ⬦
	_tree.set_column_title(1, "Item")
	_tree.set_column_title(2, "rLvL")
	_tree.set_column_title_alignment(2, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.set_column_title(3, "qLvL")
	_tree.set_column_title_alignment(3, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.set_column_title(4, "TC")
	_tree.set_column_title_alignment(4, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.set_column_expand(0, false)
	_tree.set_column_expand_ratio(2, false)
	_tree.set_column_expand_ratio(3, false)
	_tree.set_column_expand_ratio(4, false)
	_tree.set_column_custom_minimum_width(4, 48)


func init_compendium_page() -> void:
	_apply_grail_filters()


func _apply_grail_filters() -> void:
	var category := _which_category_filter_button_is_pressed()
	var filtered_entries := Grail.get_entries(type, category, _discovered_filter.selected, _owned_filter.selected)
	
	_page_controls.set_item_count(filtered_entries.size())
	var paged_entries := _page_controls.get_page_items(filtered_entries)
	
	_build_tree(paged_entries)
	_update_completion_label(category)


func _build_tree(entries: Array[GrailEntry]) -> void:
	_tree.clear()
	_tree.create_item() # Root
	for entry: GrailEntry in entries:
		var row := _tree.create_item()
		row.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
		row.set_checked(0, entry.discovered)
		row.set_text(1, entry.item_name)
		if entry.owned:
			var color := D2Colors.COLOR_UNIQUE if entry.item_rarity == D2Item.ItemRarity.UNIQUE else D2Colors.COLOR_SET
			row.set_custom_color(1, color)
			row.set_metadata(0, entry.item)
		else:
			row.set_custom_color(1, D2Colors.COLOR_GRAY)
		row.set_text(2, str(entry.req_level))
		row.set_text(3, str(entry.item_qlvl) if entry.item_qlvl != 0 else "")
		row.set_text(4, entry.item_tc)
		if entry.item_tc == "TC87":
			row.set_custom_color(4, D2Colors.COLOR_CRAFTED)


func _update_completion_label(category: int) -> void:
	var completion := Grail.get_completion(type, category)
	var completion_percent := floori(float(completion.discovered) / float(completion.total) * 100.0)
	_completion_label.text = "%d%% (%d/%d)" % [completion_percent, completion.discovered, completion.total]


func _which_category_filter_button_is_pressed() -> int:
	for i: int in main_filters.get_child_count():
		var button: Button = main_filters.get_child(i)
		if button.button_pressed:
			return i
	return -1
