extends Node
## Breadcrumbs for the exit a player reports and nobody can reproduce.
##
## On Android the game leaves no trace of a kill: Godot writes no log file unless debug/file_logging/enable_file_logging is
## on, DnaDebugLog is print-only by design, and the only per-duel artifact (the resume snapshot) is written on a pause or a
## clean close, which a kill is not. So this file is the cheap half of the answer, next to the log:
##
##   start <iso> version=<stamp> engine=<version>
##   clean_exit <iso> (<how>)        <- written on a close request, a back request, or leaving the tree
##   paused <iso> / resumed <iso>    <- NOT an exit: it says the app was backgrounded and whether it came back
##
## A file whose LAST line is a start is a run that never exited cleanly, and the log beside it says whether the process was
## still writing when it died. Bounded on purpose (see _trim) and every write is guarded: a diagnostics file must never be
## the reason the game fails to start.

const MARKER_PATH := "user://session_marker.txt"
const MAX_BYTES := 65536
const KEEP_LINES := 200

var _exited := false


func _ready() -> void:
	_trim()
	_append("start %s version=%s engine=%s" % [
		_now(),
		str(ProjectSettings.get_setting("application/config/version", "?")),
		str(Engine.get_version_info().get("string", "?")),
	])


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_exit("close request")
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_exit("back")
		NOTIFICATION_EXIT_TREE:
			_exit("exit tree")
		NOTIFICATION_APPLICATION_PAUSED:
			_append("paused %s" % _now())
		NOTIFICATION_APPLICATION_RESUMED:
			_append("resumed %s" % _now())


func _exit(how: String) -> void:
	# Once per run: a close request and the tree exit that follows it are one exit, not two.
	if _exited:
		return
	_exited = true
	_append("clean_exit %s (%s)" % [_now(), how])


func _now() -> String:
	return Time.get_datetime_string_from_system(true)


func _append(line: String) -> void:
	var f: FileAccess = null
	if FileAccess.file_exists(MARKER_PATH):
		f = FileAccess.open(MARKER_PATH, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
	else:
		f = FileAccess.open(MARKER_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_line(line)
	f.flush()
	f.close()


## Keep the file small without ever throwing: read it, keep the tail, rewrite. If anything goes wrong the old file stays
## exactly as it was - losing the bound is better than losing the breadcrumbs.
func _trim() -> void:
	if not FileAccess.file_exists(MARKER_PATH):
		return
	var f := FileAccess.open(MARKER_PATH, FileAccess.READ)
	if f == null:
		return
	var size := f.get_length()
	if size <= MAX_BYTES:
		f.close()
		return
	var all := f.get_as_text()
	f.close()
	var lines := all.split("\n", false)
	var keep: Array = lines.slice(maxi(0, lines.size() - KEEP_LINES))
	var out := FileAccess.open(MARKER_PATH, FileAccess.WRITE)
	if out == null:
		return
	for l: Variant in keep:
		out.store_line(str(l))
	out.flush()
	out.close()
