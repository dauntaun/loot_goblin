class_name GoblinSettingsGUI
extends Control

const FILE_FONT = preload("uid://cen8snwgwauy1")

# Exposed for main
@onready var plugy_importer: PlugyImporter = %PlugyImporter
@onready var load_stash_button: Button = %LoadStashButton
@onready var save_goblin_button: Button = %SaveGoblinButton
@onready var save_pd2_button: Button = %SavePD2Button
@onready var save_compendium_button: Button = %SaveCompendiumButton
@onready var reset_goblin_button: Button = %ResetStashButton
@onready var open_backups_button: Button = %OpenBackups

# Item list
@onready var _settings_list: ItemList = %SettingsList
@onready var _settings_tabs: TabContainer = %SettingsTabs
# Global settings
@onready var _version_label: Label = %VersionLabel
@onready var _choose_load_goblin: CheckBox = %LoadGoblin
@onready var _reset_goblin_debug: Control = %ResetGoblinDebug
@onready var _choose_instant_search: CheckBox = %InstantSearch
@onready var _choose_double_click: CheckBox = %DoubleClick
@onready var _choose_goblin_tooltips: CheckBox = %StashTooltips
@onready var _choose_pd2_tooltips: CheckBox = %PD2Tooltips
@onready var _choose_ilvl_tooltips: CheckBox = %IlvlTooltips
@onready var _choose_character_level: SpinBox = %CharacterLevel
@onready var _choose_max_backups: SpinBox = %BackupNumber
@onready var _restore_background_color_button: Button = %UndoColor
@onready var _choose_background_color: ColorPickerButton = %ChooseColor
@onready var _choose_debug_info: CheckBox = %ChooseDebug
# PD2 Settings
@onready var _pd2_save_folder_picker: FileDialog = %DefaultPD2StashPicker
@onready var _loaded_pd2_files: GridContainer = %LoadedPD2Files

@onready var _choose_pd2_save_folder: Button = %ChooseDefaultFolder
@onready var _default_folder_line: LineEdit = %DefaultFolderLine
@onready var _choose_default_stash_page: SpinBox = %DefaultStashPage
@onready var _choose_auto_retrieve: CheckBox = %AutoRetrieve
@onready var _choose_hardcore: OptionButton = %HardcoreSelect
@onready var _choose_collection: OptionButton = %CollectionSelect
@onready var _choose_goblin_source: OptionButton = %GoblinSourceSelect
@onready var _choose_source: OptionButton = %SourceSelect
@onready var _choose_load_characters: CheckBox = %LoadCharacters
@onready var _choose_load_shared: CheckBox = %LoadShared
@onready var _choose_load_compendium: CheckBox = %LoadCompendium
# Update settings
@onready var _choose_update_check: CheckBox = %ChooseUpdateCheck

# Updated from StashRegistry
@onready var _loaded_goblin_save_file_label: LineEdit = %LoadedGoblinLabel
@onready var _loaded_pd2_save_file_label: LineEdit = %LoadedPD2Label
@onready var _loaded_compendium_save_file_label: LineEdit = %LoadedCompendiumLabel


func _ready() -> void:
	for child: Node in _loaded_pd2_files.get_children():
		child.queue_free()
	_choose_collection.clear()
	_version_label.text = "v" + GlobalSettings.version
	_reset_goblin_debug.visible = GlobalSettings.debug_mode
	sync_controls_with_settings()
	# Item list
	_settings_list.item_selected.connect(func(index: int): _settings_tabs.current_tab = index)
	_settings_list.select(0)
	_settings_list.item_selected.emit(0)
	# Unsaved changes
	CommandQueue.command_queued.connect(_disable_option_buttons)
	CommandQueue.queue_committed.connect(_enable_option_buttons)
	CommandQueue.queue_undone.connect(_enable_option_buttons)
	# Connect to global settings
	_choose_load_goblin.toggled.connect(GlobalSettings.update_setting.bind("load_goblin"))
	_choose_instant_search.toggled.connect(GlobalSettings.update_setting.bind("instant_search"))
	_choose_double_click.toggled.connect(GlobalSettings.update_setting.bind("double_click_transfer"))
	_choose_goblin_tooltips.toggled.connect(GlobalSettings.update_setting.bind("show_goblin_tooltips"))
	_choose_pd2_tooltips.toggled.connect(GlobalSettings.update_setting.bind("show_pd2_tooltips"))
	_choose_ilvl_tooltips.toggled.connect(GlobalSettings.update_setting.bind("show_ilvl_in_tooltips"))
	_choose_character_level.value_changed.connect(GlobalSettings.update_setting.bind("character_level"))
	_choose_max_backups.value_changed.connect(GlobalSettings.update_setting.bind("max_backups"))
	_choose_background_color.color_changed.connect(GlobalSettings.update_setting.bind("background_color"))
	_restore_background_color_button.pressed.connect(_restore_background_color)
	_choose_debug_info.toggled.connect(GlobalSettings.update_setting.bind("debug_info"))
	
	_choose_pd2_save_folder.pressed.connect(_pd2_save_folder_picker.popup)
	_pd2_save_folder_picker.dir_selected.connect(func(dir: String) -> void:
		GlobalSettings.update_setting(dir, "pd2_folder")
		_default_folder_line.text = dir)
	_choose_default_stash_page.value_changed.connect(GlobalSettings.update_setting.bind("pd2_stash_page"))
	_choose_auto_retrieve.toggled.connect(GlobalSettings.update_setting.bind("auto_retrieve"))
	_choose_hardcore.item_selected.connect(GlobalSettings.update_setting.bind("hardcore_shared_stash"))
	_choose_source.item_selected.connect(GlobalSettings.update_setting.bind("default_source"))
	_choose_collection.item_selected.connect(GlobalSettings.update_setting.bind("default_collection"))
	_choose_goblin_source.item_selected.connect(GlobalSettings.update_setting.bind("default_goblin_source"))
	_choose_load_characters.toggled.connect(GlobalSettings.update_setting.bind("load_characters"))
	_choose_load_shared.toggled.connect(GlobalSettings.update_setting.bind("load_pd2_shared"))
	_choose_load_compendium.toggled.connect(GlobalSettings.update_setting.bind("load_compendium"))
	
	_choose_update_check.toggled.connect(GlobalSettings.update_setting.bind("check_for_updates"))
	# Connect to StashRegistry
	StashRegistry.registration_completed.connect(
		func() -> void:
		# Goblin
		if StashRegistry.is_goblin_registered():
			_loaded_goblin_save_file_label.text = StashRegistry.get_goblin_save_file().load_path.get_file()
			save_goblin_button.disabled = false
		else:
			_loaded_goblin_save_file_label.text = ""
			save_goblin_button.disabled = true
		_sync_default_collection_options()
		# PD2 Shared
		if StashRegistry.is_pd2_shared_registered():
			_loaded_pd2_save_file_label.text = StashRegistry.get_pd2_shared_save_file().load_path.get_file()
			save_pd2_button.disabled = false
		else:
			_loaded_pd2_save_file_label.text = ""
			save_pd2_button.disabled = true
		# Compendium
		if StashRegistry.is_compendium_registered():
			_loaded_compendium_save_file_label.text = StashRegistry.get_compendium_save_file().load_path.get_file()
			save_compendium_button.disabled = false
		else:
			_loaded_compendium_save_file_label.text = ""
			save_compendium_button.disabled = true
		# Characters
		_sync_character_file_labels())
	StashRegistry.collections_changed.connect(_sync_default_collection_options)


func _sync_default_collection_options() -> void:
	_choose_collection.clear()
	for i: int in StashRegistry.get_collection_count():
		var collection_id := StashRegistry.get_collection_id_by_index(i)
		var collection_name := StashRegistry.get_collection_name(collection_id)
		_choose_collection.add_item(collection_name)
		_choose_collection.selected = GlobalSettings.default_collection


func _restore_background_color() -> void:
	GlobalSettings.update_setting(GlobalSettings.DEFAULT_BACKGROUND_COLOR , "background_color")
	_choose_background_color.color = GlobalSettings.DEFAULT_BACKGROUND_COLOR


func _disable_option_buttons() -> void:
	_choose_hardcore.disabled = true
	reset_goblin_button.disabled = true
	save_goblin_button.disabled = true
	save_pd2_button.disabled = true
	save_compendium_button.disabled = true
	load_stash_button.disabled = true


func _enable_option_buttons() -> void:
	_choose_hardcore.disabled = false
	reset_goblin_button.disabled = false
	save_goblin_button.disabled = false
	save_pd2_button.disabled = false
	save_compendium_button.disabled = false
	load_stash_button.disabled = false


func _sync_character_file_labels() -> void:
	for child: Node in _loaded_pd2_files.get_children():
		child.queue_free()
	
	var character_files := StashRegistry.get_character_files()
	
	for file: D2CharacterSaveFile in character_files:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text = file.load_path.get_file()
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		label.add_theme_font_override("font", FILE_FONT)
		_loaded_pd2_files.add_child(label)


func sync_controls_with_settings() -> void:
	_choose_source.selected = GlobalSettings.default_source
	_choose_collection.selected = GlobalSettings.default_collection
	_choose_goblin_source.selected = GlobalSettings.default_goblin_source
	_choose_instant_search.button_pressed = GlobalSettings.instant_search
	_choose_double_click.button_pressed = GlobalSettings.double_click_transfer
	_choose_goblin_tooltips.button_pressed = GlobalSettings.show_goblin_tooltips
	_choose_pd2_tooltips.button_pressed = GlobalSettings.show_pd2_tooltips
	_choose_ilvl_tooltips.button_pressed = GlobalSettings.show_ilvl_in_tooltips
	_choose_character_level.value = GlobalSettings.character_level
	_choose_max_backups.value = GlobalSettings.max_backups
	_choose_background_color.color = GlobalSettings.background_color
	_choose_debug_info.button_pressed = GlobalSettings.debug_info
	
	_default_folder_line.text = GlobalSettings.pd2_folder
	_choose_default_stash_page.value = GlobalSettings.pd2_stash_page
	_choose_auto_retrieve.button_pressed = GlobalSettings.auto_retrieve
	_choose_hardcore.selected = GlobalSettings.hardcore_shared_stash
	_choose_load_characters.button_pressed = GlobalSettings.load_characters
	_choose_load_shared.button_pressed = GlobalSettings.load_pd2_shared
	_choose_load_goblin.button_pressed = GlobalSettings.load_goblin
	_choose_load_compendium.button_pressed = GlobalSettings.load_compendium
	
	_choose_update_check.button_pressed = GlobalSettings.check_for_updates
