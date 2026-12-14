extends Node
## In-game notifications: the messages behind the bell on the main menu.
##
## The message list is read through ONE function, `_fetch_payload()`. Everything above it - the bell,
## the red dot, the list, the admin editor - works on the dictionary it returns and never learns
## where it came from. Today it reads a JSON bundled in the build. When the transport is decided,
## replace that one function's body with the fetch and nothing else in the feature changes;
## autoload/update_feed.gd is the same shape already working over HTTP (an HTTPRequest child, a JSON
## body, a `changed` signal) with a version comparison this feature does not need.
##
## Payload shape (extra keys are ignored, so a publisher may carry anything else it likes):
##   {
##     "schema": 1,
##     "updated": "2026-12-14T10:00:00Z",
##     "messages": [
##       {"id": "m-1", "created": "2026-12-14T09:00:00Z", "updated": "2026-12-14T09:00:00Z",
##        "kind": "rules", "pinned": false,
##        "langs": {"a": {"title": "...", "body": "..."}, "e": {"title": "...", "body": "..."}},
##        "missing_langs": ["s", "g", "f", "i", "j"]}
##     ]
##   }
##
## Text is stored per language, not as a key to translate at run time: the game never calls a
## translator and never waits on the network to draw a message. A language the message does not
## carry falls back to English, then to the language the admin wrote in, then to whatever it has,
## so a message is never blank.

signal changed

const LOCAL_PATH := "res://notifications/messages.json"
## Read state lives next to content.cfg (Paths.storage_dir), not in res://.
const STATE_FILE := "notifications.cfg"
const DRAFTS_FILE := "notifications_admin.json"
const SCHEMA := 1
## The game's UI languages, in the order autoload/assets.gd declares them (LANGUAGES there). Kept as a
## literal on purpose: this list is read on every row of the admin list, and it must not depend on
## how a script constant is reached through an autoload instance. A language added to Assets has to be
## added here too, or its messages silently fall back to English.
const LANGUAGES := ["a", "s", "e", "g", "f", "i", "j"]
## Order a missing translation falls back through, after the game's current language.
const FALLBACK_LANGS := ["e", "a"]
## Salts the admin passcode digest so the passcode itself is not in the build. To change the
## passcode: recompute sha256(ADMIN_SALT + new_passcode) and paste the hex into ADMIN_DIGEST.
const ADMIN_SALT := "poc-notify-v1"
const ADMIN_DIGEST := "9b56ed137eb21a44665f59716281fc5b154ff20ac9c19ab7e34a7c2a7643a413"

## "idle" before the first read, then "ready" (messages), "empty" (payload read, no messages) or
## "error" (payload could not be read at all). The modal prints the difference.
var state := "idle"
var detail := ""

var _messages: Array[Dictionary] = []
## message id -> the stamp that was already read. A message edited after it was read counts as new
## again, which is what makes "the admin fixed the rules message" show a dot.
var _seen: Dictionary = {}
var _drafts: Array[Dictionary] = []
var _drafts_loaded := false


func _ready() -> void:
	load_state()
	refresh()


# --- reading the message list ------------------------------------------------

func refresh() -> void:
	var payload := _fetch_payload()
	if payload.is_empty():
		state = "error"
		detail = "no_payload"
		_messages = []
	else:
		_messages = _parse(payload)
		state = "ready" if not _messages.is_empty() else "empty"
		detail = str(payload.get("updated", ""))
	changed.emit()


## THE TRANSPORT SEAM. Every reader of a message goes through this function.
##
## Today: a JSON file bundled in the build, with a command-line override so the same build can be
## pointed at a file without re-exporting:
##     godot --path <game> -- --notifications-file=/tmp/messages.json
##
## When the transport is decided, replace the body and keep the signature. If it becomes an HTTP
## fetch, it is asynchronous: mirror autoload/update_feed.gd (an HTTPRequest child, `request_completed`,
## then set `_messages` and emit `changed`), and call `refresh()` once from `_ready()`.
func _fetch_payload() -> Dictionary:
	var path := LOCAL_PATH
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--notifications-file="):
			path = arg.trim_prefix("--notifications-file=").strip_edges()
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _parse(payload: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Variant = payload.get("messages", [])
	if not (list is Array):
		return out
	for entry in list:
		if not (entry is Dictionary):
			continue
		var raw: Dictionary = entry
		var langs: Variant = raw.get("langs", {})
		if not (langs is Dictionary) or (langs as Dictionary).is_empty():
			continue
		var id := str(raw.get("id", "")).strip_edges()
		if id == "":
			# Without an id the message cannot be tracked as read, so it would count as new on every
			# launch. Name it from its own content instead of dropping it.
			id = "auto:" + str(raw.get("created", "")) + ":" + str((langs as Dictionary).keys()[0])
		out.append({
			"id": id,
			"created": str(raw.get("created", "")),
			"updated": str(raw.get("updated", raw.get("created", ""))),
			"kind": str(raw.get("kind", "")),
			"pinned": bool(raw.get("pinned", false)),
			"langs": langs,
			"missing_langs": raw.get("missing_langs", []),
		})
	return out


func messages() -> Array[Dictionary]:
	return _messages


## The text of `field` ("title" or "body") in the language the game is showing right now.
func text(msg: Dictionary, field: String) -> String:
	var langs: Dictionary = msg.get("langs", {})
	var order: Array[String] = []
	if is_instance_valid(Assets):
		order.append(Assets.lang)
	for code in FALLBACK_LANGS:
		if not order.has(str(code)):
			order.append(str(code))
	for code in order:
		var got := _field(langs, code, field)
		if got != "":
			return got
	var keys := langs.keys()
	keys.sort()
	for code in keys:
		var got := _field(langs, str(code), field)
		if got != "":
			return got
	return ""


func _field(langs: Dictionary, code: String, field: String) -> String:
	var entry: Variant = langs.get(code, null)
	if entry is Dictionary:
		return str((entry as Dictionary).get(field, "")).strip_edges()
	return ""


## How many of the game's languages this message carries a body for. The admin list shows it as
## "2/7", so an untranslated message is visible instead of silently English.
func filled_langs(msg: Dictionary) -> int:
	var langs: Dictionary = msg.get("langs", {})
	var n := 0
	for code in language_codes():
		if _field(langs, code, "body") != "" or _field(langs, code, "title") != "":
			n += 1
	return n


func language_codes() -> Array[String]:
	var out: Array[String] = []
	for code in LANGUAGES:
		out.append(str(code))
	return out


# --- the red dot -------------------------------------------------------------

func unseen_count() -> int:
	var n := 0
	for msg in _messages:
		if is_unseen(msg):
			n += 1
	return n


func is_unseen(msg: Dictionary) -> bool:
	var id := str(msg.get("id", ""))
	if id == "":
		return false
	return str(_seen.get(id, "")) != _stamp(msg)


func _stamp(msg: Dictionary) -> String:
	var updated := str(msg.get("updated", ""))
	return updated if updated != "" else str(msg.get("created", ""))


func mark_all_seen() -> void:
	var dirty := false
	for msg in _messages:
		var id := str(msg.get("id", ""))
		if id == "":
			continue
		var stamp := _stamp(msg)
		if str(_seen.get(id, "")) != stamp:
			_seen[id] = stamp
			dirty = true
	if dirty:
		save_state()
		changed.emit()


func _state_path() -> String:
	return Paths.settings_path().get_base_dir().path_join(STATE_FILE)


func load_state() -> void:
	_seen.clear()
	var config := ConfigFile.new()
	if config.load(_state_path()) != OK:
		return
	var saved: Variant = config.get_value("seen", "stamps", {})
	if saved is Dictionary:
		for key in (saved as Dictionary).keys():
			_seen[str(key)] = str((saved as Dictionary)[key])


func save_state() -> void:
	var config := ConfigFile.new()
	config.load(_state_path())
	config.set_value("seen", "stamps", _seen)
	config.save(_state_path())


# --- the admin gate ----------------------------------------------------------

## THE ADMIN SEAM. Every caller awaits this, so the server implementation drops in unchanged.
##
## Local today: the passcode is checked against a digest in this file. The passcode is therefore not
## in the build and nothing leaves the device - but any player who patches the APK can pass this
## check, which is exactly why the screen behind it cannot transmit anything.
##
## The house pattern is stronger and already deployed: POST /api/admin/login on the relay server
## verifies the passcode server-side (env ADMIN_PASSCODE or a stored hash, 40 tries per 5 minutes per
## IP) and returns a short-lived admin token that autoload/online_service.gd keeps in memory. To move
## to it, replace the body below with:
##     return await Online.admin_login(passcode)
## and keep the return shape {"ok": bool, "error": String}.
func admin_login(passcode: String) -> Dictionary:
	# The frame yield keeps this a coroutine in both worlds: the local check answers on the next
	# frame, the server check answers when it answers, and no caller changes.
	await get_tree().process_frame
	var trimmed := passcode.strip_edges()
	if trimmed.is_empty():
		return {"ok": false, "error": "empty"}
	if _digest(trimmed) != ADMIN_DIGEST:
		return {"ok": false, "error": "invalid_passcode"}
	return {"ok": true, "error": ""}


func _digest(passcode: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((ADMIN_SALT + passcode).to_utf8_buffer())
	return ctx.finish().hex_encode()


# --- the admin's drafts ------------------------------------------------------
## Drafts are what the admin writes. They live in user:// and are NOT what the bell reads: the bell
## reads the published payload, so nothing he writes shows up on a player's device until it is
## published. That is deliberate - a message that looks sent but never left the phone is worse than
## no message at all.

func drafts_path() -> String:
	return Paths.settings_path().get_base_dir().path_join(DRAFTS_FILE)


func drafts() -> Array[Dictionary]:
	if not _drafts_loaded:
		load_drafts()
	return _drafts


func load_drafts() -> void:
	_drafts_loaded = true
	_drafts = []
	if not FileAccess.file_exists(drafts_path()):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(drafts_path()))
	if not (parsed is Dictionary):
		return
	var list: Variant = (parsed as Dictionary).get("messages", [])
	if not (list is Array):
		return
	for entry in list:
		if entry is Dictionary and (entry as Dictionary).get("langs", {}) is Dictionary:
			_drafts.append(entry as Dictionary)


func save_drafts() -> void:
	var file := FileAccess.open(drafts_path(), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"schema": SCHEMA, "messages": _drafts}, "  "))
	file.close()


## The exact payload a publisher needs: the drafts, the languages each one still misses, and the
## stamp of this build of the list. This is what the admin screen copies out; it is not sent.
func build_payload() -> Dictionary:
	var list: Array = []
	for msg in drafts():
		var langs: Dictionary = (msg.get("langs", {}) as Dictionary).duplicate(true)
		var missing: Array[String] = []
		for code in language_codes():
			if _field(langs, code, "title") == "" and _field(langs, code, "body") == "":
				missing.append(code)
		list.append({
			"id": str(msg.get("id", "")),
			"created": str(msg.get("created", "")),
			"updated": str(msg.get("updated", "")),
			"kind": str(msg.get("kind", "")),
			"pinned": bool(msg.get("pinned", false)),
			"langs": langs,
			"missing_langs": missing,
		})
	return {"schema": SCHEMA, "updated": now_stamp(), "messages": list}


func payload_json(payload: Dictionary) -> String:
	return JSON.stringify(payload, "  ")


func now_stamp() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


func new_message_id() -> String:
	return "m-%d" % int(Time.get_unix_time_from_system() * 1000.0)
