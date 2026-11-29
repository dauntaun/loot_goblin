extends WarningButton

const GITHUB_URL := "https://api.github.com/repos/dauntaun/loot_goblin/releases/latest"

@onready var _github_request: HTTPRequest = %GithubRequest


func _ready() -> void:
	hide_warning()
	_github_request.request_completed.connect(_on_request_completed)
	if GlobalSettings.check_for_updates:
		_github_request.request(GITHUB_URL)


func _on_request_completed(result: int, _response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		return
	var release = JSON.parse_string(body.get_string_from_utf8())
	if not release:
		return
	var latest_version = release.tag_name.trim_prefix("v")
	if latest_version != GlobalSettings.version:
		show_warning()
