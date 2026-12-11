@abstract class_name BasicSaveFile

var data: PackedByteArray
var load_path: String
var load_timestamp: int
var save_timestamp: int


func _init(path: String = "") -> void:
	if not FileAccess.file_exists(path):
		return
	data = FileAccess.get_file_as_bytes(path)
	load_timestamp = FileAccess.get_access_time(path)
	save_timestamp = FileAccess.get_modified_time(path)
	load_path = path


func file_has_changed_since_load() -> bool:
	return FileAccess.get_modified_time(load_path) != save_timestamp or \
		FileAccess.get_access_time(load_path) != load_timestamp


@abstract func load_file() -> D2ParseError
@abstract func save_file(path: String) -> void
@abstract func verify_headers() -> bool
