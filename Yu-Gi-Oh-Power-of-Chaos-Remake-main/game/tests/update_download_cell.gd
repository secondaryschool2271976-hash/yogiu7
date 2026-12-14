extends Node
## Cell: an interrupted APK download must never reach the installer, must continue from the
## byte it stopped at, and a file that fails verification must be discarded and refetched.
##
## Run through tools/tests/update_download_cell.py. That runner serves the feed and the APK
## from a local http.server with Range support and a fault mode (declares the full
## Content-Length, writes a prefix, then closes the connection, so the cut is a real dropped
## connection and not a short file) and asserts on the server's own request log afterwards.
##
## Scenarios, by --scenario=: clean, cut, poison, unverifiable.

var feed := ""
var scenario := "clean"
var want_install := 1
var current_code := 1
var installs: Array = []
var browsers: Array = []
var _settled := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--feed-url="):
			feed = arg.trim_prefix("--feed-url=")
		elif arg.begins_with("--scenario="):
			scenario = arg.trim_prefix("--scenario=")
		elif arg.begins_with("--want-install="):
			want_install = int(arg.trim_prefix("--want-install="))
		elif arg.begins_with("--current-code="):
			current_code = int(arg.trim_prefix("--current-code="))
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	var upd: Node = UpdateFeed
	if upd == null:
		print("CELL FAIL no UpdateFeed autoload")
		get_tree().quit(1)
		return
	upd.feed_url = feed
	upd.current_code = current_code
	upd.current_version = "0.0.1-cell"
	var on_install := func(path: String) -> void:
		installs.append(path)
		print("CELL install=%s" % path)
	var on_browser := func(url: String) -> void:
		browsers.append(url)
		print("CELL browser=%s" % url)
	# The old code has no seams; the same cell must still run there to show its red.
	if "install_opener" in upd:
		upd.install_opener = on_install
	if "browser_opener" in upd:
		upd.browser_opener = on_browser
	upd.check()
	var waited := 0.0
	while str(upd.state) == "checking" and waited < 30.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	# .get() so the same cell can run against the old code, which has no size/sha256.
	print("CELL state=%s code=%d size=%d sha=%s" % [str(upd.state), int(upd.latest.get("version_code", 0)), _int_prop(upd, "size"), _str_prop(upd, "sha256")])
	if not upd.has_method("start_download"):
		# The old code has no downloader at all: the update action only opens the browser,
		# so no partial file is ever written and nothing can be resumed or verified.
		print("CELL no partial file: the game never downloads")
		upd.open_download()
		await get_tree().process_frame
		print("CELL part_bytes=0 installs=%d browsers=%d" % [installs.size(), browsers.size()])
		print("CELL FAIL no partial file: the game never downloads")
		get_tree().quit(1)
		return
	if str(upd.state) != "available":
		print("CELL FAIL state=%s detail=%s" % [str(upd.state), str(upd.detail)])
		get_tree().quit(1)
		return
	# Each scenario starts from nothing: a leftover verified file would make the cut and
	# poison scenarios pass by never downloading at all.
	for stale in [upd.part_path(), upd.staged_path()]:
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(stale)
	upd.start_download()
	var guard := 0.0
	while guard < 90.0:
		var st := str(upd.download_state)
		if st in ["ready", "failed", "unverifiable"]:
			_settled = true
			break
		await get_tree().create_timer(0.1).timeout
		guard += 0.1
	var part := str(upd.part_path())
	var staged := str(upd.staged_path())
	print("CELL download_state=%s detail=%s" % [str(upd.download_state), str(upd.download_detail)])
	print("CELL part_bytes=%d staged_bytes=%d staged_sha_ok=%s" % [_bytes(part), _bytes(staged), str(_sha_ok(upd, staged))])
	print("CELL installs=%d browsers=%d settled=%s" % [installs.size(), browsers.size(), str(_settled)])
	var ok := _settled
	if want_install == 1:
		ok = ok and installs.size() == 1 and _sha_ok(upd, staged)
	else:
		ok = ok and installs.is_empty()
	print("CELL %s scenario=%s" % ["OK" if ok else "FAIL assertions", scenario])
	get_tree().quit(0 if ok else 1)


func _bytes(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var n := f.get_length()
	f.close()
	return n


func _sha_ok(upd: Node, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	if _bytes(path) != _int_prop(upd, "size"):
		return false
	return FileAccess.get_sha256(path).to_lower() == _str_prop(upd, "sha256")


## Property reads that survive running the same cell against the old code, where the
## property does not exist. `x or y` in GDScript yields a bool, not y, so no `or` here.
func _int_prop(obj: Object, key: String) -> int:
	var value: Variant = obj.get(key)
	return 0 if value == null else int(value)


func _str_prop(obj: Object, key: String) -> String:
	var value: Variant = obj.get(key)
	return "" if value == null else str(value)
