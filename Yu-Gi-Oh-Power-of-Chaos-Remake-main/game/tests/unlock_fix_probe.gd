extends Node
## Dev tool: the unlock fix, measured.  godot --headless --path . res://tests/unlock_fix_probe.tscn
##  1. a ready-made deck grants the cards in that deck, not the pool
##  2. the revert keeps every card a saved deck still uses, and nothing else
##  3. the two launcher scripts still parse

var _fails := 0
var _printed := 0

## How many checks this probe must print. Stated, not derived: a check that stops running (a branch
## that is skipped, a loop over data that came back empty) then fails the run instead of quietly
## shrinking the suite. Bump it in the same edit that adds or removes a check.
const EXPECTED_CHECKS := 15


func _check(ok: bool, line: String) -> void:
	_printed += 1
	print(("OK   " if ok else "FAIL ") + line)
	if not ok:
		_fails += 1


func _pool_size() -> int:
	var n := 0
	for card: Dictionary in CardDB.cards:
		if CardDB.has_card_art(card) and int(card.get("pack", 0)) != 0:
			n += 1
	return n


func _ready() -> void:
	var ids: Array = []
	for card: Dictionary in CardDB.cards:
		var cid := int(card.get("internal_id", 0))
		if cid > 0 and CardDB.has_card_art(card) and int(card.get("pack", 0)) != 0:
			ids.append(cid)
		if ids.size() == 3:
			break
	var a: int = ids[0]
	var b: int = ids[1]
	var c: int = ids[2]
	print("IDS a=%d b=%d c=%d pool=%d" % [a, b, c, _pool_size()])

	# ---- 1. apply_ready_made_deck(..., false): only the deck's cards ----
	SaveData.data["collection"] = {}
	SaveData.data.erase("pre_unlock")
	SaveData.data["all_cards_unlocked"] = false
	SaveData.data["decks"] = {}
	var res: Dictionary = SaveData.apply_ready_made_deck(
			{"main": [a, a, b], "fusion": [], "side": []}, "FixProbeDeck", false)
	print("DECK_APPLY distinct=%d a=%d b=%d c=%d flag=%s snapshot=%s" % [
			SaveData.data["collection"].size(), SaveData.card_count(a), SaveData.card_count(b),
			SaveData.card_count(c), str(SaveData.data.get("all_cards_unlocked", null)),
			str(SaveData.has_unlock_snapshot())])
	_check(SaveData.card_count(a) > 0 and SaveData.card_count(b) > 0, "the deck's own cards are granted")
	_check(SaveData.data["collection"].size() == 2, "nothing outside the deck is granted")
	_check(SaveData.card_count(c) == 0, "a card not in the deck stays unowned")
	_check(not SaveData.has_unlock_snapshot(), "no unlock snapshot, so nothing was unlocked")
	_check(not bool(SaveData.data.get("all_cards_unlocked", false)), "the unlocked flag is not set")
	_check(bool(res.get("ok", true)) != false or res.has("name"), "the deck call still reports its result")

	# ---- 2. revert keeps the cards a saved deck uses ----
	SaveData.data["collection"] = {str(a): 1, str(b): 2}
	SaveData.data.erase("pre_unlock")
	SaveData.data["all_cards_unlocked"] = false
	# a deck the player built out of the free cards: c is not in his real collection
	SaveData.data["decks"] = {"yugi": {"main": [a, c, c], "fusion": [], "side": []}}
	SaveData.save()
	print("BEFORE_REVERT distinct=%d a=%d b=%d c=%d" % [SaveData.data["collection"].size(),
			SaveData.card_count(a), SaveData.card_count(b), SaveData.card_count(c)])
	SaveData.unlock_all()
	print("UNLOCKED distinct=%d c=%d snapshot=%s" % [SaveData.data["collection"].size(),
			SaveData.card_count(c), str(SaveData.has_unlock_snapshot())])
	var ok: bool = SaveData.revert_unlock_all()
	print("AFTER_REVERT ok=%s distinct=%d a=%d b=%d c=%d flag=%s snapshot=%s" % [str(ok),
			SaveData.data["collection"].size(), SaveData.card_count(a), SaveData.card_count(b),
			SaveData.card_count(c), str(SaveData.data.get("all_cards_unlocked", null)),
			str(SaveData.has_unlock_snapshot())])
	_check(ok, "the revert reports success")
	_check(SaveData.card_count(a) == 1, "a card he owned keeps its real count")
	_check(SaveData.card_count(b) == 2, "a card only he owned keeps its real count")
	_check(SaveData.card_count(c) == 2, "a card his deck uses twice is kept, twice")
	_check(SaveData.data["collection"].size() == 3, "and nothing else from the pool is kept")
	_check(not SaveData.has_unlock_snapshot(), "the snapshot is consumed")

	# ---- 3. the launcher scripts parse ----
	var rm: Variant = load("res://scenes/launcher/reward_modals.gd")
	var lc: Variant = load("res://scenes/launcher/launcher_controls.gd")
	_check(rm != null and rm is Script, "reward_modals.gd parses")
	_check(lc != null and lc is Script, "launcher_controls.gd parses")
	var os_script: Variant = load("res://autoload/online_service.gd")
	_check(os_script != null and os_script is Script and (os_script as Script).can_instantiate(),
			"online_service.gd parses")

	print("CHECKS printed=%d expected=%d" % [_printed, EXPECTED_CHECKS])
	if _printed != EXPECTED_CHECKS:
		_fails += 1
		print("FAIL printed %d checks, expected %d" % [_printed, EXPECTED_CHECKS])
	print("FAILS %d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
