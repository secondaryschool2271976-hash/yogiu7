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
	sha256 = str(dict.get("sha256", "")).strip_edges().to_lower()
	size = int(dict.get("size", 0))
	if not _dl_active and code_value != _dl_code:
		download_state = "idle"
		download_detail = ""
		downloaded = 0
	var feed_version := _normalized_version(str(dict.get("version", "")))
	var here_version := _normalized_version(current_version)
	latest = dict
	# The prompt is decided by the version string, not by the build code. Two
	# artifacts that carry the same version string are the same release, so a
	# player on either one is current no matter what their build codes say.
	# The code only orders builds whose version strings genuinely differ, and
	# it keeps a player who is already ahead of the feed from being sent back.
	if not feed_version.is_empty() and not here_version.is_empty() and feed_version == here_version:
		state = "current"
	else:
		state = "available" if code_value > current_code else "current"
	detail = ""
	changed.emit()


## The feed writes "1.4.1-suffix" while the APK's build_info.json writes
## "v1.4.1-suffix"; the two name the same release, so the leading v is not part
## of the identity. Anything else is compared as written.
static func _normalized_version(value: String) -> String:
	var out := value.strip_edges()
	if out.begins_with("v") or out.begins_with("V"):
		out = out.substr(1).strip_edges()
	return out


func available_version() -> String:
	if state != "available":
		return ""
	var named := str(latest.get("version", "")).strip_edges()
	return named if named != "" else ("#" + str(int(latest.get("version_code", 0))))


func notes() -> String:
	return str(latest.get("notes", "")).strip_edges()


func download_url() -> String:
	# The feed is the only source of a download address. With no url in it there is no download:
	# the game must not fall back to an address of its own, because a baked repository address is
	# a link out of the game and a button that opens nothing is worse than no button.
	return str(latest.get("url", "")).strip_edges()


func open_download() -> void:
	_open_browser()


## --- in-app download, verify, install (Android update) -------------------------------
##
## The browser download this replaced could not be checked: the game never held the
## bytes, so a transfer that ended short left a truncated .apk that Android refuses,
## and nothing in the app knew. This downloads the APK itself, resumable from the byte
## it stopped at, verifies size and SHA-256 against what the feed publishes, and only
## hands a verified file to the installer.
##
## Resume shape, measured on Godot 4.7.2: HTTPRequest carries a Range header across the
## release redirect and the CDN answers 206, but download_file truncates the target
## instead of appending, so the download appends its own chunks and the .part file's
## size IS the offset for the next request.
signal download_changed

const UPDATE_DIR := "user://updates"
const CHUNK_BYTES := 2 * 1024 * 1024
const MAX_CHUNK_TRIES := 3
const MAX_REFETCH := 1

var sha256 := ""
var size := 0
var download_state := "idle"  # idle, downloading, verifying, ready, failed, unverifiable
var download_detail := ""
var downloaded := 0
var install_opener := Callable()  # test seam; empty means OS.shell_open
var browser_opener := Callable()  # test seam; empty means OS.shell_open

var _dl_http: HTTPRequest
var _dl_active := false
var _dl_tries := 0
var _dl_refetch := 0
var _dl_offset := 0
var _dl_part := ""
var _dl_staged := ""
var _dl_code := 0


func can_verify() -> bool:
	return sha256.length() == 64 and size > 0


func part_path() -> String:
	return UPDATE_DIR.path_join("PowerOfChaos-%d.apk.part" % int(latest.get("version_code", 0)))


func staged_path() -> String:
	return UPDATE_DIR.path_join("PowerOfChaos-%d.apk" % int(latest.get("version_code", 0)))


func download_progress() -> float:
	if size <= 0:
		return 0.0
	return clampf(float(downloaded) / float(size), 0.0, 1.0)


func _emit_download(named: String, why: String = "") -> void:
	download_state = named
	download_detail = why
	download_changed.emit()


## Called by the update notice. Never opens the installer on an unverified file.
func start_download() -> void:
	if state != "available" or _dl_active:
		return
	if not can_verify():
		# A feed without sha256/size (or one hand-edited without them) must not become a
		# dead button: say so and send the player to the browser download explicitly.
		_emit_download("unverifiable", "feed_has_no_sha256")
		_open_browser()
		return
	DirAccess.make_dir_recursive_absolute(UPDATE_DIR)
	_dl_code = int(latest.get("version_code", 0))
	_dl_part = part_path()
	_dl_staged = staged_path()
	_dl_refetch = 0
	_dl_tries = 0
	_dl_active = true
	if FileAccess.file_exists(_dl_staged) and _file_matches(_dl_staged):
		_dl_active = false
		_emit_download("ready", "already_downloaded")
		_install(_dl_staged)
		return
	_dl_offset = _part_size()
	if _dl_offset > size:
		_discard()
		_dl_offset = 0
	downloaded = _dl_offset
	if _dl_offset >= size:
		_verify()
		return
	_emit_download("downloading")
	_request_chunk()


func _request_chunk() -> void:
	if _dl_http == null:
		_dl_http = HTTPRequest.new()
		_dl_http.timeout = 30
		_dl_http.body_size_limit = CHUNK_BYTES + (1 << 20)
		add_child(_dl_http)
		_dl_http.request_completed.connect(_chunk_completed)
	var last := mini(_dl_offset + CHUNK_BYTES, size) - 1
	var err := _dl_http.request(download_url(), ["Range: bytes=%d-%d" % [_dl_offset, last]])
	if err != OK:
		_chunk_failed("request_%d" % err)


func _chunk_completed(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if not _dl_active:
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		_chunk_failed("no_network" if result == HTTPRequest.RESULT_CANT_CONNECT or result == HTTPRequest.RESULT_CANT_RESOLVE else "result_%d" % result)
		return
	if code == 200 and _dl_offset > 0:
		# The host ignored the Range header. Restart the file instead of appending the
		# whole body at an offset, which would build a file with a hole in the middle.
		_discard()
		_dl_offset = 0
		_dl_tries = 0
		_request_chunk()
		return
	if code != 200 and code != 206:
		_chunk_failed("http_%d" % code)
		return
	if code == 206 and _range_start(headers) != _dl_offset:
		_discard()
		_dl_offset = 0
		_dl_tries = 0
		_request_chunk()
		return
	if body.is_empty():
		_chunk_failed("short_read")
		return
	var file: FileAccess = null
	if FileAccess.file_exists(_dl_part):
		file = FileAccess.open(_dl_part, FileAccess.READ_WRITE)
	else:
		file = FileAccess.open(_dl_part, FileAccess.WRITE)
	if file == null:
		_chunk_failed("file_%d" % FileAccess.get_open_error())
		return
	file.seek_end()
	file.store_buffer(body)
	file.close()
	_dl_offset += body.size()
	downloaded = _dl_offset
	_dl_tries = 0
	download_changed.emit()
	if _dl_offset >= size:
		_verify()
		return
	_request_chunk()


func _chunk_failed(why: String) -> void:
	_dl_tries += 1
	if _dl_tries <= MAX_CHUNK_TRIES:
		# The .part keeps what arrived, so the retry continues from that byte.
		_emit_download("downloading", why)
		await get_tree().create_timer(0.5 * float(_dl_tries)).timeout
		if _dl_active:
			_request_chunk()
		return
	_dl_active = false
	_emit_download("failed", why)


func _verify() -> void:
	_emit_download("verifying")
	if _file_matches(_dl_part):
		_discard_staged()
		if DirAccess.rename_absolute(_dl_part, _dl_staged) != OK:
			_dl_active = false
			_emit_download("failed", "rename")
			return
		_dl_active = false
		_emit_download("ready")
		_install(_dl_staged)
		return
	_discard()
	_dl_offset = 0
	downloaded = 0
	_dl_refetch += 1
	if _dl_refetch <= MAX_REFETCH:
		# Discard and refetch from byte 0 rather than install anything unverified.
		_emit_download("downloading", "checksum_refetch")
		_request_chunk()
		return
	_dl_active = false
	_emit_download("failed", "checksum")
	_open_browser()


func _file_matches(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var bytes := file.get_length()
	file.close()
	if bytes != size:
		return false
	return FileAccess.get_sha256(path).to_lower() == sha256


func _part_size() -> int:
	if not FileAccess.file_exists(_dl_part):
		return 0
	var file := FileAccess.open(_dl_part, FileAccess.READ)
	if file == null:
		return 0
	var bytes := file.get_length()
	file.close()
	return bytes


func _discard() -> void:
	if _dl_part != "":
		DirAccess.remove_absolute(_dl_part)


func _discard_staged() -> void:
	if _dl_staged != "":
		DirAccess.remove_absolute(_dl_staged)


static func _range_start(headers: PackedStringArray) -> int:
	for header in headers:
		var lower := header.to_lower()
		if not lower.begins_with("content-range:"):
			continue
		var spec := header.substr(header.find(":") + 1).strip_edges()
		spec = spec.trim_prefix("bytes").strip_edges().trim_prefix("=").strip_edges()
		var dash := spec.find("-")
		if dash <= 0:
			return -1
		return spec.substr(0, dash).strip_edges().to_int()
	return -1


func _install(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if install_opener.is_valid():
		install_opener.call(absolute)
		return
	OS.shell_open(absolute)


func _open_browser() -> void:
	var url := download_url()
	if not (url.begins_with("https://") or url.begins_with("http://")):
		return
	if browser_opener.is_valid():
		browser_opener.call(url)
		return
	OS.shell_open(url)
