class_name WarningButton
extends Button

signal warning_shown

@export var warning_panel: PanelContainer
@export_multiline() var warning_tooltip: String
var _tooltip_text: String


func _ready() -> void:
	_tooltip_text = tooltip_text
	hide_warning()


func show_warning() -> void:
	if warning_panel:
		warning_panel.show()
	tooltip_text = warning_tooltip
	theme_type_variation = "YellowButton"
	warning_shown.emit()


func hide_warning() -> void:
	if warning_panel:
		warning_panel.hide()
	tooltip_text = _tooltip_text
	theme_type_variation = "ToggleGroupButton"
