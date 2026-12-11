extends SceneTree
## Measures the one-time unlock-all revert package end to end: the migration itself, the account
## ordering, idempotency, the never-unlocked save, and the imported-deck prune.
## godot --headless --path game --script res://tests/unlock_revert_package_probe.gd -- --storage=DIR --data=DATA --port=P --token=T --player=ID

var fails := 0
var sd: Node
var online: Node
var cards: Node
var paths: Node

## The collection as it was before the wheel: 1 of 100, 2 of 200, 5 of 300.
const PRE := {"100": 1, "200": 2, "300": 5}
## What unlock_all wrote: every covered card at 3, nothing below what was owned.
const UNLOCKED_COL := {"100": 3, "200": 3, "300": 5, "400": 3}
## The account copy: the unlocked list, plus 2 copies of 100 earned later, a card earned on another
## device (500), and 600 at 6 (3 granted + 3 earned above the floor).
const ACCOUNT := {"100": 5, "200": 3, "300": 5, "400": 3, "500": 3, "600": 6}
## What the migration leaves on this device, before the account is merged.
const EXPECTED_LOCAL := {"100": 1, "200": 2, "300": 5}
## What the save and the account hold after the ordered sync.
const EXPECTED_AFTER_ACCOUNT := {"100": 3, "200": 2, "300": 5, "600": 3}


func _init() -> void:
	_run.call_deferred()


func _v(name: String, dflt := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return dflt


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, ("" if detail == "" else " | " + detail)])
	if not ok:
		fails += 1


func _col() -> Dictionary:
	var out := {}
	var raw: Variant = sd.data.get("collection", {})
	if raw is Dictionary:
		for k: Variant in (raw as Dictionary).keys():
			out[str(k)] = int((raw as Dictionary)[k])
	return out


func _bytes() -> String:
	return FileAccess.get_file_as_string(sd.path())


func _write_save(d: Dictionary) -> void:
	sd.data = d
	sd.save()


func _post_unlock_save() -> void:
	var d: Dictionary = sd._new_game()
	d["pre_unlock"] = PRE.duplicate(true)
	d["collection"] = UNLOCKED_COL.duplicate(true)
	d["all_cards_unlocked"] = true
	d["options"] = {"joey": {"card_set_full": true}}
	_write_save(d)


func _account() -> Dictionary:
	var me: Dictionary = await online._request(HTTPClient.METHOD_GET, "/api/me", null, true)
	var pl: Variant = me.get("player", {})
	if not (pl is Dictionary):
		return {}
	var out := {}
	for k: Variant in ((pl as Dictionary).get("collection", {}) as Dictionary).keys():
		out[str(k)] = int(((pl as Dictionary)["collection"] as Dictionary)[k])
	return out


func _account_unlock_flag() -> bool:
	var me: Dictionary = await online._request(HTTPClient.METHOD_GET, "/api/me", null, true)
	var pl: Variant = me.get("player", {})
	return bool((pl as Dictionary).get("allCardsUnlocked", false)) if pl is Dictionary else false


func _run() -> void:
	sd = root.get_node("SaveData")
	online = root.get_node("Online")
	cards = root.get_node("CardDB")
	paths = root.get_node("Paths")
	if sd.saved.is_connected(online._on_save_data_saved):
		sd.saved.disconnect(online._on_save_data_saved)
	online.server_url = "http://127.0.0.1:%s" % _v("port", "18111")
	online.token = _v("token", "")
	online.player_id = _v("player", "")
	print("card_db_cards ", cards.cards.size())

	# ---- A: a save that never carried the unlock is untouched -------------------------------
	var fresh: Dictionary = sd._new_game()
	fresh["collection"] = {"100": 2}
	_write_save(fresh)
	var a_before := _bytes()
	sd.load_or_create()
	_check("A: never-unlocked save keeps its collection", _col() == {"100": 2}, str(_col()))
	_check("A: no revert marker written", not sd.data.has(sd.UNLOCK_REVERT_DONE) and not sd.data.has(sd.UNLOCK_REVERT_ACCOUNT), "")
	_check("A: no byte changed", _bytes() == a_before, "len %d vs %d" % [a_before.length(), _bytes().length()])

	# ---- B: the migration itself, on a launch with no account -------------------------------
	_post_unlock_save()
	var b_before := _bytes()
	sd.load_or_create()
	_check("B: migration subtracts exactly the grant", _col() == EXPECTED_LOCAL, str(_col()))
	_check("B: marker set, snapshot kept for the account step", sd.data.has(sd.UNLOCK_REVERT_DONE) and sd.data.has("pre_unlock") and sd.account_revert_pending(), "pending=%s" % str(sd.account_revert_pending()))
	_check("B: the unlock flag is off in the save", not bool(sd.data.get("all_cards_unlocked", true)), "")
	_check("B: Joey's full set, which the wheel also turned on, is off", not bool(((sd.data.get("options", {}) as Dictionary).get("joey", {}) as Dictionary).get("card_set_full", true)), "")
	_check("B: the save was written", _bytes() != b_before, "")
	var b_after := _bytes()
	sd.load_or_create()
	_check("B: a second launch changes nothing", _col() == EXPECTED_LOCAL and _bytes() == b_after, str(_col()))

	# ---- B2: an unlock that never set the flag is still an unlock -------------------------
	var b2d: Dictionary = sd._new_game()
	b2d["pre_unlock"] = PRE.duplicate(true)
	b2d["collection"] = UNLOCKED_COL.duplicate(true)
	_write_save(b2d)
	sd.load_or_create()
	_check("B2: pre_unlock without the flag still reverts", _col() == EXPECTED_LOCAL, str(_col()))
	_check("B2: marker set", sd.data.has(sd.UNLOCK_REVERT_DONE), "")

	# ---- C: the account ordering, logged in -------------------------------------------------
	online._sync_unlock_revert_session()
	_check("C: session unlock flag cleared at boot", not online.all_cards_unlocked, "")
	var acct_start := await _account()
	print("C_ACCOUNT_START ", JSON.stringify(acct_start))
	_check("C: the account still holds the granted list", acct_start == ACCOUNT, str(acct_start))
	_check("C: the account still reports unlocked", await _account_unlock_flag(), "")
	var res: Dictionary = await online.sync_collection_now()
	_check("C: sync ok", bool(res.get("ok", false)), str(res.get("error", "")))
	_check("C: local save equals the merged reverted list", _col() == EXPECTED_AFTER_ACCOUNT, str(_col()))
	var acct_after := await _account()
	print("C_ACCOUNT_AFTER ", JSON.stringify(acct_after))
	_check("C: account copy equals the reverted save", acct_after == EXPECTED_AFTER_ACCOUNT, str(acct_after))
	_check("C: account unlock flag cleared", not await _account_unlock_flag(), "")
	_check("C: other-device card at exactly 3 copies went", int(_col().get("500", 0)) == 0, "500=%d" % int(_col().get("500", 0)))
	_check("C: card earned above the floor kept its extra copies", int(_col().get("600", 0)) == 3 and int(_col().get("100", 0)) == 3, str(_col()))
	_check("C: markers cleared once the account was rewritten", not sd.data.has("pre_unlock") and not sd.account_revert_pending(), "")
	# next session: a normal pull must not change anything
	online._cloud_merged = false
	var res2: Dictionary = await online.sync_collection_now()
	_check("C: next-session sync ok", bool(res2.get("ok", false)), str(res2.get("error", "")))
	_check("C: a fresh pull does not bring the grant back", _col() == EXPECTED_AFTER_ACCOUNT, str(_col()))
	_check("C: account unchanged by the next session", await _account() == EXPECTED_AFTER_ACCOUNT, "")

	# ---- D: an imported deck goes through the ownership prune -------------------------------
	if cards.cards.is_empty():
		print("D: unmeasured, no card data")
	else:
		var cand: Array = []
		for card: Dictionary in cards.cards:
			if cand.size() >= 80:
				break
			var iid := int(card.get("internal_id", 0))
			if iid <= 0 or int(card.get("pack", 0)) == 0 or not cards.has_card_art(card):
				continue
			if NativeCardLimits.copy_limit("yugi", iid, {}) < 1:
				continue
			cand.append(iid)
		# Dry pass with every candidate owned: whatever the prune drops here is not the card under test.
		var survivors: Array = []
		var pool: Array = cand.duplicate()
		var guard := 0
		while survivors.size() < 40 and pool.size() >= 40 and guard < 6:
			guard += 1
			var trial: Array = pool.slice(0, 40)
			var tcol := {}
			for id: int in trial:
				tcol[str(id)] = 3
			var td: Dictionary = sd._new_game()
			td["collection"] = tcol
			td["decks"] = {"yugi": {"main": trial.duplicate(), "fusion": [], "side": []}}
			td["ydc_imported_decks"] = {"yugi": true}
			_write_save(td)
			sd.load_or_create()
			sd._ensure_startup_deck("yugi")
			survivors = (sd.data["decks"]["yugi"] as Dictionary).get("main", [])
			if survivors.size() >= 40:
				break
			pool = survivors.duplicate()
			for id: int in cand:
				if pool.size() >= 40:
					break
				if id not in pool:
					pool.append(id)
		_check("D: a 40-card deck of usable cards survives the prune", survivors.size() >= 40, "survivors=%d of %d candidates" % [survivors.size(), cand.size()])
		if survivors.size() >= 40:
			var deck_ids: Array = survivors.slice(0, 40)
			var missing := int(deck_ids[39])
			var col := {}
			for id: int in deck_ids:
				col[str(id)] = 3
			col.erase(str(missing))
			var d: Dictionary = sd._new_game()
			d["collection"] = col
			d["decks"] = {"yugi": {"main": deck_ids.duplicate(), "fusion": [], "side": []}}
			d["ydc_imported_decks"] = {"yugi": true}
			_write_save(d)
			sd.load_or_create()
			var changed: bool = sd._ensure_startup_deck("yugi")
			var after: Array = (sd.data["decks"]["yugi"] as Dictionary).get("main", [])
			_check("D: the imported deck was pruned", changed, "changed=%s" % str(changed))
			_check("D: the unowned card came out and nothing else did", after.size() == 39 and missing not in after, "size=%d missing=%d" % [after.size(), missing])
			_check("D: the card was not re-granted", int(_col().get(str(missing), 0)) == 0, str(_col().get(str(missing), 0)))
			var kept := 0
			var dir: String = paths.save_dir.path_join("recovered-decks")
			if DirAccess.dir_exists_absolute(dir):
				for f: String in DirAccess.get_files_at(dir):
					var txt := FileAccess.get_file_as_string(dir.path_join(f))
					if txt.contains("deck_startup_prune") and txt.contains(str(missing)):
						kept += 1
			_check("D: the previous deck was preserved", kept > 0, "files=%d" % kept)

	# ---- F: a second device with no snapshot follows the reverted account ------------------
	var usable: Array = []
	for card: Dictionary in cards.cards:
		if usable.size() >= 4:
			break
		var uid := int(card.get("internal_id", 0))
		if uid <= 0 or int(card.get("pack", 0)) == 0 or not cards.has_card_art(card):
			continue
		usable.append(uid)
	_check("F: four usable card ids for the second-device arm", usable.size() == 4, str(usable))
	if usable.size() == 4:
		var k0 := str(usable[0])
		var k1 := str(usable[1])
		var k2 := str(usable[2])
		var k3 := str(usable[3])
		# The account as the reverted push left it: k3 was granted only, so it is gone.
		var acct_reverted := {k0: 1, k1: 2, k2: 3}
		var acct_put := {
			"collection": acct_reverted.duplicate(true),
			"unlockRevertedAt": 1700000000,
			"allCardsUnlocked": false,
			"replace": true,
			"stats": {},
		}
		var seedres: Dictionary = await online._request(HTTPClient.METHOD_POST, "/api/me/sync", acct_put, true)
		_check("F: account seeded as reverted", bool(seedres.get("ok", false)), str(seedres.get("error", "")))
		print("F_SEED_RESPONSE ", JSON.stringify(seedres.get("player", {}).get("collection", null)))
		print("F_SEED_READBACK ", JSON.stringify(await _account()))
		# Device B: the unlocked list it pulled earlier, no snapshot of its own.
		var bd: Dictionary = sd._new_game()
		bd["collection"] = {k0: 3, k1: 3, k2: 3, k3: 3}
		bd["all_cards_unlocked"] = true
		_write_save(bd)
		sd.load_or_create()
		_check("F: B still holds the unlocked list on load", _col() == {k0: 3, k1: 3, k2: 3, k3: 3}, str(_col()))
		online._cloud_merged = false
		var resf: Dictionary = await online.sync_collection_now()
		_check("F: B sync ok", bool(resf.get("ok", false)), str(resf.get("error", "")))
		_check("F: B follows the account on the covered cards", _col() == acct_reverted, str(_col()))
		_check("F: B's save now carries the revert marker", sd.data.has(sd.UNLOCK_REVERT_DONE), "")
		var acct_after_f := await _account()
		_check("F: account stays reverted", acct_after_f == acct_reverted, str(acct_after_f))
		_check("F: account still reports reverted", int((await online._request(HTTPClient.METHOD_GET, "/api/me", null, true)).get("player", {}).get("unlockRevertedAt", 0)) > 0, "")

		# ---- G: what an OLD build on that device can still do (measured, not asserted) ------
		var oldpush := {k0: 3, k1: 3, k2: 3, k3: 3}
		var oldres: Dictionary = await online._request(HTTPClient.METHOD_POST, "/api/me/sync", {"collection": oldpush, "replace": true, "stats": {}}, true)
		var acct_after_g := await _account()
		print("MEASURED G: old build pushes its unlocked list (accepted: %s) account now %s" % [str(bool(oldres.get("ok", false))), JSON.stringify(acct_after_g)])

	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)
