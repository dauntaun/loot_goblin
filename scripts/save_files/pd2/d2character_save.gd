class_name D2CharacterSaveFile
extends BasicSaveFile

const EXTENSION := "d2s"
const FILE_SIGNATURE := 0xaa55aa55
const SKILLS_SIGNATURE := 0x6669 # if
const MERC_SIGNATURE := 0x666a # jf
const NAME_BYTE_OFFSET := 20
const NAME_BYTE_LENGTH := 16
const STATUS_FLAGS_BYTE_OFFSET := 36
const HARDCORE_STATUS_BITMASK := 4
const DEATH_STATUS_BITMASK := 8
const CLASS_BYTE_OFFSET := 40
const LEVEL_BYTE_OFFSET := 43
const ATTRIBUTES_BYTE_OFFSET := 765
const MERCENARY_ID_OFFSET := 179

const CLASS_NAMES: Dictionary[int, String] = {
	0 : "Amazon",
	1 : "Sorceress",
	2 : "Necromancer",
	3 : "Paladin",
	4 : "Barbarian",
	5 : "Druid",
	6 : "Assassin",
}

const ATRRIBUTE_MAP: Dictionary[int, Dictionary] = {
	0: {"attribute": "Strength", "bit_length": 10},
	1: {"attribute": "Energy", "bit_length": 10},
	2: {"attribute": "Dexterity", "bit_length": 10},
	3: {"attribute": "Vitality", "bit_length": 10},
	4: {"attribute": "Unused stats", "bit_length": 10},
	5: {"attribute": "Unused skills", "bit_length": 8},
	6: {"attribute": "Current HP", "bit_length": 21},
	7: {"attribute": "Max HP", "bit_length": 21},
	8: {"attribute": "Current mana", "bit_length": 21},
	9: {"attribute": "Max mana", "bit_length": 21},
	10: {"attribute": "Current stamina", "bit_length": 21},
	11: {"attribute": "Max stamina", "bit_length": 21},
	12: {"attribute": "Level", "bit_length": 7},
	13: {"attribute": "Experience", "bit_length": 32},
	14: {"attribute": "Gold", "bit_length": 25},
	15: {"attribute": "Stashed gold", "bit_length": 25},
}

static var character_id_counter := 0

var character_id: int
var header: D2SaveHeader
var item_list: D2ItemList
var merc_item_list: D2ItemList
var corpse_item_list: D2ItemList
var has_mercenary: bool
var has_corpse: bool

var character_name: String
var character_class_code: int
var character_class_name: String
var character_level: int
var is_hardcore: bool
var has_died: bool


func load_file() -> void:
	if data.decode_u32(0) != FILE_SIGNATURE:
		push_error("Unknown character save header")
		return
	character_id = character_id_counter
	character_id_counter += 1
	
	header = D2SaveHeader.new(data)
	
	for i: int in NAME_BYTE_LENGTH:
		var char_code := data.decode_u8(NAME_BYTE_OFFSET + i)
		if char_code == 0:
			break
		character_name += char(char_code)
	
	is_hardcore = data.decode_u8(STATUS_FLAGS_BYTE_OFFSET) & HARDCORE_STATUS_BITMASK
	has_died = data.decode_u8(STATUS_FLAGS_BYTE_OFFSET) & DEATH_STATUS_BITMASK
	character_class_code = data.decode_u8(CLASS_BYTE_OFFSET)
	character_class_name = CLASS_NAMES[character_class_code]
	character_level = data.decode_u8(LEVEL_BYTE_OFFSET)
	var merc_id := data.decode_u32(MERCENARY_ID_OFFSET)
	has_mercenary = merc_id != 0
	load_successful = true
	read_item_lists()


func save_file(path: String) -> void:
	item_list.write_item_count()
	if merc_item_list:
		merc_item_list.write_item_count()
	if corpse_item_list:
		corpse_item_list.write_item_count()
	header.update_file_size()
	header.write_checksum()
	
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(data)
	file.close()
	save_timestamp = FileAccess.get_modified_time(path)
	load_timestamp = FileAccess.get_access_time(path)


func verify_headers() -> bool:
	if not item_list.verify_header():
		return false
	if has_mercenary and not merc_item_list.verify_header():
		return false
	if has_corpse and not corpse_item_list.verify_header():
		return false
	return true


func read_item_lists() -> void:
	var cursor := BitCursor.new(data, ATTRIBUTES_BYTE_OFFSET << 3)
	# Skip identifier "gf"
	cursor.discard_bits(2 << 3)
	# Parse attributes
	# 1. read 9 bits id. (reverse them)
	# 2. if the id is 0x1ff, terminate the loop
	# 3. read bit length from attribute map for that id.
	# 4. read bit length nr of bits. 
	while true:
		var attribute_id := cursor.read_bits(9)
		#var attribute_id := cursor.read_bits_reversed(9)
		if attribute_id == 0x1ff:
			break
		var value := cursor.read_bits(ATRRIBUTE_MAP[attribute_id].bit_length)
	cursor.discard_to_byte_boundary()
	# Skip skill section
	if not data.decode_u16(cursor._bit_pos>>3) == SKILLS_SIGNATURE:
		push_error("Unknown skills signature")
		load_successful = false
		return
	cursor.discard_bits(32 << 3)
	# Cursor is now at item list
	cursor.discard_bits(3 << 3) # No idea why we have to discard 3 bytes
	item_list = D2ItemList.new(cursor)
	if not item_list.init_successful:
		load_successful = false
		return
	item_list.bytes_shifted.connect(_update_item_list_offsets)
	# Cursor is now at fake corpse item list
	if not data.decode_u16(cursor._bit_pos>>3) == ItemParser.ITEM_SIGNATURE:
		push_error("Unknown corpse itemlist signature")
		load_successful = false
		return
	cursor.discard_bits(2 << 3)
	has_corpse = data.decode_u16(cursor._bit_pos>>3) == 1
	cursor.discard_bits(2 << 3)
	if has_corpse:
		cursor.discard_bits(12 << 3)
		corpse_item_list = D2ItemList.new(cursor)
		if not corpse_item_list.init_successful:
			load_successful = false
			return
		corpse_item_list.bytes_shifted.connect(_update_item_list_offsets)
	# Cursor is now at merc items
	if not data.decode_u16(cursor._bit_pos>>3) == MERC_SIGNATURE:
		push_error("Unknown merc signature")
		load_successful = false
		return
	cursor.discard_bits(2 << 3)
	if has_mercenary:
		merc_item_list = D2ItemList.new(cursor)
		if not merc_item_list.init_successful:
			load_successful = false
			return


func _update_item_list_offsets(delta: int, from_offset: int) -> void:
	if corpse_item_list:
		if corpse_item_list.get_start_byte() > from_offset:
			corpse_item_list._start_byte += delta
			corpse_item_list._end_byte += delta
	if merc_item_list:
		if merc_item_list.get_start_byte() > from_offset:
			merc_item_list._start_byte += delta
			merc_item_list._end_byte += delta
