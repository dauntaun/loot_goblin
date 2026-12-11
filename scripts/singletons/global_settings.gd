# GlobalSettings
extends Node

signal setting_changed(value: Variant, setting: String)
signal config_loaded
signal config_saved

const CONFIG_FILEPATH := "user://settings.cfg"
const BACKUP_FOLDER := "user://backups"
const PD2_SECTION := "PD2 Settings"
const GLOBAL_SECTION := "Global Settings"

const SOFTCORE_SHARED_STASH_FILENAME := "pd2_shared.stash"
const SOFTCORE_COMPENDIUM_FILENAME := "pd2_shared.compendium"
const HARDCORE_SHARED_STASH_FILENAME := "pd2_hc_shared.stash"
const HARDCORE_COMPENDIUM_FILENAME := "pd2_hc_shared.compendium"
const GOBLIN_STASH_DIR := "user://"
const GOBLIN_STASH_DIR_DEBUG := "res://local_data"
const PD2_FOLDER_DIR_DEBUG := "res://local_data/test_stash/pd2"
const GOBLIN_STASH_FILENAME := "goblin_stash.gstash"
const GOBLIN_HC_STASH_FILENAME := "goblin_hc_stash.gstash"
const DEFAULT_BACKGROUND_COLOR := Color("#4f4770")

const SETTINGS := {
	# Global
	"default_collection": {"section": GLOBAL_SECTION, "default": 0},
	"default_source": {"section": GLOBAL_SECTION, "default": 1, "min": 0, "max": 2},
	"default_goblin_source": {"section": GLOBAL_SECTION, "default": 1, "min": 0, "max": 1},
	"load_goblin": {"section": GLOBAL_SECTION, "default": true},
	"instant_search": {"section": GLOBAL_SECTION, "default": true},
	"double_click_transfer": {"section": GLOBAL_SECTION, "default": true},
	"show_goblin_tooltips": {"section": GLOBAL_SECTION, "default": true},
	"show_pd2_tooltips": {"section": GLOBAL_SECTION, "default": true},
	"show_ilvl_in_tooltips": {"section": GLOBAL_SECTION, "default": false},
	"character_level": {"section": GLOBAL_SECTION, "default": 99, "min": 1, "max": 99},
	"max_backups": {"section": GLOBAL_SECTION, "default": 5, "min": 0, "max": 10},
	"background_color": {"section": GLOBAL_SECTION, "default": Color("#4f4770")},
	"check_for_updates": {"section": GLOBAL_SECTION, "default": true},
	"debug_info": {"section": GLOBAL_SECTION, "default": false},

	# PD2
	"pd2_folder": {"section": PD2_SECTION, "default": "C:/Program Files (x86)/Diablo II/Save"},
	"pd2_stash_page": {"section": PD2_SECTION, "default": 9, "min": 1, "max": 9},
	"auto_retrieve": {"section": PD2_SECTION, "default": false},
	"hardcore_shared_stash": {"section": PD2_SECTION, "default": false},
	"load_characters": {"section": PD2_SECTION, "default": true},
	"load_pd2_shared": {"section": PD2_SECTION, "default": true},
	"load_compendium": {"section": PD2_SECTION, "default": true},
}

var version: String
var debug_mode := false
var force_update_cache := false
# Setting vars
var debug_info: bool
var default_source: int
var default_collection: int
var default_goblin_source: int
var load_goblin: bool
var max_backups: int
var instant_search: bool
var double_click_transfer: bool
var show_goblin_tooltips: bool
var show_pd2_tooltips: bool
var show_ilvl_in_tooltips: bool
var character_level: int
var background_color: Color

var pd2_folder: String
var hardcore_shared_stash: bool
var load_characters: bool
var load_pd2_shared: bool
var load_compendium: bool
var pd2_stash_page: int
var auto_retrieve: bool

var check_for_updates: bool

var _config_file := ConfigFile.new()


func _init() -> void:
	for key: String in SETTINGS:
		set(key, SETTINGS[key].default)


func _ready() -> void:
	version = ProjectSettings.get_setting("application/config/version")
	if FileAccess.file_exists(CONFIG_FILEPATH):
		_config_file.load(CONFIG_FILEPATH)
	else:
		save_config()
	load_config()


func enable_debug() -> void:
	debug_mode = true


func get_shared_stash_path() -> String:
	var dir := PD2_FOLDER_DIR_DEBUG if GlobalSettings.debug_mode else pd2_folder
	if hardcore_shared_stash:
		dir = dir.path_join(HARDCORE_SHARED_STASH_FILENAME)
	else:
		dir = dir.path_join(SOFTCORE_SHARED_STASH_FILENAME)
	return dir


func get_compendium_path() -> String:
	var dir := PD2_FOLDER_DIR_DEBUG if GlobalSettings.debug_mode else pd2_folder
	if hardcore_shared_stash:
		dir = dir.path_join(HARDCORE_COMPENDIUM_FILENAME)
	else:
		dir = dir.path_join(SOFTCORE_COMPENDIUM_FILENAME)
	return dir


func get_shared_stash_filename() -> String:
	return HARDCORE_SHARED_STASH_FILENAME if hardcore_shared_stash else SOFTCORE_SHARED_STASH_FILENAME


func get_compendium_filename() -> String:
	return HARDCORE_COMPENDIUM_FILENAME if hardcore_shared_stash else SOFTCORE_COMPENDIUM_FILENAME


func get_pd2_folder() -> String:
	return PD2_FOLDER_DIR_DEBUG if GlobalSettings.debug_mode else pd2_folder


func get_current_goblin_stash_path() -> String:
	var dir := GOBLIN_STASH_DIR_DEBUG if GlobalSettings.debug_mode else GOBLIN_STASH_DIR
	if hardcore_shared_stash:
		return dir.path_join(GOBLIN_HC_STASH_FILENAME)
	else:
		return dir.path_join(GOBLIN_STASH_FILENAME)


func get_sc_goblin_stash_path() -> String:
	var dir := GOBLIN_STASH_DIR_DEBUG if GlobalSettings.debug_mode else GOBLIN_STASH_DIR
	return dir.path_join(GOBLIN_STASH_FILENAME)


func get_hc_goblin_stash_path() -> String:
	var dir := GOBLIN_STASH_DIR_DEBUG if GlobalSettings.debug_mode else GOBLIN_STASH_DIR
	return dir.path_join(GOBLIN_HC_STASH_FILENAME)


func update_setting(value: Variant, setting: String) -> void:
	if SETTINGS.has(setting):
		set(setting, value)
		save_config()
		setting_changed.emit(value, setting)


func save_config() -> void:
	_config_file.clear()
	
	for key: String in SETTINGS:
		var section: String = SETTINGS[key].section
		var value: Variant = get(key)
		if value == null:
			value = SETTINGS[key].default
		_config_file.set_value(section, key, value)
		
	_config_file.save(CONFIG_FILEPATH)
	config_saved.emit()


func load_config() -> void:
	for key: String in SETTINGS:
		var params: Dictionary = SETTINGS[key]
		var section: String = params.section
		var default_value: Variant = params.default
		var value = _config_file.get_value(section, key, default_value)
		if params.get(min) and params.get(max):
			value = clampi(value, params.min, params.max)
		set(key, value)
		
	config_loaded.emit()
