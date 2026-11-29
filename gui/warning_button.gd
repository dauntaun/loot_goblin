class_name WarningButton
extends Button


@export var warning_panel: PanelContainer


func _ready() -> void:
	hide_warning()


func show_warning() -> void:
	if warning_panel:
		warning_panel.show()
	theme_type_variation = "YellowButton"


func hide_warning() -> void:
	if warning_panel:
		warning_panel.hide()
	theme_type_variation = "ToggleGroupButton"
