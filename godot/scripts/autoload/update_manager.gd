extends Node

signal status_changed
signal update_found(info: Dictionary)

var status: String = "idle" # "idle" | "checking" | "up_to_date" | "available" | "offline"
var update_available: bool = false
var latest_version_name: String = GameData.APP_VERSION_NAME
var latest_version_code: int = GameData.APP_VERSION_CODE
var latest_notes: String = ""
var download_url: String = GameData.UPDATE_FALLBACK_APK_URL
var last_error: String = ""

var _http: HTTPRequest
var _manual_request: bool = false

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	_http.max_redirects = 5
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

	# Offline-first: skip network check in headless tests; quietly check 3s after launch on real devices
	if DisplayServer.get_name() != "headless":
		var timer := get_tree().create_timer(3.0)
		timer.timeout.connect(func(): check_for_updates(false))

static func parse_update_payload(json_text: String, current_code: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "reason": "invalid_json"}
	var d: Dictionary = parsed
	if not d.has("version_code") or not d.has("version_name"):
		return {"ok": false, "reason": "missing_fields"}
	var remote_code: int = int(d["version_code"])
	var remote_name: String = String(d["version_name"])
	var apk_url: String = String(d.get("apk_url", GameData.UPDATE_FALLBACK_APK_URL))
	if not apk_url.begins_with("https://"):
		apk_url = GameData.UPDATE_FALLBACK_APK_URL
	var notes: String = String(d.get("notes", ""))
	return {
		"ok": true,
		"has_update": remote_code > current_code,
		"version_code": remote_code,
		"version_name": remote_name,
		"apk_url": apk_url,
		"notes": notes
	}

func _emit_toast(msg: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.toast.emit(msg)

func check_for_updates(manual: bool = true) -> void:
	if status == "checking":
		return
	_manual_request = manual
	status = "checking"
	last_error = ""
	status_changed.emit()

	var headers := PackedStringArray(["User-Agent: TaoyuanAndroid/%s" % GameData.APP_VERSION_NAME])
	var err := _http.request(GameData.UPDATE_METADATA_URL, headers)
	if err != OK:
		status = "offline"
		last_error = "当前离线或无法连接网络"
		status_changed.emit()
		if _manual_request:
			_emit_toast("当前未联网，离线畅玩不受影响~")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		status = "offline"
		last_error = "暂无法获取更新信息（离线不影响游玩）"
		status_changed.emit()
		if _manual_request:
			_emit_toast("暂无法连接更新源，离线游玩不受影响~")
		return

	var text := body.get_string_from_utf8()
	var parsed := parse_update_payload(text, GameData.APP_VERSION_CODE)
	if not bool(parsed["ok"]):
		status = "offline"
		last_error = "更新信息格式异常"
		status_changed.emit()
		return

	latest_version_code = int(parsed["version_code"])
	latest_version_name = String(parsed["version_name"])
	latest_notes = String(parsed["notes"])
	download_url = String(parsed["apk_url"])
	update_available = bool(parsed["has_update"])

	if update_available:
		status = "available"
		status_changed.emit()
		update_found.emit(parsed)
		_emit_toast("发现新版本 v%s！点右上角「手记」即可一键下载更新~" % latest_version_name)
	else:
		status = "up_to_date"
		status_changed.emit()
		if _manual_request:
			_emit_toast("当前已是最新版本 v%s！" % GameData.APP_VERSION_NAME)

func open_download() -> void:
	if download_url.begins_with("https://"):
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.has_method("save_game"):
			gm.save_game()
		OS.shell_open(download_url)
		_emit_toast("正在打开浏览器下载新安装包，安装后进度会自动保留~")
