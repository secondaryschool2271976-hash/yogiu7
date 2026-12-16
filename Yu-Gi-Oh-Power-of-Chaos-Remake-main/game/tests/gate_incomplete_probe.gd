extends Node

## Gate probe for the "release": "incomplete" row flag (3992).
##
## THREE ARMS IN ONE PROCESS, each with its own fresh modal and its own fresh deck editor, and the
## ONLY difference between them is the release field on the SAME card row (3992), flipped at
## runtime. That is what makes the pool delta attributable to the flag: 3989 stays a positive
## control in every arm, but a different card can never attribute 3992's absence.
##
##   A_FLAGGED        release = "incomplete"   (the shipped state)
##   B_UNFLAGGED      field erased             (the failing control)
##   C_FLAGGED_AGAIN  field restored           (reversibility, so B is not an ordering artefact)
##
## It refuses to run outside a scratch user:// because it wipes the collection: that is a guard,
## not a comment. Run it with XDG_DATA_HOME=/tmp/<scratch>.
##
## Every line is "PROBE ...". The last line is "PROBE RESULT PASS" or "PROBE RESULT FAIL [...]", and
## the process exit code is 0 only on PASS.

const TARGET := 3992
const CONTROL := 3989

var _fails: Array = []


func _say(s: String) -> void:
	print("PROBE ", s)


func _check(label: String, cond: bool, detail: String) -> void:
	if cond:
		_say("OK   " + label + " :: " + detail)
	else:
		_say("FAIL " + label + " :: " + detail)
		_fails.append(label)


func _arm(label: String) -> Dictionary:
	var row: Dictionary = CardDB.by_id(TARGET)
	var release_state := str(row.get(CardDB.INCOMPLETE_KEY, "<none>"))

	# --- the lucky wheel's pool, from a FRESH modal (it early-returns on a non-empty pool, so a
	# --- second call on the same instance would print a stale pool and prove a zero delta)
	var modal_script: Script = load("res://scenes/launcher/reward_modals.gd")
	var modal: Node = modal_script.new()
	modal._ensure_pool()
	var pool: Array = modal._eligible_pool
	var pool_size := pool.size()
	var has_target := false
	var has_control := false
	for c: Dictionary in pool:
		var i := int(c.get("internal_id", -1))
		if i == TARGET:
			has_target = true
		if i == CONTROL:
			has_control = true
	var resolve_target := int(modal._resolve_card_id(str(TARGET)))
	var resolve_control := int(modal._resolve_card_id(str(CONTROL)))
	modal.free()

	# --- the ownership predicate and unlock_all
	var playable := SaveData.is_playable_card(TARGET)
	SaveData.data["collection"] = {}
	SaveData.unlock_all()
	var unlock_target := SaveData.card_count(TARGET)
	var unlock_control := SaveData.card_count(CONTROL)

	# --- the deck editor trunk, with a copy of the card already in the save (the case a pack-0
	# --- gate cannot cover)
	SaveData.data["collection"] = {}
	SaveData.add_card(TARGET, 1)
	SaveData.add_card(CONTROL, 1)
	var de_script: Script = load("res://scenes/deck_editor/deck_editor.gd")
	var de: Node = de_script.new("yugi")
	de._build_trunk()
	var trunk: Array = de._trunk
	var trunk_size := trunk.size()
	var trunk_target := false
	var trunk_control := false
	for c: Dictionary in trunk:
		var i := int(c.get("internal_id", -1))
		if i == TARGET:
			trunk_target = true
		if i == CONTROL:
			trunk_control = true
	de.free()

	_say("ARM %s release=%s pool=%d has_3992=%s has_3989=%s resolve_3992=%d resolve_3989=%d playable_3992=%s trunk=%d trunk_3992=%s trunk_3989=%s unlock_3992=%d unlock_3989=%d" % [
		label, release_state, pool_size, str(has_target), str(has_control),
		resolve_target, resolve_control, str(playable),
		trunk_size, str(trunk_target), str(trunk_control), unlock_target, unlock_control])
	return {
		"label": label, "release": release_state, "pool": pool_size,
		"has_target": has_target, "has_control": has_control,
		"resolve_target": resolve_target, "resolve_control": resolve_control,
		"playable": playable, "trunk": trunk_size, "trunk_target": trunk_target,
		"trunk_control": trunk_control, "unlock_target": unlock_target,
		"unlock_control": unlock_control,
	}


func _ready() -> void:
	var ud := OS.get_user_data_dir()
	if not ud.begins_with("/tmp/"):
		_say("REFUSED user_data_dir=%s is not a scratch dir and this probe wipes the collection. Re-run with XDG_DATA_HOME=/tmp/<scratch>." % ud)
		get_tree().quit(2)
		return
	CardDB.load_db()
	var row: Dictionary = CardDB.by_id(TARGET)
	if row.is_empty():
		_say("REFUSED card %d is not in the database" % TARGET)
		get_tree().quit(2)
		return

	row[CardDB.INCOMPLETE_KEY] = CardDB.INCOMPLETE_VALUE
	var a: Dictionary = _arm("A_FLAGGED")
	row.erase(CardDB.INCOMPLETE_KEY)
	var b: Dictionary = _arm("B_UNFLAGGED")
	row[CardDB.INCOMPLETE_KEY] = CardDB.INCOMPLETE_VALUE
	var c: Dictionary = _arm("C_FLAGGED_AGAIN")

	_check("A->B pool delta is exactly the one card", b["pool"] - a["pool"] == 1, "%d -> %d" % [a["pool"], b["pool"]])
	_check("B->C pool delta is exactly the one card", b["pool"] - c["pool"] == 1, "%d -> %d" % [b["pool"], c["pool"]])
	_check("A and C agree (reversible)", a["pool"] == c["pool"], "%d vs %d" % [a["pool"], c["pool"]])
	_check("3992 absent in both flagged arms", a["has_target"] == false and c["has_target"] == false, "A=%s C=%s" % [str(a["has_target"]), str(c["has_target"])])
	_check("3992 present the moment the flag is gone", b["has_target"] == true, "B=%s" % str(b["has_target"]))
	_check("resolve('3992') flips with the same card", a["resolve_target"] == -1 and b["resolve_target"] == TARGET and c["resolve_target"] == -1, "A=%d B=%d C=%d" % [a["resolve_target"], b["resolve_target"], c["resolve_target"]])
	_check("is_playable flips with the same card", a["playable"] == false and b["playable"] == true and c["playable"] == false, "A=%s B=%s C=%s" % [str(a["playable"]), str(b["playable"]), str(c["playable"])])
	_check("deck editor trunk flips with the same card", a["trunk_target"] == false and b["trunk_target"] == true and c["trunk_target"] == false, "A=%s B=%s C=%s" % [str(a["trunk_target"]), str(b["trunk_target"]), str(c["trunk_target"])])
	_check("unlock_all flips with the same card", a["unlock_target"] == 0 and b["unlock_target"] == 3 and c["unlock_target"] == 0, "A=%d B=%d C=%d" % [a["unlock_target"], b["unlock_target"], c["unlock_target"]])
	_check("3989 control present in every arm", a["has_control"] and b["has_control"] and c["has_control"], "pool A/B/C all true")
	_check("3989 control resolvable in every arm", a["resolve_control"] == CONTROL and b["resolve_control"] == CONTROL and c["resolve_control"] == CONTROL, "A=%d B=%d C=%d" % [a["resolve_control"], b["resolve_control"], c["resolve_control"]])
	_check("3989 control granted and listed in every arm", a["unlock_control"] == 3 and b["unlock_control"] == 3 and c["unlock_control"] == 3 and a["trunk_control"] and b["trunk_control"] and c["trunk_control"], "unlock 3/3/3, trunk true")

	_say("RESULT " + ("PASS" if _fails.is_empty() else "FAIL " + str(_fails)))
	get_tree().quit(0 if _fails.is_empty() else 1)
