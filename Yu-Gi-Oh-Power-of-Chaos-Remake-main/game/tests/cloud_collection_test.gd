extends SceneTree
## Won cards reach the player's account on their own, and a new install or second device gets them back.
## Real Online service against a real local relay (no mocks):
##   (cd relay-server && STORE_DATA_DIR=/tmp/rd PORT=8098 node server.js) &
##   godot --headless --path game --script res://tests/cloud_collection_test.gd -- --relay=http://127.0.0.1:8098
## A) offline win: the relay is unreachable when the card is won, the retry brings it to the account later.
## B) reinstall / second device: an empty local save signs in, gets the cards, and the account keeps them.
## C) a device with fewer copies never lowers the account's copies.
## E) saved session at app start, nothing merged yet: first upload keeps the cloud cards.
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

	# D) unlock-all state: cloud cards are not merged into the snapshot state.
	online.logout()
	sd.data["all_cards_unlocked"] = true
	sd.data["collection"] = {}
	await online.login_account(user, "pw-abdo-1")
	await _wait_idle(online)
	_check("D unlock-all device does not take cloud cards", sd.card_count(WON) == 0, "count=%d" % sd.card_count(WON))

	if _checks < 18:
		_fail += 1
		print("FAIL too_few_checks %d" % _checks)
	online.logout()
	print("CLOUDCOL DONE fails=%d checks=%d" % [_fail, _checks])
	quit(1 if _fail > 0 else 0)
