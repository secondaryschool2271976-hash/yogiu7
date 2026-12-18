extends RefCounted
## The text a player copies out of the settings screen when the game dies on him.
##
## On Android the marker and the log live in the app's private files directory, which no file
## manager can open and adb cannot reach on a release build. So the only way those files leave the
## phone is for the app to hand the text over: this builds it, the settings row puts it on the
## clipboard, and he pastes it into the chat.
##
## Three rules, and the third is the one that matters:
##   1. it says what it could not read instead of pretending it read it;
##   2. it is bounded, because it is going into a chat: MARKER_LINES of the marker, LOG_LINES of the
##      log, then the whole thing trimmed from the FRONT to MAX_CHARS so the newest lines survive;
##   3. nothing in here may throw. A diagnostics report that fails is a diagnostics report that
##      takes the settings screen with it, which is worse than no report at all.

const MARKER_PATH := "user://session_marker.txt"
const LOG_PATH := "user://logs/godot.log"
## The patch trail. patch_boot.gd writes PATCHBOOT start/mounted/scripts_reloaded here and the fetch
## writes its own lines beside them, so this file is the only place on a player's phone that says
## whether a patch arrived and whether it mounted. It was missing from this report until 2026-12-18,
## and that gap is why a patch that did not take could only be argued about, never checked.
const PATCH_PATH := "user://patch.log"
const MARKER_LINES := 40
const LOG_LINES := 60
const PATCH_LINES := 30
## One Telegram message is 4096 characters. Leaving room for the separators and the header keeps
## the paste inside a single message, which is the difference between "paste it here" and "paste it
## in three parts".
const MAX_CHARS := 3500
const SEPARATOR := "-----"


## The whole report, or as much of it as could be read. Never throws, never returns "".
static func build(platform: String = "") -> String:
	var head := "diagnostics %s version=%s engine=%s platform=%s" % [
		Time.get_datetime_string_from_system(true),
		str(ProjectSettings.get_setting("application/config/version", "?")),
		str(Engine.get_version_info().get("string", "?")),
		platform if platform != "" else str(OS.get_name()),
	]
	var marker := _tail(MARKER_PATH, MARKER_LINES)
	var log := _tail(LOG_PATH, LOG_LINES)
	var patch := _tail(PATCH_PATH, PATCH_LINES)
	var text := "%s\n%s\nmarker %s (%d lines):\n%s\n%s\nlog %s (%d lines):\n%s\n%s\npatch %s (%d lines):\n%s\n%s" % [
		head, SEPARATOR, MARKER_PATH, marker["lines"], marker["text"],
		SEPARATOR, LOG_PATH, log["lines"], log["text"],
		SEPARATOR, PATCH_PATH, patch["lines"], patch["text"], SEPARATOR,
	]
	if text.length() > MAX_CHARS:
		# Keep the END: the last lines are the ones that were being written when it died.
		var cut := text.length() - MAX_CHARS
		text = "[... %d characters trimmed from the front ...]\n%s" % [cut, text.substr(cut)]
	return text


## Last `want` lines of a file, and how many it actually had. A missing or unreadable file is a
## sentence in the report, not an error: the other half is usually still worth sending.
static func _tail(path: String, want: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"lines": 0, "text": "(not there: %s)" % path}
	var f: FileAccess = null
	f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"lines": 0, "text": "(could not open: %s, error %d)" % [path, FileAccess.get_open_error()]}
	var all := PackedStringArray()
	# get_position/get_length, not eof(): FileAccess has no eof() in Godot 4, and a call that does not
	# exist here aborts the function before its return - which is how this report first shipped empty.
	var total_bytes := f.get_length()
	while f.get_position() < total_bytes:
		all.append(f.get_line())
	f.close()
	var total := all.size()
	var from := maxi(0, total - want)
	var out := PackedStringArray()
	for i in range(from, total):
		out.append(all[i])
	var body := "\n".join(out)
	if body.strip_edges() == "":
		body = "(empty)"
	return {"lines": total, "text": body}
