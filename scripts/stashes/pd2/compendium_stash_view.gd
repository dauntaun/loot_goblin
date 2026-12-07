class_name CompendiumStashView
extends BasicStashView


func can_add_items(
		items: Array[D2Item],
		_page_index: int,
		_item_location := D2Item.ItemLocation.STORED,
		_store_location := D2Item.StoreLocation.NONE) -> bool:
	
	var seen_unique_ids: Array[int]
	var seen_set_ids: Array[int]
	
	for item: D2Item in items:
		if not item.is_identified:
			return false
		match item.rarity:
			D2Item.ItemRarity.UNIQUE:
				if not Grail.can_accept_unique(item.unique_id):
					return false
				
				for seen_id: int in seen_unique_ids:
					if Grail.are_uniques_mutually_exclusive(item.unique_id, seen_id):
						return false
						
				if seen_unique_ids.has(item.unique_id):
					return false
				
				seen_unique_ids.append(item.unique_id)
				
			D2Item.ItemRarity.SET:
				if not Grail.can_accept_set(item.set_id) or seen_set_ids.has(item.set_id):
					return false
					
				seen_set_ids.append(item.set_id)
			_:
				return false
	return true


func get_placement(
		_item: D2Item,
		_page_index: int,
		_item_location := D2Item.ItemLocation.STORED,
		_store_location := D2Item.StoreLocation.NONE) -> ItemPlacement:
	var placement := ItemPlacement.new()
	placement.location_id = D2Item.ItemLocation.STORED
	placement.equipped_id = D2Item.EquipLocation.NONE
	placement.store_id = D2Item.StoreLocation.COMPENDIUM
	return placement
