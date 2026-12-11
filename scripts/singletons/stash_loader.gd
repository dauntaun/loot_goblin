class_name StashLoader


static func load_and_register_save_file(path: String) -> bool:
	var save_file := load_save_file(path)
	if not save_file:
		return false
	
	StashRegistry.register_save_file(save_file)
	return true


static func load_and_register_pd2_folder(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	var files = DirAccess.get_files_at(dir) as Array[String]
	if files.is_empty():
		return
	# Load PD2 shared
	if GlobalSettings.load_pd2_shared:
		var shared_stash_path := dir.path_join(GlobalSettings.get_shared_stash_filename())
		if FileAccess.file_exists(shared_stash_path):
			load_and_register_save_file(shared_stash_path)
	# Load PD2 compendium
	if GlobalSettings.load_compendium:
		var compendium_path := dir.path_join(GlobalSettings.get_compendium_filename())
		if FileAccess.file_exists(compendium_path):
			load_and_register_save_file(compendium_path)
	# Load characters
	if GlobalSettings.load_characters:
		var character_files = files.filter(func(x: String): return x.ends_with(D2CharacterSaveFile.EXTENSION)) as Array[String]
		for file: String in character_files:
			var path := dir.path_join(file)
			var pd2_char: D2CharacterSaveFile = load_save_file(path)
			if not pd2_char:
				continue
			if pd2_char.is_hardcore != GlobalSettings.hardcore_shared_stash:
				continue
			if pd2_char.is_hardcore and pd2_char.has_died:
				continue
			StashRegistry.register_character_save(pd2_char)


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
			show_load_error(path, D2ParseError.new("Unsupported extension: %s" % path.get_extension()))
			return null
	var error := file.load_file()
	if error:
		show_load_error(path, error)
		return null
		
	return file


static func show_load_error(path: String, error: D2ParseError) -> void:
	push_error("Could not load: ", path.get_file())
	OS.alert("Could not load " + path.get_file() + "\n" + error.error_message, "Error")
	
