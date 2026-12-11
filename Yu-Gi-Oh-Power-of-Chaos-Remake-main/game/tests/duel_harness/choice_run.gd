extends "res://tests/duel_harness/duel_harness.gd"
## Effect-time player-choice harness: runs a card effect trigger and DRIVES its prompts the way the UI does
## (Yes/No dialog -> deck/GY list or name list -> pick), then checks the card the player chose (not the
## automatic pick) ended up where it should. Needs a window (xvfb) because offline lists do not open in
## --headless:
##   xvfb-run -a godot --path game --rendering-driver opengl3 res://tests/duel_harness/choice_run.tscn -- \
##       --data=/path/to/data --cases=res://tests/duel_harness/choice_cases.json [--only=2870]
## Script verbs: "yes", "no", "pick:<card>" (list window: marks that card, closes), "opt:<card>" (name-list
## dialog), "optidx:<n>". Expect keys: "p0_field", "p0_hand", "p0_gy", "p0_banish", "p1_field", "p1_gy", "p1_hand":
## each a list of cards that must be there; "not_*" must not be.
## "control":true expects the OLD behaviour (run the same file on the code without the fix): the case passes
## when the prompt never appears / the chosen card is NOT what ends up there.

## ACT SHAPE, not product behaviour - read before writing a case for a destroyed trigger.
##  - "destroyed" calls CustomCardEffects.on_destroyed and NOTHING else: it does not take the card out of
##    its zone and does not put it in the GY. Any handler that defers until the grave (defer_until_grave:
##    2870, 2903, 3141 ...) therefore never runs here and dies at the cap with
##    "GRAVE WAIT DROPPED ... the card never reached the GY". A case for one of those cards must declare
##    the destroyed card in "grave", which is the board a real battle destruction leaves behind.
##  - Consequence beyond these cases: a cell anywhere that relies on this destroy op landing a card in the
##    GY is measuring a board the product never reaches.
## Mode-1 list windows: the on-screen window closes with the CLICKED ROW (scenes/duel/duel_list_window.gd
## _pick -> answer = index -> list_close(index)) and finish_pile_pick reads idx = keep[that value]. A driver
## that closes with a constant measures itself, not the card.
## Negative controls: tests/duel_harness/choice_controls.json holds cases that MUST fail (their names start
## with CONTROL-MUST-FAIL). Run it with --cases=res://tests/duel_harness/choice_controls.json; it must print
## "2 cases, 2 failed". Anything green there means this driver can no longer tell a wrong claim from a right
## one, and no green from this file means anything until it is fixed.

func _run() -> void:
	await get_tree().process_frame
	_argv_parse()
	if not _argv_problems.is_empty():
		for p in _argv_problems:
			print("  ARG REFUSED: ", p)
		print("REFUSED: the run never started, so it produced no number (this driver reads only %s)" % str(ARG_VALUE_NAMES))
		get_tree().quit(2)
		return
	var data := _arg("data")
	var only := _arg("only")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_arg("cases", "res://tests/duel_harness/choice_cases.json")))
	_index_names()
	var fails := 0
	var n := 0
	for sc: Dictionary in parsed.get("cases", []):
		if only != "" and str(sc.get("name", "")).find(only) < 0:
			continue
		n += 1
		if not _case(data, sc):
			fails += 1
	print("== CHOICE %d cases, %d failed" % [n, fails])
	get_tree().quit(1 if fails > 0 else 0)


const CHOICE_KEYS := ["count", "deck_top", "expect", "expect_deck_top", "expect_pos", "field", "fusion", "grave", "hand", "min_prompts", "name", "script", "trigger"]
const CHOICE_ASSERT_KEYS := ["expect", "expect_deck_top", "expect_pos", "count", "min_prompts"]


## Audit guard: unknown keys, `control` (documented in the header but never implemented), cases that assert nothing, and card names
## that do not resolve (a `not_` expect on a typo passes trivially) are failures, not silent greens.
func _guard(sc: Dictionary) -> bool:
	var ok := true
	for k in sc:
		if str(k) == "control":
			print("  CHECK FAIL: 'control' is not implemented in choice_run (it was never read); run the same file on the unfixed tree instead")
			ok = false
		elif not CHOICE_KEYS.has(str(k)):
			print("  CHECK FAIL: unknown case key '%s' (no code reads it)" % str(k))
			ok = false
	var asserts := false
	for ak in CHOICE_ASSERT_KEYS:
		if sc.has(ak) and (not (sc[ak] is Dictionary or sc[ak] is Array) or not sc[ak].is_empty()):
			asserts = true
	if not asserts:
		print("  CHECK FAIL: case asserts nothing (no non-empty expect / expect_deck_top / expect_pos / count / min_prompts)")
		ok = false
	for key in sc.get("expect", {}):
		for c in sc["expect"][key]:
			if _id(c) < 0:
				print("  CHECK FAIL: expect %s names unknown card '%s'" % [str(key), str(c)])
				ok = false
	return ok


func _case(data: String, sc: Dictionary) -> bool:
	var name := str(sc.get("name"))
	print("=== CASE ", name)
	if not _guard(sc):
		print("  RESULT %s: FAIL" % name)
		return false
	var duel: Duel = Duel.create(data, _arg("game", "yugi"))
	print("  ENGINE rules_game=%s" % duel.rules_game)
	# Mode trap guard: assert what the ENGINE loaded (Duel.create falls back to Yugi's image when the per-game image is missing).
	print("  GAME_LOADED %s image=%s" % [_arg("game", "yugi"), duel.loaded_image_path.get_file()])
	if _arg("game", "yugi") == "kaiba" and not duel.loaded_image_path.ends_with("kaiba_image.bin"):
		print("  CHECK FAIL: engine loaded %s, not kaiba_image.bin; this case is NOT Kaiba" % duel.loaded_image_path.get_file())
		return false
	var hands := [_ids(sc.get("hand", [[], []])[0]), _ids(sc.get("hand", [[], []])[1])]
	var decks: Array[Dictionary] = []
	for p in 2:
		var mainc := _filler()
		for id in hands[p] + _ids(sc.get("grave", [[], []])[p]) + _ids(sc.get("deck_top", [[], []])[p]):
			mainc.append(id)
		for e in sc.get("field", [[], []])[p]:
			mainc.append(_id(e["card"]))
		decks.append({"main": mainc, "side": PackedInt32Array(), "fusion": _ids(sc.get("fusion", [[], []])[p])})
	var field := [[], []]
	for p in 2:
		for e in sc.get("field", [[], []])[p]:
			field[p].append({"card": _id(e["card"]), "zone": int(e.get("zone", 0)), "c": int(e.get("c", 0))})
	var graves := [_ids(sc.get("grave", [[], []])[0]), _ids(sc.get("grave", [[], []])[1])]
	duel.start_normal(decks, 0, 1234)
	duel.apply_scenario({"hands": hands, "field": field, "grave": graves, "lp": []})
	duel.run_until_idle(4000)
	print("  before: ", _state(duel))
	var t: Dictionary = sc["trigger"]
	var p := int(t.get("p", 0))
	var cid := _id(t["card"])
	match str(t["fn"]):
		"destroyed": CustomCardEffects.on_destroyed(duel, p, cid, bool(t.get("by_battle", true)), bool(t.get("opp_effect", false)))
		"summon": CustomCardEffects.on_summon_or_flip(duel, p, int(t.get("z", 0)), cid, str(t.get("kind", "normal")))
		"gy": CustomCardEffects.on_sent_to_gy(duel, p, cid, int(t.get("from", 0)), bool(t.get("opp_effect", false)))
		"battle_damage": CustomCardEffects.on_battle_damage(duel, int(t.get("dmg_p", 1)), int(t.get("dmg_z", 0)), p, int(t.get("amount", 500)), bool(t.get("direct", false)))
		"resolve": CustomCardEffects.resolve_chain_link(duel, p, cid, int(t.get("loc", 11)), int(t.get("z", 0)), t.get("ctx", {}))
		"draw": CustomCardEffects.on_draw(duel, p, int(t.get("count", 1)))
	var script: Array = sc.get("script", [])
	var si := 0
	var prompts := 0
	var quiet := 0
	for step in 6000:
		if not duel.dialog_open.is_empty():
			var d: Dictionary = duel.dialog_open
			prompts += 1
			var verb := str(script[si]) if si < script.size() else "no"
			si += 1
			quiet = 0
			print("  PROMPT dialog '%s' mode=%s opts=%s -> %s" % [str(d.get("literal", "")), str(d.get("declare_mode", "yes/no")), str(d.get("declare_options", "")), verb])
			if d.get("declare_mode", "") == "list":
				var opts: Array = d.get("declare_options", [])
				var hold: Array = d["declare_holder"]
				var want := verb.substr(verb.find(":") + 1)
				var oi := want.to_int() if verb.begins_with("optidx") else -1
				if verb.begins_with("opt:"):
					for k in opts.size():
						if str(opts[k]).to_lower().find(want.to_lower()) >= 0:
							oi = k
				if oi < 0:
					push_error("option not found: " + want)
				hold[0] = oi
				_close_dialog(duel, 1)
			else:
				_close_dialog(duel, 1 if verb == "yes" else 0)
		elif not duel.list_open.is_empty():
			var lo: Dictionary = duel.list_open
			prompts += 1
			var verb2 := str(script[si]) if si < script.size() else "pick:"
			si += 1
			quiet = 0
			var keep: Array = lo.get("custom_pick", {}).get("keep", [])
			var names := []
			for k in keep.size():
				names.append(CustomDuelOps.raw_id(duel, duel.m.u16(0xa11624 + k * 4) & 0xfff))
			print("  PROMPT list loc=%s entries=%s -> %s" % [str(lo.get("loc")), str(names), verb2])
			var want2 := _id(verb2.substr(verb2.find(":") + 1))
			var hit := -1
			for k in names.size():
				if int(names[k]) == want2:
					hit = k
			if hit < 0:
				push_error("list entry not found: %d" % want2)
				return false
			duel.f4073a0(hit)
			duel.list_close(hit)
			duel.list_gone()
		else:
			# Nothing to answer right now: advance one frame so effects that deferred themselves
			# (grave_wait, after_queue) get their turn; stop after a stretch of quiet frames.
			if not duel.frame():
				quiet += 1
				if quiet > 3:
					break
			else:
				quiet = 0
	duel.run_until_idle(4000)  # tributes / destroys queued by the effect finish here
	print("  prompts shown: %d, after: %s" % [prompts, _state(duel)])
	var ok := true
	var ex: Dictionary = sc.get("expect", {})
	for key: String in ex:
		var neg := key.begins_with("not_")
		var k2 := key.substr(4) if neg else key
		var pl := int(k2.substr(1, 1))
		var loc: int = {"field": 0, "hand": 11, "gy": 14, "banish": 15, "deck": 13}[k2.substr(3)]
		var have: Array = []
		if loc == 0:
			for z in 11:
				if CustomDuelOps.zone_idx(duel, pl, z) != 0 and CustomDuelOps.zone_id(duel, pl, z) != 0:
					have.append(CustomDuelOps.zone_id(duel, pl, z))
		else:
			have = _pile(duel, pl, loc)
		for c in ex[key]:
			var present: bool = have.has(_id(c))
			if present == neg:
				ok = false
				print("  CHECK FAIL: %s %s %s (have %s)" % [key, "present" if neg else "missing", str(c), str(have)])
	for dk: String in sc.get("expect_deck_top", {}):  # "expect_deck_top": {"p0": [ids]} = the Deck starts with exactly these, top first
		var dp := int(dk.substr(1, 1))
		var dhave: Array = _pile(duel, dp, 13)
		var dwant: Array = sc["expect_deck_top"][dk]
		for dj in dwant.size():
			if dj >= dhave.size() or int(dhave[dj]) != _id(dwant[dj]):
				ok = false
				print("  CHECK FAIL: %s deck top %s, expected %s" % [dk, str(dhave.slice(0, dwant.size())), str(dwant)])
				break
	for fdd: Dictionary in [sc.get("expect_pos", {})]:
		# "expect_pos": {"p1.0": "fd", "p0.2": "up"}: zone z of player pl must be face-down / face-up
		for pk: String in fdd:
			var fpl := int(pk.substr(1, 1))
			var fz := int(pk.substr(3))
			var fup: bool = CustomDuelOps.is_face_up(duel, fpl, fz)
			var want_up: bool = str(fdd[pk]) == "up"
			if fup != want_up:
				ok = false
				print("  CHECK FAIL: %s face_up=%s, expected %s" % [pk, str(fup), str(fdd[pk])])
	for fk: String in sc.get("count", {}):  # "count": {"p1_field": 1} = exactly that many cards in that place
		var cp := int(fk.substr(1, 1))
		var cl: int = {"field": 0, "hand": 11, "gy": 14, "banish": 15, "deck": 13}[fk.substr(3)]
		var cn := 0
		if cl == 0:
			for z in 11:
				if CustomDuelOps.zone_idx(duel, cp, z) != 0 and CustomDuelOps.zone_id(duel, cp, z) != 0:
					cn += 1
		else:
			cn = CustomDuelOps.pile_count(duel, cp, cl)
		if cn != int(sc["count"][fk]):
			ok = false
			print("  CHECK FAIL: %s has %d, expected %d" % [fk, cn, int(sc["count"][fk])])
	if sc.has("min_prompts") and prompts < int(sc["min_prompts"]):
		ok = false
		print("  CHECK FAIL: expected >= %d prompts, saw %d" % [int(sc["min_prompts"]), prompts])
	print("  RESULT %s: %s" % [name, "PASS" if ok else "FAIL"])
	return ok


## The scene closes a dialog in two steps (dialog_close at the click, dialog_gone when the close animation ends);
## the effect callback runs inside the first step, while the dialog still occupies the slot. answer_dialog skips
## that window, so it would hide bugs that only show in the real UI (the 0001 shared fix). --instant uses it.
func _close_dialog(duel, value: int) -> void:
	if _arg("instant") != "":
		duel.answer_dialog(value)
		return
	duel.dialog_close(value)
	duel.dialog_gone()
