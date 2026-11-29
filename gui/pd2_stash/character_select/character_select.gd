class_name CharacterSelectGUI
extends Control

signal character_selected(character_id: int)

const BUTTON_SCENE = preload("uid://tgixuggfwchr")

var _selected_button: CharacterSelectButton


func _ready() -> void:
	for node: Node in get_children():
		node.queue_free()


func get_selected_character_id() -> int:
	if _selected_button:
		return _selected_button.get_character_id()
	else:
		return -1


func init_character_buttons() -> void:
	_selected_button = null
	for node: Node in get_children():
		node.free()
	
	var character_files := StashRegistry.get_character_files()
	if character_files.is_empty():
		return
	var base_button: CharacterSelectButton = BUTTON_SCENE.instantiate()
	
	for character_file: D2CharacterSaveFile in character_files:
		var button := base_button.duplicate() as CharacterSelectButton
		add_child(button)
		button.init_button(character_file)
		button.pressed.connect(func() -> void: 
			character_selected.emit(character_file.character_id)
			_selected_button = button)
	base_button.free()
	
	var first_button := get_child(0) as CharacterSelectButton
	if first_button:
		first_button.button_pressed = true
