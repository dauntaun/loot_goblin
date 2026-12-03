# StashRegistry
extends Node

signal registration_completed
signal collections_changed

enum StashType {UNKNOWN, GOBLIN, PD2_SHARED, PD2_MATERIALS, PD2_PERSONAL, PD2_COMPENDIUM}

var _stash_register: Dictionary[int, Dictionary]

# PD2 register
var _pd2_shared_stash_id := -1
var _pd2_shared_save: PD2SaveFile
var _character_register: Dictionary[int, Dictionary] # {"name": String, "char_stash": stash_id, "merc_stash": stash_id}
var _character_stash_ids: Array[int]
# Goblin register
var _goblin_main_stash_id := -1
var _goblin_main_collection_id := -1
var _goblin_save: GoblinSaveFile
var _collection_register: Dictionary[int, GoblinSaveFile.GoblinCollection] ## collection_id -> collection
var _collection_ids: Array[int]
# Compendium register
var _compendium_stash_id := -1
var _compendium_save: CompendiumSaveFile


func complete_registration() -> void:
	registration_completed.emit()


func unregister_all_stashes() -> void:
	ItemRegistry.unregister_all_items()
	_pd2_shared_stash_id = -1
	_pd2_shared_save = null
	_goblin_main_collection_id = -1
	_goblin_main_stash_id = -1
	_goblin_save = null
	_compendium_stash_id = -1
	_compendium_save = null
	_stash_register.clear()
	_character_register.clear()
	_collection_register.clear()
	_character_stash_ids.clear()
	_collection_ids.clear()


func register_save_file(save_file: BasicSaveFile) -> void:
	if save_file is GoblinSaveFile:
		register_goblin_save(save_file)
	elif save_file is PD2SaveFile:
		register_pd2_shared_save(save_file)
	elif save_file is D2CharacterSaveFile:
		register_character_save(save_file)
	elif save_file is CompendiumSaveFile:
		register_compendium_save(save_file)


func register_goblin_save(save_file: GoblinSaveFile) -> void:
	# Unregister
	unregister_goblin_save()
	# Register
	for collection: GoblinSaveFile.GoblinCollection in save_file.collections:
		if collection.name == "Main":
			_goblin_main_stash_id = collection.item_list.stash_id
			_goblin_main_collection_id = collection.collection_id
		_collection_register[collection.collection_id] = collection
		_collection_ids.append(collection.collection_id)
		_register_stash(
			collection.item_list.stash_id,
			StashType.GOBLIN,
			collection.item_list,
			collection.item_list.get_itemlist(),
			save_file,
			"Goblin" + "/" + collection.name,
			collection.collection_id)
	_goblin_save = save_file


func unregister_goblin_save() -> void:
	for collection_id: int in _collection_register:
		var stash_id := _collection_register[collection_id].item_list.stash_id
		_stash_register.erase(stash_id)
		ItemRegistry.unregister_items_from_stash(stash_id)
	_collection_register.clear()
	_collection_ids.clear()
	_goblin_main_collection_id = -1
	_goblin_main_stash_id = -1
	_goblin_save = null


func register_pd2_shared_save(save_file: PD2SaveFile) -> void:
	# Unregister
	unregister_pd2_shared_save()
	# Register
	if save_file:
		var stash_id := save_file.item_list.stash_id
		_register_stash(stash_id, StashType.PD2_SHARED, save_file.item_list, save_file.item_list.get_pd2pages(), save_file, "PD2 Shared")
		_pd2_shared_stash_id = stash_id
		_pd2_shared_save = save_file


func unregister_pd2_shared_save() -> void:
	_stash_register.erase(_pd2_shared_stash_id)
	ItemRegistry.unregister_items_from_stash(_pd2_shared_stash_id)
	_pd2_shared_stash_id = -1
	_pd2_shared_save = null


func register_character_save(save_file: D2CharacterSaveFile) -> void:
	_character_register[save_file.character_id] = {
		"name": save_file.character_name,
		"char_stash": save_file.item_list.stash_id,
		"merc_stash": save_file.merc_item_list.stash_id if save_file.has_mercenary else -1}
	_register_stash(
		save_file.item_list.stash_id,
		StashType.PD2_PERSONAL,
		save_file.item_list,
		save_file.item_list.get_char_view(),
		save_file,
		save_file.character_name,
		-1,
		save_file.character_id
	)
	_character_stash_ids.append(save_file.item_list.stash_id)
	if save_file.has_mercenary:
		_register_stash(
			save_file.merc_item_list.stash_id,
			StashType.PD2_PERSONAL,
			save_file.merc_item_list,
			save_file.merc_item_list.get_char_view(),
			save_file,
			save_file.character_name + "/" + "Merc",
			-1,
			save_file.character_id
		)
		_character_stash_ids.append(save_file.merc_item_list.stash_id)


func unregister_character_save_files() -> void:
	for stash_id: int in get_all_character_stash_ids():
		_stash_register.erase(stash_id)
		ItemRegistry.unregister_items_from_stash(stash_id)
	_character_register.clear()
	_character_stash_ids.clear()


func register_compendium_save(save_file: CompendiumSaveFile) -> void:
	_compendium_save = save_file
	_compendium_stash_id = save_file.item_list.stash_id
	_register_stash(
		_compendium_stash_id,
		StashType.PD2_COMPENDIUM,
		save_file.item_list,
		save_file.item_list.get_compendium_view(),
		save_file,
		"Compendium"
	)


func unregister_compendium_save() -> void:
	_stash_register.erase(_compendium_stash_id)
	ItemRegistry.unregister_items_from_stash(_compendium_stash_id)
	_compendium_stash_id = -1
	_compendium_save = null


func _register_stash(
		stash_id: int,
		type: StashType,
		data: D2ItemList,
		view: BasicStashView,
		save_file: BasicSaveFile,
		stash_name: String,
		collection_id := -1,
		character_id := -1) -> void:
	
	_stash_register[stash_id] = {
		"type": type, "data": data, "view": view, "save": save_file, "name": stash_name,
		"collection_id": collection_id, "character_id": character_id
		}

# ===== Stash getters =====

func get_stash_type(stash_id: int) -> StashType:
	if has_stash(stash_id):
		return _stash_register[stash_id].type
	else:
		return StashType.UNKNOWN


func get_stash_data(stash_id: int) -> D2ItemList:
	return _stash_register[stash_id].data


func get_stash_view(stash_id: int) -> BasicStashView:
	return _stash_register[stash_id].view


func get_stash_save(stash_id: int) -> BasicSaveFile:
	return _stash_register[stash_id].save


func get_stash_name(stash_id: int) -> String:
	return _stash_register[stash_id]["name"]


func has_stash(stash_id: int) -> bool:
	return _stash_register.has(stash_id)

# ===== PD2 getters =====

func is_pd2_shared_registered() -> bool:
	return _pd2_shared_save != null


func get_pd2_shared_stash_id() -> int:
	return _pd2_shared_stash_id


func get_character_stash_id(character_id: int) -> int:
	if _character_register.has(character_id):
		return _character_register[character_id].char_stash
	return -1


func get_mercenary_stash_id(character_id: int) -> int:
	return _character_register[character_id].merc_stash


func get_all_character_stash_ids_from_character_id(character_id: int) -> Array[int]:
	var stash_ids: Array[int]
	var char_stash := get_character_stash_id(character_id)
	var merc_stash := get_mercenary_stash_id(character_id)
	if char_stash != -1:
		stash_ids.append(char_stash)
	if merc_stash != -1:
		stash_ids.append(merc_stash)
	return stash_ids


func get_character_id_from_stash_id(stash_id: int) -> int:
	return _stash_register[stash_id]["character_id"]


func get_character_files() -> Array[D2CharacterSaveFile]:
	var files: Array[D2CharacterSaveFile]
	for character: Dictionary in _character_register.values():
		var file := get_stash_save(character.char_stash)
		files.append(file)
	return files


func get_character_names() -> Array[String]:
	var names: Array[String]
	for character: Dictionary in _character_register.values():
		names.append(character.name)
	return names


func get_character_ids() -> Array[int]:
	return _character_register.keys()


func get_all_character_stash_ids() -> Array[int]:
	return _character_stash_ids


func has_registered_characters() -> bool:
	return not _character_register.is_empty()


func get_pd2_shared_save_file() -> PD2SaveFile:
	return _pd2_shared_save

# ===== Compendium getters =====

func is_compendium_registered() -> bool:
	return _compendium_save != null


func get_compendium_stash_id() -> int:
	return _compendium_stash_id


func get_compendium_save_file() -> CompendiumSaveFile:
	return _compendium_save

# ===== Goblin getters =====

func is_goblin_registered() -> bool:
	return _goblin_save != null


func has_collection(collection_id: int) -> bool:
	return _collection_register.has(collection_id)


func get_all_collection_stash_ids() -> Array[int]:
	var stash_ids: Array[int]
	for collection_id: int in _collection_ids:
		stash_ids.append(_collection_register[collection_id].item_list.stash_id)
	return stash_ids


func get_collection_stash_id(collection_id: int) -> int:
	if collection_id != -1:
		var collection := _collection_register[collection_id]
		return collection.item_list.stash_id
	else:
		return -1


func get_collection_name(collection_id: int) -> String:
	return _collection_register[collection_id].name


func get_goblin_collection(collection_id: int) -> GoblinSaveFile.GoblinCollection:
	return _collection_register[collection_id]


func get_goblin_collection_ids() -> Array[int]:
	return _collection_ids


func get_collection_count() -> int:
	return _collection_ids.size()


func get_main_collection_id() -> int:
	return _goblin_main_collection_id


func get_collection_id_by_index(index: int) -> int:
	if index < _collection_ids.size():
		return _collection_ids[index]
	return -1


func get_collection_id_from_stash_id(stash_id: int) -> int:
	return _stash_register[stash_id]["collection_id"]


func get_main_collection_stash_id() -> int:
	return _goblin_main_stash_id


func get_goblin_save_file() -> GoblinSaveFile:
	return _goblin_save


func get_goblin_stash_id(collection_id: int) -> int:
	if _collection_register.has(collection_id):
		return _collection_register[collection_id].item_list.stash_id
	else:
		return -1


func get_collection_index(collection_id) -> int:
	return _collection_ids.find(collection_id)

# ===== Goblin setters =====

func register_new_collection(collection: GoblinSaveFile.GoblinCollection) -> void:
	_collection_register[collection.collection_id] = collection
	_collection_ids.append(collection.collection_id)
	_register_stash(
		collection.item_list.stash_id,
		StashType.GOBLIN,
		collection.item_list,
		collection.item_list.get_itemlist(),
		get_goblin_save_file(),
		"Goblin" + "/" + collection.name,
		collection.collection_id)
	collections_changed.emit()


func unregister_collection_index(collection_id: int) -> void:
	_collection_ids.erase(collection_id)
	collections_changed.emit()


func unregister_collection(collection_id: int) -> void:
	var stash_id := get_collection_stash_id(collection_id)
	_stash_register.erase(stash_id)
	_collection_register.erase(collection_id)
	_collection_ids.erase(collection_id)
	collections_changed.emit()


func reregister_collection_name(collection_id: int, new_name: String) -> void:
	var stash_id := get_collection_stash_id(collection_id)
	_collection_register[collection_id].name = new_name
	_stash_register[stash_id]["name"] = "Goblin" + "/" + new_name
	collections_changed.emit()


func reregister_collection_index(collection_id, new_index: int) -> void:
	_collection_ids.erase(collection_id)
	_collection_ids.insert(new_index, collection_id)
	collections_changed.emit()
