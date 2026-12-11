class_name CompendiumSaveFile
extends BasicSaveFile

const EXTENSION := "compendium"
const COMPENDIUM_HEADER := 0xBC55BC55
const FILE_VERSION_BYTE_OFFSET := 4
const FILE_VERSION_ONE := 1
const ITEM_LIST_BYTE_OFFSET := 16

var item_list: D2ItemList
var _header: D2SaveHeader


func load_file() -> D2ParseError:
	if data.decode_u32(0) != COMPENDIUM_HEADER:
		var error := D2ParseError.new("Unknown compendium header")
		return error
	if data.decode_u8(FILE_VERSION_BYTE_OFFSET) != FILE_VERSION_ONE:
		var error := D2ParseError.new("Unknown compendium file version")
		return error
	
	_header = D2SaveHeader.new(data)
	var cursor := BitCursor.new(data, ITEM_LIST_BYTE_OFFSET << 3)
	item_list = D2ItemList.new()
	return item_list.parse_from_cursor(cursor)


func save_file(path: String) -> void:
	item_list.write_item_count()
	_header.update_file_size()
	_header.write_checksum()
	
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(data)
	file.close()
	save_timestamp = FileAccess.get_modified_time(path)
	load_timestamp = FileAccess.get_access_time(path)


func verify_headers() -> bool:
	return item_list.verify_header()
