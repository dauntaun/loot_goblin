class_name PD2SaveFile
extends BasicSaveFile

const EXTENSION := "stash"
const FILE_SIGNATURE := 0xBB55BB55 ## 85,187,85,187
const FILE_VERSION := 3
const ITEM_LIST_BYTE_OFFSET := 860
# S13 legacy
const FILE_VERSION_LEGACY := 2
const ITEM_LIST_BYTE_OFFSET_LEGACY := 302

var header: D2SaveHeader
var discovery: CompendiumDiscovery
var materials_page: MaterialsPage
var item_list: D2ItemList


func load_file() -> D2ParseError:
	var signature := data.decode_u32(0)
	if signature != FILE_SIGNATURE:
		var error := D2ParseError.new("Unknown PD2 file header")
		return error
	var file_version := data.decode_u16(4)
	if file_version == FILE_VERSION_LEGACY:
		var error := D2ParseError.new("S13 shared saves not supported")
		return error
	if file_version != FILE_VERSION:
		var error := D2ParseError.new("Unknown PD2 file version")
		return error
	
	header = D2SaveHeader.new(data)
	var cursor := BitCursor.new(data, ITEM_LIST_BYTE_OFFSET << 3)
	item_list = D2ItemList.new()
	var _error := item_list.parse_from_cursor(cursor)
	if _error:
		return _error
	discovery = CompendiumDiscovery.new(data)
	materials_page = MaterialsPage.new(data)
	
	return null


func save_file(path: String) -> void:
	item_list.write_item_count()
	header.update_file_size()
	header.write_checksum()
	
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(data)
	file.close()
	save_timestamp = FileAccess.get_modified_time(path)
	load_timestamp = FileAccess.get_access_time(path)


func verify_headers() -> bool:
	return item_list.verify_header()
