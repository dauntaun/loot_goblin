@abstract
class_name BasicItemListController

@warning_ignore("unused_signal")
signal items_selected(items: Array[D2Item])
@warning_ignore("unused_signal")
signal sort_requested(sort_key: ItemSorter.SortKey, sort_ascending: bool)
@warning_ignore("unused_signal")
signal double_clicked

@warning_ignore("unused_private_class_variable")
var _selected_items: Array[D2Item]


@warning_ignore("unused_parameter")
func accept_sort(sort_key: ItemSorter.SortKey, sort_ascending: bool) -> void:
	pass
func get_max_items_per_page() -> int:
	return 50
@abstract func rebuild_display(items: Array[D2Item]) -> void
@abstract func clear_selection() -> void
@abstract func select_all_items() -> void
@abstract func get_control() -> Control
