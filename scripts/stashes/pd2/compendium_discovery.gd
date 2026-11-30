class_name CompendiumDiscovery

const DISCOVERY_HEADER_OFFSET := 474
const DISCOVERY_HEADER := 0x6867 ## gh
const UNIQUE_BITFIELD_START_OFFSET := 476
const UNIQUE_BITFIELD_END_OFFSET := 537
const SET_BITFIELD_START_OFFSET := 732
const SET_BITFIELD_END_OFFSET := 748

var _data: PackedByteArray
var _discovered_unique_ids: Array[int]
var _discovered_set_ids: Array[int]


func _init(data: PackedByteArray) -> void:
	_data = data
	var header := _data.decode_u16(DISCOVERY_HEADER_OFFSET)
	if header != DISCOVERY_HEADER:
		push_error("Unknown compendium discovery header")
		return
	
	_discovered_unique_ids = _get_discovered_ids(UNIQUE_BITFIELD_START_OFFSET, UNIQUE_BITFIELD_END_OFFSET)
	_discovered_set_ids = _get_discovered_ids(SET_BITFIELD_START_OFFSET, SET_BITFIELD_END_OFFSET)
	#var _discovered_unique_names := _discovered_unique_ids.map(func(id: int) -> String: return TxtDB.get_item_unique_name(id))
	#var _discovered_set_names := _discovered_set_ids.map(func(id: int) -> String: return TxtDB.get_item_set_name(id))


func _get_discovered_ids(start_offset: int, end_offset: int) -> Array[int]:
	var ids: Array[int]
	
	for byte_offset: int in range(start_offset, end_offset):
		var byte: int = _data[byte_offset]
		var base_id: int = (byte_offset - start_offset) * 8
	
		for bit: int in range(8):
			if byte & 1:
				ids.append(base_id + bit)
			byte >>= 1
		
	return ids
