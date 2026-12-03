@abstract class_name BasicSaveFile

var data: PackedByteArray
var load_path: String
var load_timestamp: int
var save_timestamp: int
var load_successful: bool


func _init(path: String = "") -> void:
	if not FileAccess.file_exists(path):
		return
	data = FileAccess.get_file_as_bytes(path)
	load_timestamp = FileAccess.get_access_time(path)
	save_timestamp = FileAccess.get_modified_time(path)
	load_path = path
	load_file()


static func load_save_file(path: String) -> BasicSaveFile:
	var file: BasicSaveFile
	match path.get_extension():
		GoblinSaveFile.EXTENSION:
			file = GoblinSaveFile.new(path)
		D2CharacterSaveFile.EXTENSION:
			file = D2CharacterSaveFile.new(path)
		PD2SaveFile.EXTENSION:
			file = PD2SaveFile.new(path)
		CompendiumSaveFile.EXTENSION:
			file = CompendiumSaveFile.new(path)
		_:
			push_error("Unsupported file: ", path.get_file())
			OS.alert("Could not load: " + path.get_file(), "Error")
			return null
		
	if not file.load_successful:
		push_error("Could not load: ", file.load_path.get_file())
		OS.alert("Could not load " + file.load_path.get_file(), "Error")
		return null
		
	return file

func file_has_changed_since_load() -> bool:
	return FileAccess.get_modified_time(load_path) != save_timestamp or \
		FileAccess.get_access_time(load_path) != load_timestamp


@abstract func load_file() -> void
@abstract func save_file(path: String) -> void
@abstract func verify_headers() -> bool
