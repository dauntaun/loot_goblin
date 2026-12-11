class_name D2ParseError

var error_message: String
var metadata: Dictionary


func _init(message: String) -> void:
	error_message = message
	push_error(message)
