extends SceneTree
## Won cards reach the player's account on their own, and a new install or second device gets them back.
## Real Online service against a real local relay (no mocks):
##   (cd relay-server && STORE_DATA_DIR=/tmp/rd PORT=8098 node server.js) &
##   godot --headless --path game --script res://tests/cloud_collection_test.gd -- --relay=http://127.0.0.1:8098
## A) offline win: the relay is unreachable when the card is won, the retry brings it to the account later.
## B) reinstall / second device: an empty local save signs in, gets the cards, and the account keeps them.
## C) a device with fewer copies never lowers the account's copies.
## E) saved session at app start, nothing merged yet: first upload keeps the cloud cards.
## F) decks: named decks and active decks reach the account and come back on a new install; never removed by a device lacking them.
## D) the unlock-all state does not pull cloud cards into its snapshot.
var _fail := 0
var _checks := 0
const WON := 1234
const WON2 := 2345


func _init() -> void:
	_run.call_deferred()


func _arg(name: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return fallback


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait_idle(online: Node) -> void:
	for i in 400:
		await process_frame
		if not online._syncing:
			await _frames(5)
			if not online._syncing:
				return


func _server_collection(online: Node) -> Dictionary:
	var res: Dictionary = await online._request(HTTPClient.METHOD_GET, "/api/me", null, true)
	var pl: Variant = res.get("player", {})
	return (pl as Dictionary).get("collection", {}) if pl is Dictionary else {"_error": 1}


func _server_decks(online: Node) -> Dictionary:
	var res: Dictionary = await online._request(HTTPClient.METHOD_GET, "/api/me", null, true)
	var pl: Variant = res.get("player", {})
	return (pl as Dictionary).get("decks", {}) if pl is Dictionary else {}


func _fresh_save(sd: Node) -> void:
	sd.data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}


func _run() -> void:
	var relay: String = _arg("relay", "http://127.0.0.1:8098")
	var online: Node = root.get_node("/root/Online")
	var sd: Node = root.get_node("/root/SaveData")
	online.server_url = relay
	var user := "cc%d" % (Time.get_ticks_usec() % 100000000)
	_fresh_save(sd)
	var reg: Dictionary = await online.register_account(user, "pw-abdo-1", "CloudTester")
	_check("register ok", bool(reg.get("ok", false)), str(reg))
	await _wait_idle(online)

	# A) win a card while the relay cannot be reached.
	online.server_url = "http://127.0.0.1:9"
	sd.add_card(WON, 1)
	var failed: Dictionary = await online.sync_collection_now()
	_check("A offline sync fails, no crash", not bool(failed.get("ok", false)))
	_check("A card is still in the local save", sd.card_count(WON) == 1)
	_check("A change is queued (pending)", online.cloud_sync_pending())
	online.server_url = relay
	_check("A account does not have it yet", not (await _server_collection(online)).has(str(WON)))
	online._on_retry_timer_timeout()
	await _wait_idle(online)
	var col_a: Dictionary = await _server_collection(online)
	_check("A after the retry the card is on the account", int(col_a.get(str(WON), 0)) == 1, str(col_a))
	_check("A nothing pending any more", not online.cloud_sync_pending())

	# B) reinstall / second device: empty local save, same account.
	_fresh_save(sd)
	online.logout()
	var login: Dictionary = await online.login_account(user, "pw-abdo-1")
	_check("B sign in on the new install", bool(login.get("ok", false)), str(login))
	await _wait_idle(online)
	_check("B the won card appears on the new device", sd.card_count(WON) == 1, "count=%d" % sd.card_count(WON))
	var col_b: Dictionary = await _server_collection(online)
	_check("B the account still has the card (was not wiped)", int(col_b.get(str(WON), 0)) == 1, str(col_b))

	# C) a device with fewer copies and a card of its own: nothing is lowered, both are kept.
	sd.data["collection"] = {str(WON2): 1}
	online.logout()
	await online.login_account(user, "pw-abdo-1")
	await _wait_idle(online)
	var col_c: Dictionary = await _server_collection(online)
	_check("C local card uploaded", int(col_c.get(str(WON2), 0)) == 1, str(col_c))
	_check("C account card kept", int(col_c.get(str(WON), 0)) == 1, str(col_c))
	_check("C account card reached this device", sd.card_count(WON) == 1)
	sd.add_card(WON, 1)
	online._on_retry_timer_timeout()
	await _wait_idle(online)
	_check("C a second copy is synced", int((await _server_collection(online)).get(str(WON), 0)) == 2)

	# E) app start with a saved session on a new install (nothing merged yet this run): the first
	# upload must not replace the account's cards with this device's.
	_fresh_save(sd)
	online.login_account(user, "pw-abdo-1")
	await _wait_idle(online)
	sd.data["collection"] = {}
	online._cloud_merged = false
	online._cloud_hash = ""
	sd.add_card(WON2 + 1, 1)
	await online.sync_collection_now()
	var col_e: Dictionary = await _server_collection(online)
	_check("E first upload keeps the account's cards", int(col_e.get(str(WON), 0)) == 2, str(col_e))
	_check("E this device's card is added", int(col_e.get(str(WON2 + 1), 0)) == 1, str(col_e))
	_check("E account cards reached this device", sd.card_count(WON) == 2)

	# F) decks. Device 1 has a named deck and an active Joey deck; a new install gets both back.
	var Y: GDScript = load("res://core/ydc.gd")
	var dir: String = "/tmp/cc_save_%d" % (Time.get_ticks_usec() % 1000000)
	root.get_node("/root/Paths").save_dir = dir
	var ddir: String = dir.path_join("decks")
	DirAccess.make_dir_recursive_absolute(ddir)
	var du: String = "dk%d" % (Time.get_ticks_usec() % 100000000)
	var reg2: Dictionary = await online.register_account(du, "pw-abdo-2", "DeckTester")
	_check("F register deck account", bool(reg2.get("ok", false)))
	await _wait_idle(online)
	_fresh_save(sd)
	Y.save(ddir.path_join("MyDeck.ydc"), {"main": [21, 81, 335], "fusion": [216], "side": [1003]})
	sd.data["decks"] = {"joey": {"main": [21, 21, 81], "fusion": [], "side": []}}
	online._cloud_merged = false
	await online.sync_collection_now()
	var dk1: Dictionary = await _server_decks(online)
	_check("F named deck reached the account", (dk1.get("items", {}) as Dictionary).has("MyDeck"), str(dk1))
	_check("F deck content kept", ((dk1.get("items", {}) as Dictionary).get("MyDeck", {}) as Dictionary).get("main", []) == [21.0, 81.0, 335.0] or ((dk1.get("items", {}) as Dictionary).get("MyDeck", {}) as Dictionary).get("main", []) == [21, 81, 335], str(dk1))
	_check("F active deck reached the account", ((dk1.get("active", {}) as Dictionary).get("joey", {}) as Dictionary).get("main", []).size() == 3, str(dk1))
	# new install: no files, empty save
	DirAccess.remove_absolute(ddir.path_join("MyDeck.ydc"))
	_fresh_save(sd)
	online.logout()
	await online.login_account(du, "pw-abdo-2")
	await _wait_idle(online)
	_check("F named deck restored on the new install", FileAccess.file_exists(ddir.path_join("MyDeck.ydc")))
	var back: Dictionary = Y.load(ddir.path_join("MyDeck.ydc"))
	_check("F restored deck has the same cards", back.get("main", []).size() == 3 and back.get("fusion", []).size() == 1 and back.get("side", []).size() == 1, str(back))
	_check("F active deck restored", ((sd.data.get("decks", {}) as Dictionary).get("joey", {}) as Dictionary).get("main", []).size() == 3, str(sd.data.get("decks")))
	# a device that lacks the deck never removes it from the account
	DirAccess.remove_absolute(ddir.path_join("MyDeck.ydc"))
	_fresh_save(sd)
	Y.save(ddir.path_join("Other.ydc"), {"main": [5, 6], "fusion": [], "side": []})
	online._cloud_merged = false
	await online.sync_collection_now()
	var dk3: Dictionary = await _server_decks(online)
	_check("F missing deck kept on the account", (dk3.get("items", {}) as Dictionary).has("MyDeck") and (dk3.get("items", {}) as Dictionary).has("Other"), str(dk3))
	# a deck the player has locally is not replaced by an older cloud copy
	Y.save(ddir.path_join("MyDeck.ydc"), {"main": [7, 8], "fusion": [], "side": []})
	online._cloud_merged = false
	online._cloud_hash = ""
	await online.sync_collection_now()
	_check("F local newer deck not overwritten", Y.load(ddir.path_join("MyDeck.ydc")).get("main", []).size() == 2)
	sd.data["decks"] = {"joey": {"main": [5, 5], "fusion": [], "side": []}}
	online._cloud_merged = false
	online._cloud_hash = ""
	await online.sync_collection_now()
	_check("F the player's own active deck is not replaced by the cloud one", ((sd.data["decks"] as Dictionary)["joey"] as Dictionary).get("main", []).size() == 2, str(sd.data["decks"]))
	online.logout()
	for f in DirAccess.get_files_at(ddir):
		DirAccess.remove_absolute(ddir.path_join(f))

	# G) a deck the player deletes does not come back, and leaves the account.
	DirAccess.make_dir_recursive_absolute(ddir)
	await online.login_account(du, "pw-abdo-2")
	await _wait_idle(online)
	for f in DirAccess.get_files_at(ddir):
		DirAccess.remove_absolute(ddir.path_join(f))
	Y.save(ddir.path_join("Keep.ydc"), {"main": [21, 81], "fusion": [], "side": []})
	Y.save(ddir.path_join("Gone.ydc"), {"main": [22, 82], "fusion": [], "side": []})
	sd.data["user_imported_decks"] = {"Keep": true, "Gone": true}
	online._cloud_merged = false
	online._cloud_hash = ""
	await online.sync_collection_now()
	var dk4: Dictionary = await _server_decks(online)
	print("G dir=%s" % str(DirAccess.get_files_at(ddir)))
	_check("G both decks reached the account", (dk4.get("items", {}) as Dictionary).has("Gone") and (dk4.get("items", {}) as Dictionary).has("Keep"), str(dk4))
	_check("G delete removes the file", sd.delete_imported_deck("Gone"))
	online._cloud_merged = false
	online._cloud_hash = ""
	await online.sync_collection_now()
	var dk5: Dictionary = await _server_decks(online)
	_check("G the account no longer has the deleted deck", not (dk5.get("items", {}) as Dictionary).has("Gone"), str(dk5))
	# Deleted on this device, account not told yet (the app closed before the sync): the next session
	# must not write it back from the account's copy.
	Y.save(ddir.path_join("Gone2.ydc"), {"main": [23, 83], "fusion": [], "side": []})
	sd.data["user_imported_decks"]["Gone2"] = true
	online._cloud_merged = false
	online._cloud_hash = ""
	await online.sync_collection_now()
	_check("G the second deck reached the account", ((await _server_decks(online)).get("items", {}) as Dictionary).has("Gone2"))
	sd.delete_imported_deck("Gone2")
	print("G tras borrar, dir=%s marcas=%s" % [str(DirAccess.get_files_at(ddir)), str(sd.deleted_deck_marks())])
	online.logout()
	online._cloud_merged = false
	await online.login_account(du, "pw-abdo-2")
	await _wait_idle(online)
	print("G tras la sesion nueva, dir=%s" % str(DirAccess.get_files_at(ddir)))
	_check("G a delete the account had not heard yet still holds", not FileAccess.file_exists(ddir.path_join("Gone2.ydc")))
	_check("G the deck that was not deleted is still there", FileAccess.file_exists(ddir.path_join("Keep.ydc")))
	_check("G the account dropped it on the next sync", not ((await _server_decks(online)).get("items", {}) as Dictionary).has("Gone2"))
	online.logout()
	for f in DirAccess.get_files_at(ddir):
		DirAccess.remove_absolute(ddir.path_join(f))

	# D) unlock-all state: cloud cards are not merged into the snapshot state.
	online.logout()
	sd.data["all_cards_unlocked"] = true
	sd.data["collection"] = {}
	await online.login_account(user, "pw-abdo-1")
	await _wait_idle(online)
	_check("D unlock-all device does not take cloud cards", sd.card_count(WON) == 0, "count=%d" % sd.card_count(WON))

	if _checks < 28:
		_fail += 1
		print("FAIL too_few_checks %d" % _checks)
	online.logout()
	print("CLOUDCOL DONE fails=%d checks=%d" % [_fail, _checks])
	quit(1 if _fail > 0 else 0)
