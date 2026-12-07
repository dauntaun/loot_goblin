class_name TransferChangesTrackerGUI
extends Button

const TransferPanel = preload("res://gui/transfer_history_panel.gd")
const TRANSFER_PANEL_SCENE = preload("res://gui/transfer_history_panel.tscn")

var _saving_disabled: bool
var _transfer_panel: TransferPanel
var _popup: PopupPanel

@onready var _cancel_button: Button = %CancelChanges


func _ready() -> void:
	_popup = PopupPanel.new()
	_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_transfer_panel = TRANSFER_PANEL_SCENE.instantiate()
	_transfer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup)
	_popup.add_child(_transfer_panel)
	
	CommandQueue.command_queued.connect(_update_command_labels)
	CommandQueue.queue_undone.connect(_update_command_labels)
	mouse_entered.connect(_show_changes)
	mouse_exited.connect(_hide_changes)
	#_cancel_button.mouse_entered.connect(_show_changes)
	#_cancel_button.mouse_exited.connect(_hide_changes)
	_popup.window_input.connect(_forward_scroll_events)


func _forward_scroll_events(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_transfer_panel.scroll_vertical -= 10
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_transfer_panel.scroll_vertical += 10


func _update_command_labels() -> void:
	disabled = _saving_disabled or CommandQueue.is_command_queue_clear()
	_cancel_button.disabled = CommandQueue.is_command_queue_clear()
	_transfer_panel.update_command_labels()


func _show_changes() -> void:
	if CommandQueue.is_command_queue_clear():
		return
	
	var button_rect := get_global_rect()
	var viewport_size := get_viewport_rect().size
	var popup_size := _popup.size
	
	var popup_pos := Vector2(
		clamp(
			button_rect.position.x,
			0.0,
			viewport_size.x - popup_size.x
		),
		button_rect.end.y
	)
	
	_popup.popup(Rect2(popup_pos, popup_size))


func _hide_changes() -> void:
	_popup.hide()


func clear_save_button() -> void:
	tooltip_text = "Save changes"
	disabled = true
	_cancel_button.disabled = true
	_transfer_panel.clear_command_labels()
	_hide_changes()


func show_warning() -> void:
	tooltip_text = "Saving disabled"
	_saving_disabled = true
	disabled = true


func hide_warning() -> void:
	_saving_disabled = false
