extends Control

@export var enable_debug: bool

@onready var _background_color: ColorRect = %BackgroundColor

# Main toolbar
@onready var _save_transfers_button: TransferChangesTrackerGUI = %SaveChanges
@onready var _cancel_transfers_button: Button = %CancelChanges
@onready var _reload_button: WarningButton = %ReloadButton

# Settings
@onready var _settings_gui: GoblinSettingsGUI = %Settings
@onready var _stash_loader: FileDialog = %StashLoader
@onready var _pd2_stash_saver: FileDialog = %StashSaverPD2
@onready var _goblin_stash_saver: FileDialog = %StashSaverGoblin
@onready var _compendium_stash_saver: FileDialog = %StashSaverCompendium


func _ready():
	DisplayServer.window_set_min_size(Vector2i(1050, 550))
	get_window().title = "Loot Goblin %s" % GlobalSettings.version
	_background_color.color = GlobalSettings.background_color
	if enable_debug:
		GlobalSettings.enable_debug()
	# Init Goblin saves
	var sc_filepath := GlobalSettings.get_sc_goblin_stash_path()
	if not FileAccess.file_exists(sc_filepath):
		var init_goblin := GoblinSaveFile.new()
		init_goblin.save_file(sc_filepath)
	var hc_filepath := GlobalSettings.get_hc_goblin_stash_path()
	if not FileAccess.file_exists(hc_filepath):
		var init_goblin := GoblinSaveFile.new()
		init_goblin.save_file(hc_filepath)
	
	# Init Stashes
	if GlobalSettings.load_goblin:
		StashLoader.load_and_register_save_file(GlobalSettings.get_current_goblin_stash_path())
	StashLoader.load_and_register_pd2_folder(GlobalSettings.get_pd2_folder())
	StashRegistry.complete_registration()
	
	# Init default state
	var collection_id := StashRegistry.get_collection_id_by_index(GlobalSettings.default_collection)
	ItemSelection.set_destination_collection(collection_id)
	ItemSelection.set_destination_page_index(GlobalSettings.pd2_stash_page)
	if GlobalSettings.auto_retrieve:
		ItemSelection.store_active_page()
	
	# Connections
	GlobalSettings.setting_changed.connect(_on_setting_changed)
	_save_transfers_button.pressed.connect(_save_all_transfers)
	_cancel_transfers_button.pressed.connect(_cancel_all_transfers)
	_settings_gui.open_backups_button.pressed.connect(func() -> void: OS.shell_open(OS.get_user_data_dir()))
	_settings_gui.plugy_importer.import_plugy_requested.connect(_import_plugy_items_to_goblin_stash)
	_reload_button.pressed.connect(_reload_loaded_save_files)
	_reload_button.warning_shown.connect(func() -> void: _save_transfers_button.show_warning())
	_settings_gui.load_stash_button.pressed.connect(_stash_loader.popup)
	_settings_gui.reset_goblin_button.pressed.connect(_reset_goblin_stash_file)
	_stash_loader.file_selected.connect(_import_save_file)
	_pd2_stash_saver.file_selected.connect(_save_loaded_pd2_file)
	_goblin_stash_saver.file_selected.connect(_save_loaded_goblin_file)
	_settings_gui.save_pd2_button.pressed.connect(func() -> void:
		_pd2_stash_saver.get_line_edit().text = "pd2_shared.stash"
		_pd2_stash_saver.popup())
	_settings_gui.save_compendium_button.pressed.connect(func() -> void:
		_compendium_stash_saver.get_line_edit().text = "pd2_shared.compendium"
		_compendium_stash_saver.popup())
	_settings_gui.save_goblin_button.pressed.connect(func() -> void:
		_goblin_stash_saver.get_line_edit().text = "goblin_stash.gstash"
		_goblin_stash_saver.popup())


# From toolbar
func _cancel_all_transfers() -> void:
	CommandQueue.undo_queue()
	ItemSelection.clear_selection()
	_save_transfers_button.clear_save_button()


func _reload_loaded_save_files() -> void:
	var goblin_save := StashRegistry.get_goblin_save_file()
	var pd2_save := StashRegistry.get_pd2_shared_save_file()
	var character_saves := StashRegistry.get_character_files()
	var compendium_save := StashRegistry.get_compendium_save_file()
	CommandQueue.undo_queue()
	ItemSelection.clear_all()
	StashRegistry.unregister_all_stashes()
	if goblin_save:
		StashLoader.load_and_register_save_file(goblin_save.load_path)
	if pd2_save:
		StashLoader.load_and_register_save_file(pd2_save.load_path)
	if compendium_save:
		StashLoader.load_and_register_save_file(compendium_save.load_path)
	for character: D2CharacterSaveFile in character_saves:
		StashLoader.load_and_register_save_file(character.load_path)
	StashRegistry.complete_registration()
	_save_transfers_button.hide_warning()


func _save_all_transfers() -> void:
	var saves := CommandQueue.get_involved_save_files()
	# Check access
	for save: BasicSaveFile in saves:
		if save.file_has_changed_since_load():
			OS.alert("The save file has been accessed or modified by Diablo II or another process. Reload Loot Goblin to prevent desync.", "Warning")
			_save_transfers_button.show_warning()
			return
	# Save backup
	for save: BasicSaveFile in saves:
		_backup_save(save)
	# Commit data and check integrity
	CommandQueue.commit_queue()
	var result := true
	if not CommandQueue.is_command_queue_clear():
		result = false
	for save: BasicSaveFile in saves:
		if not save.verify_headers():
			result = false
	if not result:
		_save_transfers_button.show_warning()
		OS.alert("Something went wrong when transferring items. Reload Loot Goblin", "Error")
		return
	_save_transfers_button.clear_save_button()
	# Save
	for save: BasicSaveFile in saves:
		save.save_file(save.load_path)


func _backup_save(save: BasicSaveFile) -> void:
	if not DirAccess.dir_exists_absolute(GlobalSettings.BACKUP_FOLDER):
		DirAccess.make_dir_absolute(GlobalSettings.BACKUP_FOLDER)
	var files = DirAccess.get_files_at(GlobalSettings.BACKUP_FOLDER) as Array[String]
	files = files.filter(func(x: String): return x.ends_with(save.load_path.get_file()))
	files.sort()
	var diff := files.size() - GlobalSettings.max_backups
	if diff >= 0:
		for i: int in diff + 1:
			var oldest_file_path: String = files.pop_front()
			DirAccess.remove_absolute(GlobalSettings.BACKUP_FOLDER.path_join(oldest_file_path))

	var datetime_string := Time.get_datetime_string_from_system()
	datetime_string = datetime_string.replace(":", "").replace("-", "").replace("T", "_")
	var filename := datetime_string + "_" + save.load_path.get_file()
	save.save_file(GlobalSettings.BACKUP_FOLDER.path_join(filename))


# From settings
func _on_setting_changed(value: Variant, setting: String) -> void:
	match setting:
		"pd2_folder":
			if not StashRegistry.is_pd2_shared_registered() and not StashRegistry.has_registered_characters():
				StashLoader.load_and_register_pd2_folder(value)
				StashRegistry.complete_registration()
		"hardcore_shared_stash":
			if CommandQueue.is_command_queue_clear():
				ItemSelection.clear_all()
				StashRegistry.unregister_all_stashes()
				if GlobalSettings.load_goblin:
					var goblin_stash_path := GlobalSettings.get_current_goblin_stash_path()
					StashLoader.load_and_register_save_file(goblin_stash_path)
				StashLoader.load_and_register_pd2_folder(GlobalSettings.get_pd2_folder())
				StashRegistry.complete_registration()
		"background_color":
			_background_color.color = GlobalSettings.background_color


func _reset_goblin_stash_file() -> void:
	ItemSelection.clear_goblin_stash()


func _import_plugy_items_to_goblin_stash(plugy_files: Array[PlugySaveFile]) -> void:
	var item_lists: Array[D2ItemList]
	for stash: PlugySaveFile in plugy_files:
		item_lists.append_array(stash.get_all_item_lists())
	ItemSelection.import_plugy_items(item_lists)


func _save_loaded_pd2_file(path: String) -> void: # Manual save
	var pd2_save := StashRegistry.get_pd2_shared_save_file()
	pd2_save.save_file(path)


func _save_loaded_goblin_file(path: String) -> void: # Manual save
	var goblin_save := StashRegistry.get_goblin_save_file()
	goblin_save.save_file(path)


func _import_save_file(path: String) -> void:
	if StashLoader.load_and_register_save_file(path):
		StashRegistry.complete_registration()
