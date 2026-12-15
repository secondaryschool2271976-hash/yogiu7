class_name ChallengePenalty
extends RefCounted
## The decline ladder for online challenges, and the one seam the ban is enforced through.
##
## LADDER (owner, 2026-12-14): after he has agreed to play online, declining a challenge is a warning
## the first time, a 15-minute ban the second, and a one-hour ban the third. A ban blocks sending AND
## receiving challenges. The counter returns to the first step after DECLINE_RESET_WINDOW_SEC with no
## decline - his instruction, not a proposal.
##
## THE SEAM. One question - may this player send or receive a challenge right now - is answered in one
## place:
##     Backend.verdict(now)      -> {banned, seconds_left, step}
##     Backend.note_decline(now) -> {step, ban_seconds, banned_until, text}
##     Backend.clear(now)
## Today the backend is LocalBackend: the record is a file on his own device, so it stops the ordinary
## player and a reinstall lifts it. The relay half makes the relay the authority - it already refuses
## delivery to a player who answered No, so it is that same refusal with storage behind it, and this
## class's job becomes reading the answer the relay pushes instead of computing it. Nothing in the
## client writes a ban to the relay.
##
## WHAT A DECLINE MAY NOT DO is count when it was made for him. counts_as_decline() is the gate. An
## explicit press and a prompt that ran out while he was looking at it are the two that can pass it (the
## owner made the timeout count on 2026-12-15); every refusal made for him passes a reason that still
## cannot.

## The counter returns to the first step after this long with no decline. One line, one place.
const DECLINE_RESET_WINDOW_SEC := 86400

## Index is step - 1: the first decline is a warning, the second bans for 15 minutes, the third for an
## hour. The relay owns the same ladder when the relay owns the record.
const BAN_SECONDS := [0, 900, 3600]
const MAX_STEP := 3

## Why a challenge was declined. EXPLICIT and EXPIRED can count; the others exist so a refusal made
## for him cannot reach the ladder by accident.
const REASON_EXPLICIT := "explicit"
const REASON_OPT_OUT := "opt_out"
const REASON_IN_MATCH := "in_match"
const REASON_EXPIRED := "expired"
const REASON_BANNED := "banned"

const FILE_NAME := "challenge_penalty.dat"
const VERSION := 1

## His words, verbatim. Do not rewrite, translate or fix the spelling: "تحظيرك" and "ساعه" are how he
## wrote them and how the player must see them.
const MSG_FIRST_DECLINE := "لقد رفضت التحدي مع انك وافقت على اللعب اونلاين هذا تحذير لك ان تتكررت فعلتك سيتم حظرك لمدة معينه من السيرفر"
const MSG_SECOND_DECLINE := "لقد تم تحظيرك مسبقا لقد تم حظرك لمدة 15 دقيقة من السيرفر لا يمكنك ارسال التحديات او استقبالها"
const MSG_THIRD_DECLINE := "لقد تكررت فعلتك لقد تم حظرك لمدة ساعة من السيرفر لا يمكنك استقبال التحديات او ارسالها"


static func text_for_step(step: int) -> String:
	match clampi(step, 1, MAX_STEP):
		1:
			return MSG_FIRST_DECLINE
		2:
			return MSG_SECOND_DECLINE
		_:
			return MSG_THIRD_DECLINE


## THE GATE, as one condition. A decline counts when it was his own - an explicit press, or a prompt
## that ran out while he could see it (owner, 2026-12-15) - and only while the prompt was on screen, he
## was looking at it, he was not in a match, and he had said yes to playing online.
##
## WHERE HE WAS IN THE GAME DOES NOT MATTER (owner, 2026-12-15): a challenge can arrive in the deck
## editor, the main menu or over an offline duel, and declining it there is the same decline. The
## online-section test that used to sit here is gone with that decision.
##
## THE POCKET CASE is excluded by `focused`, and only by it: the game does not switch the online toggle
## off when it is backgrounded - nothing outside the settings doors writes it - so the focus flag is
## what separates a player looking at a challenge from a phone in a pocket.
static func counts_as_decline(reason: String, focused: bool, in_match: bool, online_on: bool, toast_shown: bool) -> bool:
	var his_own: bool = reason == REASON_EXPLICIT or reason == REASON_EXPIRED
	return his_own and focused and not in_match and online_on and toast_shown


static func _autoload(node_name: String) -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var root: Window = (loop as SceneTree).root
		if root != null and root.has_node(node_name):
			return root.get_node(node_name)
	return null


static func file_path() -> String:
	var paths: Node = _autoload("Paths")
	if paths == null:
		return ""
	var save_dir: String = str(paths.get("save_dir"))
	return "" if save_dir == "" else save_dir.path_join(FILE_NAME)


static func _read() -> Dictionary:
	var path: String = file_path()
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		return {}
	var decoded: Variant = bytes_to_var(raw)
	if not decoded is Dictionary:
		return {}
	var st: Dictionary = decoded as Dictionary
	if int(st.get("version", 0)) != VERSION:
		return {}
	return st


## Written the way DuelResume writes its snapshot: tmp then rename, so a kill mid-write leaves the old
## record intact rather than a half file that reads as "never declined".
static func _write(state: Dictionary) -> bool:
	var path: String = file_path()
	if path == "":
		return false
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var raw: PackedByteArray = var_to_bytes(state)
	if raw.is_empty():
		return false
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(raw)
	f.flush()
	f.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true


## The stored record with the reset window already applied. A step whose last decline is older than
## DECLINE_RESET_WINDOW_SEC is back at the first step; the ban clock is left alone, because a ban that
## is still running outlives the counter that earned it.
static func load_state(now: int) -> Dictionary:
	var st: Dictionary = _read()
	var step: int = int(st.get("step", 0))
	var last: int = int(st.get("last_decline_at", 0))
	if step > 0 and (last <= 0 or now - last >= DECLINE_RESET_WINDOW_SEC):
		step = 0
	return {"step": step, "last_decline_at": last if step > 0 else 0, "ban_until": int(st.get("ban_until", 0))}


class Backend:
	func verdict(_now: int) -> Dictionary:
		return {"banned": false, "seconds_left": 0, "step": 0}

	## `room_code` is the invite being declined: a relay that counts declines needs to know which one,
	## and the local record does not. It is the only argument this seam carries.
	func note_decline(_now: int, _room_code := "") -> Dictionary:
		return {}

	func clear(_now: int) -> void:
		pass

	## The relay's answer, handed over by Online when one arrives. A backend that computes its own
	## answer ignores it.
	func on_relay_state(_msg: Dictionary) -> Dictionary:
		return {}


class LocalBackend extends Backend:
	func verdict(now: int) -> Dictionary:
		var st: Dictionary = ChallengePenalty.load_state(now)
		var until: int = int(st.get("ban_until", 0))
		return {"banned": until > now, "seconds_left": maxi(0, until - now), "step": int(st.get("step", 0))}

	func note_decline(now: int, _room_code := "") -> Dictionary:
		var st: Dictionary = ChallengePenalty.load_state(now)
		var step: int = clampi(int(st.get("step", 0)) + 1, 1, ChallengePenalty.MAX_STEP)
		var ban: int = int(ChallengePenalty.BAN_SECONDS[step - 1])
		var until: int = now + ban if ban > 0 else 0
		ChallengePenalty._write({
			"version": ChallengePenalty.VERSION,
			"step": step,
			"last_decline_at": now,
			"ban_until": until
		})
		return {"step": step, "ban_seconds": ban, "banned_until": until, "text": ChallengePenalty.text_for_step(step)}

	func clear(_now: int) -> void:
		var path: String = ChallengePenalty.file_path()
		if path != "" and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## The relay's answer, cached. The relay owns the count and the ban; this class only remembers the last
## thing it said, so the one question the rest of the client asks can still be answered at once.
##
## verdict() compares the ban against the clock, which is why a ban ends with no message and no round
## trip. Do not turn that timestamp into a boolean: a player who stays connected through the expiry
## would then keep refusing until something re-sent it.
class RemoteBackend extends Backend:
	var _ban_until := 0
	var _step := 0

	func verdict(now: int) -> Dictionary:
		return {"banned": _ban_until > now, "seconds_left": maxi(0, _ban_until - now), "step": _step}

	func note_decline(_now: int, room_code := "") -> Dictionary:
		var online: Node = ChallengePenalty._autoload("Online")
		if online != null and online.has_method("send_challenge_decline"):
			online.call("send_challenge_decline", room_code)
		# The step and its text come from the relay's answer, not from here: the relay decides what a
		# decline costs, and it is the record that survives a reinstall.
		return {}

	func on_relay_state(msg: Dictionary) -> Dictionary:
		_ban_until = int(msg.get("banUntil", 0))
		_step = int(msg.get("step", 0))
		if bool(msg.get("counted", false)) and _step > 0:
			var online: Node = ChallengePenalty._autoload("Online")
			if online != null and online.has_method("show_top_notice"):
				online.call("show_top_notice", ChallengePenalty.text_for_step(_step), 12.0)
		return {"step": _step, "banned_until": _ban_until}

	func clear(_now: int) -> void:
		_ban_until = 0
		_step = 0


## Which backend enforces. "local" is the record on his own device; "relay" is the record on the
## server, which a reinstall cannot lift. One word, and it is the whole client change: everything else
## asks backend().
## It defaults to local on purpose - a client that switched before the relay that answers
## challenge_decline was deployed would silently stop banning anyone, and a silent no-op is worse than
## a visible local ban. Flip it when the relay half is live.
const ENFORCEMENT := "local"

static var _backend: Backend = null


## The one place the backend is chosen. Swapping it for the relay's answer is a change here and
## nowhere else: nothing else in the client asks who enforces.
static func backend() -> Backend:
	if _backend == null:
		_backend = RemoteBackend.new() if ENFORCEMENT == "relay" else LocalBackend.new()
	return _backend


## Test-only: forget the cached backend so a cell starts from a clean object.
static func reset_backend() -> void:
	_backend = null


## Test-only: install a backend for a cell, so both of them can be driven without a build flag.
static func set_backend_for_tests(b: Backend) -> void:
	_backend = b
