class_name GoblinSaveFile
extends BasicSaveFile

const EXTENSION := "gstash"
# Main header 50 bytes
const FILE_HEADER := 0x00424F47 ## GOB
const FILE_VERSION_BYTE_OFFSET := 4 ## 2 bytes
const FILE_VERSION_ONE := 1
const COLLECTIONS_COUNT_BYTE_OFFSET := 48 ## 2 bytes
const MAIN_COLLECTION_START_BYTE_OFFSET := 50
const MAIN_COLLECTION_NAME := "Main"

var collections: Array[GoblinCollection]


func load_file() -> D2ParseError:
	# Main parsing
	var header := data.decode_u32(0)
	if header != FILE_HEADER:
		var error := D2ParseError.new("Unknown Goblin file header")
		return error
	var file_version := data.decode_u16(FILE_VERSION_BYTE_OFFSET)
	if file_version != FILE_VERSION_ONE:
		var error := D2ParseError.new("Unknown Goblin file version")
		return error
	var collections_count := data.decode_u16(COLLECTIONS_COUNT_BYTE_OFFSET)
	if collections_count < 1:
		var error := D2ParseError.new("No collections found")
		return error
	
	# Collections parsing
	var cursor := BitCursor.new(data, MAIN_COLLECTION_START_BYTE_OFFSET << 3)
	for i: int in collections_count:
		var collection := GoblinCollection.new()
		var error := collection.parse_from_cursor(cursor)
		if error:
			return error
		collections.append(collection)
		collection.item_list.bytes_shifted.connect(_update_collection_offsets)
	
	if not collections[0].name == MAIN_COLLECTION_NAME:
		var error := D2ParseError.new("Unknown main collection")
		return error
	
	return null


func save_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if data.is_empty():
		write_header()
	for collection: GoblinCollection in collections:
		collection.item_list.write_item_count()
	data.encode_u16(COLLECTIONS_COUNT_BYTE_OFFSET, collections.size())
	file.store_buffer(data)
	file.close()
	save_timestamp = FileAccess.get_modified_time(path)
	load_timestamp = FileAccess.get_access_time(path)


func verify_headers() -> bool:
	var result: bool
	for collection: GoblinCollection in collections:
		result = collection.verify_headers()
	return result


func write_header() -> void:
	data.resize(124)
	# Main header
	data.encode_u32(0, FILE_HEADER)
	data.encode_u16(FILE_VERSION_BYTE_OFFSET, FILE_VERSION_ONE)
	data.encode_u16(COLLECTIONS_COUNT_BYTE_OFFSET, 1)
	# Main collection header
	var main := GoblinCollection.new()
	main._data = data
	main._start_byte = MAIN_COLLECTION_START_BYTE_OFFSET
	main.name = MAIN_COLLECTION_NAME
	main.write_headers()
	main.init_item_list()
	collections.append(main)


func append_collection(collection: GoblinCollection) -> void:
	collection._start_byte = data.size()
	collection.item_list._start_byte = data.size() + GoblinCollection.ITEM_LIST_BYTE_OFFSET
	data.append_array(collection._data)
	collection._data = data
	collection.item_list._data = data
	collection.item_list._end_byte = data.size()
	collections.append(collection)
	collection.item_list.bytes_shifted.connect(_update_collection_offsets)


func delete_collection(collection_id: int) -> void:
	var collection := _get_collection_by_id(collection_id)
	if not collection:
		push_error("Trying to delete non-existing collection")
		return
	if collection == collections[0]:
		push_error("Trying to delete main collection")
		return
	
	var start_byte := collection._start_byte
	var length := collection.item_list.get_end_byte() - start_byte
	BitFieldIO.remove_section(data, start_byte, length)
	collection.item_list.bytes_shifted.disconnect(_update_collection_offsets)
	collections.erase(collection)
	
	_update_collection_offsets(-length, start_byte)


func reorder_collection(collection_id: int, new_index: int) -> void:
	var collection := _get_collection_by_id(collection_id)
	if not collection:
		push_error("Trying to reorder non-existing collection")
		return
	
	var old_index := collections.find(collection)
	if new_index > collections.size() or new_index == 0 or old_index == new_index:
		push_error("Trying to reorder collection to invalid index")
		return
	
	# Extract the serialized section.
	var start_byte := collection._start_byte
	var end_byte := collection.item_list.get_end_byte()
	var length := end_byte - start_byte
	var section := data.slice(start_byte, end_byte)
	
	# Remove the section from the binary data.
	BitFieldIO.remove_section(data, start_byte, length)
	
	# Remove it from the logical collection ordering.
	collections.remove_at(old_index)
	
	# Adjust the offsets of the collections that were after the removed section.
	_update_collection_offsets(-length, start_byte)
	
	# Determine the insertion byte offset in the updated ordering.
	var new_start_byte: int
	if new_index == collections.size():
		new_start_byte = data.size()
	else:
		new_start_byte = collections[new_index]._start_byte
	
	# Insert the serialized section at the new location.
	BitFieldIO.insert_section(data, new_start_byte, section)
	
	# Shift the offsets of collections displaced by the insertion.
	_update_collection_offsets(length, new_start_byte)
	
	# Update the moved collection's own offsets.
	collection._start_byte = new_start_byte
	collection.item_list._start_byte = new_start_byte + GoblinCollection.ITEM_LIST_BYTE_OFFSET
	collection.item_list._end_byte = new_start_byte + length
	
	# Restore the logical ordering.
	collections.insert(new_index, collection)


func _update_collection_offsets(delta: int, from_offset: int) -> void:
	for collection: GoblinCollection in collections:
		if collection._start_byte >= from_offset:
			collection._start_byte += delta
			collection.item_list._start_byte += delta
			collection.item_list._end_byte += delta


func _get_collection_by_id(collection_id: int) -> GoblinCollection:
	for collection: GoblinCollection in collections:
		if collection_id == collection.collection_id:
			return collection
	return null


class GoblinCollection: # 74 bytes
	const COLLECTION_HEADER := 0x4743 ## CG / 2 bytes
	const COLLECTION_NAME_BYTE_OFFSET := 20 ## Relative to start
	const COLLECTION_NAME_BYTE_LENGTH := 50 ## Null terminates string
	const ITEM_LIST_BYTE_OFFSET := 70 ## Relative to start
	
	static var collection_id_counter := 0
	
	var collection_id: int
	var name: String
	var item_list: D2ItemList
	
	var _start_byte: int
	var _data: PackedByteArray
	
	
	func _init() -> void:
		collection_id = collection_id_counter
		collection_id_counter += 1
	
	
	func parse_from_cursor(cursor: BitCursor) -> D2ParseError:
		_data = cursor._data
		_start_byte = cursor._bit_pos >> 3
		var start_bit := cursor._bit_pos
		var collection_header := cursor.read_bits(2 << 3)
		if collection_header != COLLECTION_HEADER:
			var error := D2ParseError.new("Unknown Goblin collection header")
			return error
		cursor.set_at(start_bit + (COLLECTION_NAME_BYTE_OFFSET << 3))
		var collection_name: String = ""
		for i: int in COLLECTION_NAME_BYTE_LENGTH:
			var char_code := cursor.read_bits(8)
			if char_code == 0:
				break
			collection_name += char(char_code)
		name = collection_name
		cursor.set_at(start_bit + (ITEM_LIST_BYTE_OFFSET << 3))
		item_list = D2ItemList.new()
		
		var _error := item_list.parse_from_cursor(cursor)
		return _error
	
	
	func write_headers() -> void:
		_data.encode_u16(_start_byte, COLLECTION_HEADER) # Collection header
		write_name()
		_data.encode_u16(_start_byte + ITEM_LIST_BYTE_OFFSET, ItemParser.ITEM_SIGNATURE) # Item list header
	
	
	func verify_headers() -> bool:
		return _data.decode_u16(_start_byte) == COLLECTION_HEADER and item_list.verify_header()
	
	
	func init_item_list() -> void:
		item_list = D2ItemList.new()
		item_list._data = _data
		item_list._start_byte = _start_byte + ITEM_LIST_BYTE_OFFSET
		item_list._end_byte = item_list._start_byte + 4
	
	
	func write_name() -> void:
		var name_bytes := name.to_ascii_buffer()
		if name_bytes.size() >= COLLECTION_NAME_BYTE_LENGTH:
			return
			
		for i: int in COLLECTION_NAME_BYTE_LENGTH:
			var char_byte := name_bytes[i] if i < name_bytes.size() else 0
			_data.encode_u8(_start_byte + COLLECTION_NAME_BYTE_OFFSET + i, char_byte)
