class_name WarningButton
extends Button

signal warning_shown

@export var warning_panel: PanelContainer
@export_multiline() var warning_tooltip: String


func _ready() -> void:
	hide_warning()


func show_warning() -> void:
	if warning_panel:
		warning_panel.show()
	warning_panel.tooltip_text = warning_tooltip
	theme_type_variation = "YellowButton"
	warning_shown.emit()


func hide_warning() -> void:
	if warning_panel:
		warning_panel.hide()
	warning_panel.tooltip_text = ""
	theme_type_variation = "ToggleGroupButton"
