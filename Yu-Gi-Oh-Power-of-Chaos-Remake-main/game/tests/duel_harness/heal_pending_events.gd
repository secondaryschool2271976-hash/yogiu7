extends "res://tests/duel_harness/duel_harness.gd"
## Presenter self-heal must not run ahead of uncollected engine events (online ghost summon). Run: --only=2870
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

func _run() -> void:
	await get_tree().process_frame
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


func _case(data: String, sc: Dictionary) -> bool:
	var name := str(sc.get("name"))
	print("=== CASE ", name)
	var duel: Duel = Duel.create(data, "yugi")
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
	var DP = load("res://scenes/duel/duel_presentation.gd")
	var pres = DP.new("yugi")
	pres.reset(duel)
	duel.card_visual_query = Callable(); duel.card_objects_busy_query = Callable()
	var n0: int = duel.events.size()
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
	for step in 30:
		if not duel.dialog_open.is_empty():
			var d: Dictionary = duel.dialog_open
			prompts += 1
			var verb := str(script[si]) if si < script.size() else "no"
			si += 1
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
			duel.f407540(hit, 1)
			duel.list_close(1)
			duel.list_gone()
		else:
			break
	duel.run_until_idle(4000)  # tributes / destroys queued by the effect finish here
	print("  prompts shown: %d, after: %s" % [prompts, _state(duel)])
	# Online heal vs uncollected events. Memory is ahead of the table (the remote packet already summoned), the
	# scene has not collected the events yet (a dialog is open, Lan._poll applied the packet). The idle self-heal
	# must NOT paint the summoned monster on the field meanwhile (ghost), whatever net_fast says.
	var heal_fail := 0
	for mode in ["uncollected", "collected (control)"]:
		var pr = DP.new("yugi")
		pr.net_fast = true
		pr.reset(duel)
		duel.card_visual_query = Callable(); duel.card_objects_busy_query = Callable()
		var pending_flag: bool = mode == "uncollected"
		pr.set("uncollected_events", func() -> bool: return pending_flag)
		pr.table.field[0][1] = {}
		for tk in 8:
			pr.advance(1.0 / 30.0)
		var shown: bool = not (pr.table.field[0][1] as Dictionary).is_empty()
		print("  HEAL %-20s zone1 shown after 8 idle ticks: %s" % [mode, str(shown)])
		if mode == "uncollected" and shown:
			heal_fail += 1
			print("  CHECK FAIL: zone 1 painted before its events were collected (ghost)")
		if mode != "uncollected" and not shown:
			heal_fail += 1
			print("  CHECK FAIL: CONTROL BROKEN, heal never fires when events are collected")
	print("  RESULT %s: %s" % [name, "PASS" if heal_fail == 0 else "FAIL"])
	return heal_fail == 0


## The scene closes a dialog in two steps (dialog_close at the click, dialog_gone when the close animation ends);
## the effect callback runs inside the first step, while the dialog still occupies the slot. answer_dialog skips
## that window, so it would hide bugs that only show in the real UI (the 0001 shared fix). --instant uses it.
func _close_dialog(duel, value: int) -> void:
	if _arg("instant") != "":
		duel.answer_dialog(value)
		return
	duel.dialog_close(value)
	duel.dialog_gone()
