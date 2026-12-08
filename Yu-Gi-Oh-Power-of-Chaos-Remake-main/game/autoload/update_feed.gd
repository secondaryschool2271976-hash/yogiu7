extends Node
## In-game update check.
##
## Reads a small JSON file from a server and compares its version_code with the one this
## build was stamped with. The file lives outside the build, so the newest version and its
## download link can be changed without shipping a new APK.
##
## Feed shape (extra keys are ignored):
##   {"version": "0.1.0-Abdo.97", "version_code": 96620000,
##    "url": "https://.../PowerOfChaos-Android.apk", "notes": "optional text"}
##
## States: idle, checking, available, current, error.
signal changed

const DEFAULT_FEED_URL := "https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/android_update.json"
## Newest published APK. The CI build replaces this asset on every build, so the URL is stable.
const APK_URL := "https://github.com/secondaryschool2271976-hash/yogiu7/releases/download/latest-build/PowerOfChaos-Android.apk"
const RELEASES_URL := "https://github.com/secondaryschool2271976-hash/yogiu7/releases"

var feed_url := DEFAULT_FEED_URL
var state := "idle"
var detail := ""
var latest: Dictionary = {}
var current_version := ""
var current_code := 0

var _http := HTTPRequest.new()
var _checked := false


func _ready() -> void:
	# One source of truth: the stamp the CI writes into res://build_version.txt, which is
	# the same file core/build_info.gd shows on screen. Reading application/config/version
	# here reported the frozen 0.1.0-Abdo.135 forever, so the dialog named a version no
	# build ever had. The comparable code comes from build_info.json below; the stamp has none.
	current_version = BuildInfo.text()
	current_code = version_code_from(current_version)
	if FileAccess.file_exists("res://build_info.json"):
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json"))
		if info is Dictionary:
			var stamped := str(info.get("version", ""))
			if stamped != "":
				current_version = stamped
			current_code = int(info.get("android_version_code", current_code))
	# Test and future-proofing hook: --feed-url=... after the "--" separator.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--feed-url="):
			feed_url = arg.trim_prefix("--feed-url=").strip_edges()
	_http.timeout = 20
	_http.body_size_limit = 64 * 1024
	add_child(_http)
	_http.request_completed.connect(_completed)


## "0.1.0-Abdo.88" -> 88. No trailing digits means there is no comparable code (0).
static func version_code_from(raw: String) -> int:
	var regex := RegEx.create_from_string("(\\d+)\\s*$")
	var found := regex.search(raw.strip_edges())
	if found == null:
		return 0
	return found.get_string(1).to_int()


func supported() -> bool:
	return feed_url != "" and current_code > 0


func check_once() -> void:
	if _checked:
		return
	_checked = true
	check()


func check() -> void:
	if state == "checking":
		return
	if not supported():
		state = "idle"
		detail = "no_feed"
		changed.emit()
		return
	state = "checking"
	detail = ""
	changed.emit()
	var url := feed_url + ("&" if "?" in feed_url else "?") + "t=" + str(int(Time.get_unix_time_from_system()))
	var err := _http.request(url, ["Cache-Control: no-cache"])
	if err != OK:
		_fail("request_%d" % err)


func _fail(why: String) -> void:
	state = "error"
	detail = why
	changed.emit()


func _completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("no_network" if result == HTTPRequest.RESULT_CANT_CONNECT or result == HTTPRequest.RESULT_CANT_RESOLVE else "result_%d" % result)
		return
	if code != 200:
		_fail("http_%d" % code)
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary:
		_fail("bad_json")
		return
	var dict: Dictionary = parsed
	var code_value := int(dict.get("version_code", 0))
	var url := str(dict.get("url", "")).strip_edges()
	if code_value <= 0 or not (url.begins_with("https://") or url.begins_with("http://")):
		_fail("bad_feed")
		return
	latest = dict
	state = "available" if code_value > current_code else "current"
	detail = ""
	changed.emit()


func available_version() -> String:
	if state != "available":
		return ""
	var named := str(latest.get("version", "")).strip_edges()
	return named if named != "" else ("#" + str(int(latest.get("version_code", 0))))


func notes() -> String:
	return str(latest.get("notes", "")).strip_edges()


func download_url() -> String:
	var url := str(latest.get("url", "")).strip_edges()
	if url == "" and state == "available":
		return APK_URL
	return url


func open_download() -> void:
	var url := download_url()
	if url.begins_with("https://") or url.begins_with("http://"):
		OS.shell_open(url)
