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
## The pick trail: every row press in a list window, flushed per line by CustomDuelOps.pick_trace_append.
## A player's report is "I tapped a row and it crashed", and this is the only thing on the phone that says
## which row, which index it became, and how far it got.
const PICK_PATH := "user://pick_trace.txt"
const MARKER_LINES := 40
const LOG_LINES := 60
const PATCH_LINES := 30
const PICK_LINES := 20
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
	var pick := _tail(PICK_PATH, PICK_LINES)
	# PRIORITY, NOT FILE ORDER (2026-12-18). A long godot.log used to eat everything after it: measured, a
	# 60-line log trimmed 3204 characters from the front and took the whole patch section with it - the one
	# section a patch report exists for. So the sections are added in the order that answers the question,
	# and each one is given only what is left of the budget; the log and the marker are the ones that lose
	# lines, never the patch or the pick trail.
	var text := "%s\n%s" % [head, SEPARATOR]
	var sections := [
		{"title": "patch %s (%d lines):" % [PATCH_PATH, patch["lines"]], "body": patch["text"]},
		{"title": "pick %s (%d lines):" % [PICK_PATH, pick["lines"]], "body": pick["text"]},
		{"title": "marker %s (%d lines):" % [MARKER_PATH, marker["lines"]], "body": marker["text"]},
		{"title": "log %s (%d lines):" % [LOG_PATH, log["lines"]], "body": log["text"]},
	]
	for sec in sections:
		var title: String = sec["title"]
		var body: String = sec["body"]
		var block := "%s\n%s\n%s" % [SEPARATOR, title, body]
		var room := MAX_CHARS - text.length()
		if block.length() > room:
			body = _drop_leading_lines(body, block.length() - room)
			block = "%s\n%s\n%s" % [SEPARATOR, title, body]
		if block.length() > room:
			block = "%s\n%s\n(omitted: it does not fit in one message)" % [SEPARATOR, title]
		text += block
	return text + "\n" + SEPARATOR


## Drop whole lines from the front until `want` characters are gone, and say so. A partial line is never
## left behind: half a log line reads as a fact and is worse than a missing one.
static func _drop_leading_lines(body: String, want: int) -> String:
	if want <= 0:
		return body
	var lines := body.split("\n")
	var dropped := 0
	var cut := 0
	while cut < want and dropped < lines.size() - 1:
		cut += lines[dropped].length() + 1
		dropped += 1
	var rest := PackedStringArray()
	for i in range(dropped, lines.size()):
		rest.append(lines[i])
	return "[... %d line(s) trimmed from the front ...]\n%s" % [dropped, "\n".join(rest)]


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
