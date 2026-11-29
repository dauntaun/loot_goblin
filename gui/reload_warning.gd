extends WarningButton

@onready var reload_timer: Timer = %ReloadTimer

var _pd2_save: PD2SaveFile


func _ready() -> void:
	hide_warning()
	StashRegistry.registration_completed.connect(_start_monitoring_changes)
	reload_timer.timeout.connect(_check_for_changes)


func _start_monitoring_changes() -> void:
	if not StashRegistry.is_pd2_shared_registered():
		return
	hide_warning()
	_pd2_save = StashRegistry.get_pd2_shared_save_file()
	reload_timer.start()


func _check_for_changes() -> void:
	if _pd2_save.file_has_changed_since_load():
		show_warning()
	else:
		hide_warning()
