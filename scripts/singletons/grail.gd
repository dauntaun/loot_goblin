# Grail
extends Node

enum GrailType {UNIQUE, SET}
enum FilterCondition {ANY, YES, NO}
enum UniqueCategory {
	ALL, HELM, CHEST, SHIELD, GLOVES, BOOTS, BELT, QUIVER, AMULET, RING, CHARM, AXE,
	MACE, SWORD, DAGGER, THROWING, SPEAR, POLEARM, BOW, CROSSBOW, STAFF, WAND, CLAW, ORB}
enum SetCategory {ALL, COMMON, UNCOMMON, CLASS}

signal compendium_changed

const set_subcategories: Array[String] = ["Civerb's Vestments", "Hsarus' Defense", "Cleglaw's Brace", "Iratha's Finery", "Isenhart's Armory", "Vidala's Rig", "Milabrega's Regalia", "Cathan's Traps", "Tancred's Battlegear", "Sigon's Complete Steel", "Infernal Tools", "Berserker's Arsenal", "Death's Disguise", "Angelic Raiment", "Arctic Gear", "Arcanna's Tricks", "The Disciple", "Heaven's Brethren", "Orphan's Call", "Hwanin's Majesty", "Sazabi's Grand Tribute", "Bul-Kathos' Children", "Cow King's Leathers", "Naj's Ancient Vestige", "Sander's Folly", "Natalya's Odium", "Aldur's Watchtower", "Immortal King", "Tal Rasha's Wrappings", "Griswold's Legacy", "Trang-Oul's Avatar", "M'avina's Battle Hymn"]
const common_sets: Array[String] = ["Civerb's Vestments", "Hsarus' Defense", "Cleglaw's Brace", "Iratha's Finery", "Isenhart's Armory", "Vidala's Rig", "Milabrega's Regalia", "Cathan's Traps", "Tancred's Battlegear", "Sigon's Complete Steel", "Infernal Tools", "Berserker's Arsenal", "Death's Disguise", "Angelic Raiment", "Arctic Gear", "Arcanna's Tricks"]
const uncommon_sets: Array[String] = ["The Disciple", "Heaven's Brethren", "Orphan's Call", "Hwanin's Majesty", "Sazabi's Grand Tribute", "Bul-Kathos' Children", "Cow King's Leathers", "Naj's Ancient Vestige", "Sander's Folly"]
const class_sets: Array[String] = ["Natalya's Odium", "Aldur's Watchtower", "Immortal King", "Tal Rasha's Wrappings", "Griswold's Legacy", "Trang-Oul's Avatar", "M'avina's Battle Hymn"]

var grail_uniques: Dictionary[int, GrailEntry] ## unique_id -> GrailEntry
var grail_sets: Dictionary[int, GrailEntry]

var unique_completion: Dictionary[int, Dictionary] ## category -> {"discovered": int, "total": int}
var set_completion: Dictionary[int, Dictionary] ## category -> {"discovered": int, "total": int} 

var _initialized: bool


func update_grail() -> void:
	# Reset
	if _initialized:
		_reset_grail(grail_uniques.values())
		_reset_grail(grail_sets.values())
		_reset_completion(unique_completion)
		_reset_completion(set_completion)
	_initialized = true
	if StashRegistry.is_compendium_registered():
		var stash_id := StashRegistry.get_compendium_stash_id()
		var compendium_view := StashRegistry.get_stash_view(stash_id)
		if not compendium_view.item_added.is_connected(_on_item_added_to_compendium):
			compendium_view.item_added.connect(_on_item_added_to_compendium)
		if not compendium_view.item_removed.is_connected(_on_item_removed_from_compendium):
			compendium_view.item_removed.connect(_on_item_removed_from_compendium)
		for item: D2Item in compendium_view.get_items():
			match item.rarity:
				D2Item.ItemRarity.UNIQUE:
					grail_uniques[item.unique_id].owned = true
					grail_uniques[item.unique_id].item = item
				D2Item.ItemRarity.SET:
					grail_sets[item.set_id].owned = true
					grail_sets[item.set_id].item = item
	
	if StashRegistry.is_pd2_shared_registered():
		var discovery := StashRegistry.get_pd2_shared_save_file().discovery
		for unique_id: int in discovery.discovered_unique_ids:
			grail_uniques[unique_id].discovered = true
			var entry := grail_uniques[unique_id]
			unique_completion[entry.main_category].discovered += 1
			unique_completion[0].discovered += 1
		for set_id: int in discovery.discovered_set_ids:
			grail_sets[set_id].discovered = true
			var entry := grail_sets[set_id]
			set_completion[entry.main_category].discovered += 1
			set_completion[0].discovered += 1


func get_entries(grail: GrailType, category_index := -1, discovered := FilterCondition.ANY, owned := FilterCondition.ANY) -> Array[GrailEntry]:
	var entries: Array[GrailEntry]
	var values: Array[GrailEntry] = grail_uniques.values() if grail == GrailType.UNIQUE else grail_sets.values()
	
	for entry: GrailEntry in values:
		var is_discovered := entry.discovered
		var is_owned := entry.owned
		
		if grail == GrailType.UNIQUE:
			var paired := _get_paired_entry(entry)
			if paired:
				if entry.txt_id > paired.txt_id:
					continue
					
				is_discovered = entry.discovered or paired.discovered
				is_owned = entry.owned or paired.owned
				
				if paired.owned or (paired.discovered and not entry.discovered):
					entry = paired
					
		if category_index > 0 and entry.main_category != category_index:
			continue
		
		if discovered == FilterCondition.YES and not is_discovered:
			continue
		elif discovered == FilterCondition.NO and is_discovered:
			continue
		
		if owned == FilterCondition.YES and not is_owned:
			continue
		elif owned == FilterCondition.NO and is_owned:
			continue
		entries.append(entry)
		
	return entries


func can_accept_unique(unique_id: int) -> bool:
	if not grail_uniques.has(unique_id):
		return false
	
	var entry := grail_uniques[unique_id]
	if entry.owned:
		return false
	
	var paired := _get_paired_entry(entry)
	return not paired or not paired.owned


func are_uniques_mutually_exclusive(a_id: int, b_id: int) -> bool:
	return grail_uniques[a_id].paired_id == b_id and grail_uniques[b_id].paired_id == a_id


func can_accept_set(set_id: int) -> bool:
	return grail_sets.has(set_id) and not grail_sets[set_id].owned


func get_completion(grail: GrailType, category_index: int) -> Dictionary:
	if grail == GrailType.UNIQUE:
		return unique_completion[category_index]
	else:
		return set_completion[category_index]


func _reset_grail(grail: Array[GrailEntry]) -> void:
	for entry: GrailEntry in grail:
		entry.item = null
		entry.owned = false
		entry.discovered = false


func _get_paired_entry(entry: GrailEntry) -> GrailEntry:
	return grail_uniques.get(entry.paired_id)


func _reset_completion(completion: Dictionary) -> void:
	for category: int in completion:
		completion[category].discovered = 0
		completion[category].owned = 0


func _on_item_added_to_compendium(item: D2Item) -> void:
	if item.rarity == D2Item.ItemRarity.UNIQUE:
		grail_uniques[item.unique_id].owned = true
		grail_uniques[item.unique_id].item = item
	elif item.rarity == D2Item.ItemRarity.SET:
		grail_sets[item.set_id].owned = true
		grail_sets[item.set_id].item = item
	compendium_changed.emit()


func _on_item_removed_from_compendium(item: D2Item) -> void:
	if item.rarity == D2Item.ItemRarity.UNIQUE:
		grail_uniques[item.unique_id].owned = false
		grail_uniques[item.unique_id].item = null
	elif item.rarity == D2Item.ItemRarity.SET:
		grail_sets[item.set_id].owned = false
		grail_sets[item.set_id].item = null
	compendium_changed.emit()
