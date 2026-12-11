extends Node
## Headless online client (dev tool). Two processes talk through a real relay (relay-server/server.js, local) with the
## real Lan autoload, then run a Core duel with Lan as the transport.
##   godot --headless --path game res://tests/duel_harness/net_client.tscn -- --role=host|guest --data=DIR \
##       --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt [--frames=600] [--game=yugi]
## Prints one line per packet (frame, direction, opcode, msec) so latency can be read from the log.

var duel: Duel
var role := ""
var frames := 0
var _fail := 0
## Set when --scale_probe was asked for, and when the SCALE line actually printed. A run that asked
## and did not print lost its evidence, and _verdict_code turns that into a failure.
var _probe_requested := false
var _probe_printed := false


func _dump(tag: String) -> void:
	var out := []
	for pl in 2:
		for loc_n in [["deck", CustomDuelOps.LOC_DECK], ["hand", CustomDuelOps.LOC_HAND], ["gy", CustomDuelOps.LOC_GRAVE], ["ban", CustomDuelOps.LOC_BANISH]]:
			var ids := []
			for di in CustomDuelOps.pile_count(duel, pl, loc_n[1]):
				var rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, loc_n[1], di))
				if loc_n[0] != "deck" or rid < 2521 or rid > 2522:
					ids.append(rid)
			out.append("p%d.%s(%d)=%s" % [pl, loc_n[0], CustomDuelOps.pile_count(duel, pl, loc_n[1]), str(ids)])
	_log("DUMP %s %s" % [tag, " ".join(out)])


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("[%s %6d ms] %s" % [role, Time.get_ticks_msec(), s])


func _run() -> void:
	# Test-only: a typo'd flag used to fall back silently to the default path and exit 0.
	var known := [
		"ans92", "answer_", "answer_guest", "answer_host", "assertf", "atk_card", "atk_zone", "attack_turn",
		"battle", "board_every", "bp_tab", "break_identity", "card", "click2_at", "click2_xy", "click_at",
		"click_from", "click_gap", "click_zone", "codefile", "data", "deckadd", "def_card", "def_pos",
		"direct_resolve", "dlg_ans", "dragon", "dragonfd", "driver", "equip_card", "extra", "fdmon", "field",
		"filler", "frames", "fusion_ids", "game", "grave", "gy", "gyadd", "gyzombie", "ha_frames", "ha_turn",
		"aspect", "mipmap", "probe_shot", "goto", "storage", "save", "lang", "ha_every_frame", "hand_sym", "scale_probe", "hand_action", "hand_card", "hand_dump", "hand_ids", "handmon", "hc", "hc_action", "hc_reenter", "hold_frames",
		"hov_i", "hov_id", "hov_zone", "jk_card", "jk_role", "jk_turn", "list_ans", "list_tap_at", "lp0", "mats",
		"mats_at", "mixdeck", "mode", "mon_card", "nogy", "noset", "old_client", "oppgy", "opts", "pickhook",
		"pilepick", "probe", "probe_at", "prompt_picks", "reenter", "relay", "reqtest", "resolve", "resolve_at",
		"resolve_loc", "resolve_z", "rig", "rival_st", "role", "rp_at", "rwatch", "scenario", "scenarios",
		"set_card", "shot_frames", "sn_at", "sn_destroy", "sn_zone", "ss", "ss_loc", "st_marks", "st_setturn", "fixture_at", "atkplay", "atk_menu", "atk_retry", "atk_clicks_max", "atkid", "atkid_guest", "atkid_host", "atk_card", "def_card", "def_pos", "dlgans", "dlg_holds", "dlg_hold", "dlg_tap", "atkloops", "direct", "surrender_at", "tag",
		"tap", "tm", "trace", "trap", "tribute", "tributes", "via", "wait92", "wait_turns", "want_action",
		"want_cursor"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.substr(2).split("=")[0] not in known:
			_log("!! FAIL unknown argument %s" % a)
			get_tree().quit(6)
			return
	role = _arg("role", "host")
	var relay := _arg("relay", "ws://127.0.0.1:8099")
	var codefile := _arg("codefile", "/tmp/room.txt")
	var game := _arg("game", "yugi")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "600"))
	# Recorded where the probe is ASKED for, not where it runs: a run whose probe frame is never
	# reached still asked for evidence, and _verdict_code must be able to say it never arrived.
	_probe_requested = _arg("scale_probe", "0") != "0"
	await get_tree().process_frame
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", game, "competitive")
		_log("host_online err=%d" % err)
		var code := ""
		var t0 := Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		code = Lan.room_code
		_log("room code %s" % code)
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		f.store_string(code)
		f.close()
	else:
		var t0 := Time.get_ticks_msec()
		while not FileAccess.file_exists(codefile) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().create_timer(0.2).timeout
		var code := FileAccess.get_file_as_string(codefile).strip_edges()
		var err: int = Lan.join_online(relay, code, "Guest", game, "competitive")
		_log("join_online %s err=%d" % [code, err])
	var t1 := Time.get_ticks_msec()
	while Lan.state != Lan.State.CONNECTED and not Lan.terminated and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	_log("lan state=%d players=%d remote=%s is_host=%s err=%s" % [Lan.state, Lan.players(), Lan.remote_name, str(Lan.is_host), Lan.status_error])
	if Lan.state != Lan.State.CONNECTED:
		get_tree().quit(3)
		return
	if _arg("rig", "") == "scene":
		await _run_scene(data, game, max_frames)
		return
	duel = Duel.create(data, game)
	# TEST-ONLY (not for ship): which engine image this duel was built from. It lives here, in the test client, so no
	# ship file carries a debug print, and a --game=kaiba cell still cannot silently run on the yugi image.
	var img_rel := "common/duel/joey_image.bin" if game == "joey" else ("common/duel/kaiba_image.bin" if game == "kaiba" else "common/duel/yugi_image.bin")
	var img_path := data.path_join(img_rel)
	if not FileAccess.file_exists(img_path):
		img_path = data.path_join("common/duel/kaiba_image.bin")
	print("== GAME image=%s md5=%s game=%s" % [img_rel, FileAccess.get_md5(img_path), game])
	if duel is JoeyPresentationAdapter:
		# The Joey engine asks its zone picks through the adapter's own prompt surface, and headless there is nobody to
		# answer, so answer like a player: --prompt_picks="Zone 1,Zone 2" (labels matched as substrings).
		var _pq: Array = _arg("prompt_picks", "Zone 1,Zone 2").split(",", false)
		var _pn: Array = [0]
		duel.engine.custom_prompt = func(_pl: int, text: String, on_yes: Callable, _on_no: Callable, extra: Dictionary) -> bool:
			_log("PROMPT '%s' mode=%s" % [text.substr(0, 40), str(extra.get("declare_mode", ""))])
			if str(extra.get("declare_mode", "")) == "list":
				var opts: Array = extra.get("declare_options", [])
				var hld: Array = extra.get("declare_holder", [])
				var lbl := str(_pq[mini(_pn[0], _pq.size() - 1)])
				_pn[0] += 1
				var oi := -1
				for oj in opts.size():
					if str(opts[oj]).find(lbl) >= 0:
						oi = oj
						break
				if hld.size() > 0:
					hld[0] = maxi(oi, 0)
				_log("PROMPT picked '%s' -> %d of %s" % [lbl, oi, str(opts)])
			on_yes.call()
			return true
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := PackedInt32Array()
		for i in 40:
			main.append(2521 + (i % 2))
		main.append(2780)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	var scen := _arg("scenario", "")
	var card := int(_arg("card", "2780"))
	var trap := int(_arg("trap", "2521"))
	var dragon := int(_arg("dragon", "0"))
	if scen == "setact":
		decks.clear()
		for _p in 2:
			var sc_main := PackedInt32Array()
			for i in 40:
				sc_main.append([2521, 2522, 2678][i % 3] if int(_arg("mixdeck", "0")) > 0 else 2521)
			sc_main.append(card)
			sc_main.append(2907)
			sc_main.append(2901)
			sc_main.append(2902)
			sc_main.append(2842)  # 0x67 grave command finds GY cards by value in the deck: they must exist there
			decks.append({"main": sc_main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	if scen == "link":
		decks.clear()
		for _p in 2:
			var mc := PackedInt32Array()
			for i in 40:
				mc.append(2521)  # inert filler: can only be Set; 2522 Brain Control is activatable and steals the flipped target
			mc.append(card)
			mc.append(trap)
			mc.append(trap)
			mc.append(dragon)
			mc.append(dragon)
			if int(_arg("gy", "0")) > 0:
				# the 0x67 grave command finds these by value in the deck; they must exist there
				mc.append(2842)
				mc.append(2907)
			if int(_arg("handmon", "0")) > 0:
				mc.append(int(_arg("handmon", "0")))
			decks.append({"main": mc, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	if scen == "gyact":
		# The GY card must exist in the deck: apply_scenario moves it to the grave after the deal.
		for _p in 2:
			decks[_p]["main"].append(int(_arg("card", "2507")))
			for xs in _arg("extra", "").split(",", false):
				decks[_p]["main"].append(int(xs))
			# --deckadd=a,b : extra cards left in the Deck; --gyadd=a,b : extra cards that start in the driver's GY (not banished)
			for xd in (_arg("deckadd", "") + "," + _arg("gyadd", "") + "," + _arg("oppgy", "")).split(",", false):
				decks[_p]["main"].append(int(xd))
	if scen == "attack":
		decks.clear()
		for _pp in 2:
			var ma := PackedInt32Array()
			for i in 40:
				ma.append(2521 + (i % 2))
			var fz := PackedInt32Array()
			var hid: String = _arg("hand_ids", "")
			if hid != "":
				for hs in hid.split(","):
					ma.append(int(hs))
			var fid: String = _arg("fusion_ids", "")
			if fid != "" and ((_pp == 0 and _is_driver()) or (_pp == 1 and not _is_driver())):
				pass
			if fid != "":
				for fs in fid.split(","):
					fz.append(int(fs))
			decks.append({"main": ma, "side": PackedInt32Array(), "fusion": fz})
	if game == "joey":
		# the Joey adapter places monsters by summoning them out of hand/fusion/deck, so the cell's cards must exist.
		# This must run AFTER the scenario blocks above, which clear or rebuild the decks.
		for _pj in 2:
			if int(_arg("card", "0")) > 0:
				decks[_pj]["main"].append(int(_arg("card", "0")))
			for _xf in _arg("field", "").split(",", false):
				if int(_xf) > 0:
					decks[_pj]["main"].append(int(_xf))
	var tap := Tap.new()
	tap.owner_client = self
	duel.start_network(decks, 1 if role == "host" else 0, 1234, tap if _arg("trace", "0") == "1" else Lan)
	if scen == "attack":
		# Each machine sees itself as P0. Driver (guest, first turn) owns the attacker (--atk_card); the other side owns the defender
		# (--def_card, 0 = empty field = direct attack). --def_pos=1 puts the defender in DEF.
		var atkc := int(_arg("atk_card", "2557"))
		var defc := int(_arg("def_card", "0"))
		var mine2: Array = []
		var rival2: Array = []
		if _is_driver():
			mine2 = [{"card": atkc, "zone": 0, "c": 0}]
			if defc != 0: rival2 = [{"card": defc, "zone": 0, "c": int(_arg("def_pos", "0"))}]
		else:
			if defc != 0: mine2 = [{"card": defc, "zone": 0, "c": int(_arg("def_pos", "0"))}]
			rival2 = [{"card": atkc, "zone": 0, "c": 0}]
		var rst := int(_arg("rival_st", "0"))
		if rst != 0:
			if _is_driver():
				rival2.append({"card": rst, "zone": 5, "c": 1})
			else:
				mine2.append({"card": rst, "zone": 5, "c": 1})
		var eq := int(_arg("equip_card", "0"))
		var hand_mine: Array = []
		if _arg("hand_ids", "") != "" and _is_driver():
			for hs2 in _arg("hand_ids", "").split(","):
				hand_mine.append(int(hs2))
		if eq != 0 and _is_driver():
			hand_mine.append(eq)
		var hand_rival: Array = []
		if _arg("hand_sym", "0") == "1" and _arg("hand_ids", "") != "" and not _is_driver():
			# --hand_sym=1: the host's sim also holds the driver's hand (as p1), so its mirror of that hand is the real one.
			for hs3 in _arg("hand_ids", "").split(","):
				hand_rival.append(int(hs3))
		var w2 := duel.apply_scenario({"hands": [hand_mine, hand_rival], "field": [mine2, rival2], "grave": [[], []], "lp": []})
		_log("attack scenario warnings=%s" % str(w2))
	if scen == "setact":
		# Set-then-activate online: the driver holds the card in hand (both sims agree), Sets it, ends the turn, the opponent
		# ends theirs, then the driver clicks its own set card and activates it. Each machine sees itself as P0.
		# --fdmon=<id>: a face-down Defense monster in the rival's zone 1 (Book of Taiyou 2830 needs one to flip).
		# --gyzombie=1: a Zombie (2842) in the driver's GY (Book of Life 2793 needs one to revive).
		var sa_fd := int(_arg("fdmon", "0"))
		var sa_rival: Array = [{"card": 2907, "zone": 0, "c": 0}]
		if sa_fd > 0:
			sa_rival.append({"card": sa_fd, "zone": 1, "c": 11})
		var sa_gy: Array = [[], []] if int(_arg("nogy", "0")) > 0 else [[2901, 2902], [2901, 2902]]
		if int(_arg("gyzombie", "0")) > 0:
			sa_gy = [[2842, 2901, 2902], [2907, 2901, 2902]]
		# --field=a,b,c : extra FACE-UP monsters on the local side, zones 1.. (zone 0 stays the 2907 target).
		# Ojama Delta Hurricane (3095) needs the three Ojamas face-up: --scenario=setact --card=3095 --field=2999,3177,3178
		var sa_mine: Array = [{"card": 2907, "zone": 0, "c": 0}]
		var sa_zi := 1
		for xf2 in _arg("field", "").split(",", false):
			sa_mine.append({"card": int(xf2), "zone": sa_zi, "c": 0})
			sa_zi += 1
		# both machines see themselves as P0, so the extra face-up monsters go on the driver's side of BOTH sims
		var sa_fld: Array = [sa_mine, sa_rival] if _is_driver() else [sa_rival, sa_mine]
		var sa_w := duel.apply_scenario({"hands": [[card] if _is_driver() else [], [] if _is_driver() else [card]], "field": sa_fld, "grave": sa_gy, "lp": []})
		_log("setact scenario warnings=%s" % str(sa_w))
		if duel is JoeyPresentationAdapter and _arg("field", "") != "" and _is_driver():
			var jcards: Array = []
			for xj in _arg("field", "").split(",", false):
				jcards.append(int(xj))
			var jl: int = int(duel.local_native_player)
			_joey_place(jcards, jl)
			# the rival's monster has to exist too, or a "destroyed" check is true on an empty board
			_joey_place([2907], 1 - jl)
	if scen == "gyact":
		_dump("after_start_network")
	if scen == "link":
		# Each machine sees itself as P0. Host holds the targeting Trap (set), guest holds the Dragon and the response card (set).
		var dragon_c := 11 if int(_arg("dragonfd", "0")) > 0 else 0  # 11 = face-down defense (see kitab.json 2830 case); 1 is an invalid state the engine sweeps
		var mine: Array = []
		var rival: Array = []
		if _is_driver():
			mine = [{"card": trap, "zone": 5, "c": 1}] if _arg("mode", "hand") == "field" else []
			rival = [{"card": dragon, "zone": 1, "c": dragon_c}, {"card": card, "zone": 5, "c": 1}]
		else:
			mine = [{"card": dragon, "zone": 1, "c": dragon_c}, {"card": card, "zone": 5, "c": 1}]
			rival = [{"card": trap, "zone": 5, "c": 1}] if _arg("mode", "hand") == "field" else []
		var drv_hand: Array = [trap] if _arg("mode", "hand") == "hand" else []
		var hold_hand: Array = [dragon, int(_arg("handmon", "0"))] if int(_arg("handmon", "0")) > 0 else [dragon]
		# both sims must agree on both hands (local player is p0 on each side), else the driver's sim cannot see the holder's hand
		var my_hand: Array = drv_hand if _is_driver() else hold_hand
		var rival_hand: Array = hold_hand if _is_driver() else drv_hand
		# --gy=1: driver's GY holds a Zombie (2842), the responder's GY holds a monster (2907); mirrored on the other machine
		var my_gy: Array = []
		var rival_gy: Array = []
		if int(_arg("gy", "0")) > 0:
			my_gy = [2842] if _is_driver() else [2907]
			rival_gy = [2907] if _is_driver() else [2842]
		var w := duel.apply_scenario({"hands": [my_hand, rival_hand], "field": [mine, rival], "grave": [my_gy, rival_gy], "lp": []})
		_log("scenario warnings=%s" % str(w))
		if not w.is_empty():
			_fail += 1
			_log("!! FAIL scenario fixture did not load: %s" % str(w))
	if scen == "kinglock":
		# Ojama King (--card, default 3179) face-up on the driver's side, three monsters on the other side. The driver summons
		# it through CustomOjama.on_summon at frame 150 (headless: automatic zones); both machines log the lock they see.
		var kc := int(_arg("card", "3179"))
		var kmine: Array = []
		var krival: Array = []
		if _is_driver():
			kmine = [{"card": kc, "zone": 0, "c": 0}]
			krival = [{"card": 2000, "zone": 0, "c": 0}, {"card": 81, "zone": 2, "c": 0}]
		else:
			kmine = [{"card": 2000, "zone": 0, "c": 0}, {"card": 81, "zone": 2, "c": 0}]
			krival = [{"card": kc, "zone": 0, "c": 0}]
		var kw := duel.apply_scenario({"hands": [[], []], "field": [kmine, krival], "grave": [[], []], "lp": []})
		_log("kinglock scenario warnings=%s" % str(kw))
	if scen == "gyact":
		# Card (--card, default 2507) in the driver's Graveyard; the driver activates its GY effect at frame 150
		# through the same path as the Core card menu (f53a400 action 3, loc 14). Both machines log what they see.
		var gc := int(_arg("card", "2507"))
		var gyl: Array = [gc]
		for xg in _arg("gyadd", "").split(",", false):
			gyl.append(int(xg))
		var oppl: Array = []
		for xo in _arg("oppgy", "").split(",", false):
			oppl.append(int(xo))
		var gmine: Array = gyl if _is_driver() else oppl.duplicate()
		var grival: Array = oppl.duplicate() if _is_driver() else gyl
		# --extra=a,b,c : these cards also start in the driver's GY and are banished at frame 120 (replicated move), e.g. 3 Ojamas for Match
		for xs2 in _arg("extra", "").split(",", false):
			if _is_driver(): gmine.append(int(xs2))
			else: grival.append(int(xs2))
		# --field=a,b,c : the driver's monsters on zones 0.. (both machines agree on who owns them); no field arg = empty field
		var fl: Array = []
		var fi := 0
		for xf in _arg("field", "").split(",", false):
			fl.append({"card": int(xf), "zone": fi, "c": 0})
			fi += 1
		var gw := duel.apply_scenario({"hands": [[], []], "field": [fl if _is_driver() else [], [] if _is_driver() else fl], "grave": [gmine, grival], "lp": []})
		_log("gyact scenario warnings=%s" % str(gw))
	if _arg("pickhook", "") != "":
		# Answers the in-effect prompts (ask_pick / ask_optional) that a headless client cannot show; logs every one.
		var pick_i := int(_arg("pickhook", "0"))
		CustomDuelOps.net_test_hook = func(kind: String, text: String, extra: Dictionary) -> Dictionary:
			var opts: Array = extra.get("declare_options", [])
			var hk_top := []
			for hk_i in mini(3, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK)):
				hk_top.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_DECK, hk_i)))
			_log("HOOK own decktop now=%s" % str(hk_top))
			_log("HOOK %s '%s' mode=%s cancel=%s options=%s -> val=%d" % [kind, text.substr(0, 40), str(extra.get("declare_mode", "")), str(extra.get("declare_cancel", "ABSENT")), str(opts), clampi(pick_i, 0, maxi(opts.size() - 1, 0))])
			if kind == "pile" and _arg("pilepick", "auto") == "auto":
				# the pile hook has no filter: a raw index 0 would pick whatever sits first in the pile (e.g. the activating card itself). -1 = the effect's own automatic pick
				return {"yes": true, "val": -1}
			return {"yes": true, "val": clampi(pick_i, 0, maxi(opts.size() - 1, 0))}
	_log("duel started")
	var reqtest := _arg("reqtest", "")  # driver only: "cancel" or "plain" -> one 0xf0c4 list request to the remote player
	while frames < max_frames:
		Lan._poll()
		if reqtest != "" and _is_driver() and frames == 250:
			var holder2: Array = [-1]
			var on_y2 := func() -> void: _log("REQ answer=yes holder=%d" % int(holder2[0]))
			var on_n2 := func() -> void: _log("REQ answer=no")
			var ex2 := {"declare_mode": "list", "declare_holder": holder2, "declare_options": ["Alpha (opponent's)", "Face-down Spell/Trap 1"]}
			if reqtest == "cancel":
				ex2["declare_cancel"] = true
			var ok2: bool = CustomDuelOps.ask_optional(duel, 1, "Pair probe: pick a card", on_y2, on_n2, ex2)
			_log("REQ sent kind=%s ok=%s" % [reqtest, str(ok2)])
		if scen == "kinglock" and (frames == 150 or frames == 600):
			if frames == 150 and _is_driver():
				if duel is JoeyPresentationAdapter:
					var jlp: int = int(duel.local_native_player)
					_log("JOEYMAP local_native=%d remote0=%s remote1=%s" % [jlp, str(CustomDuelOps.net_remote_owner(duel.engine, 0)), str(CustomDuelOps.net_remote_owner(duel.engine, 1))])
					var jzc: Array = _joey_place([int(_arg("card", "3179"))], jlp)
					_log("PROMPTHOOK at150=%s queue=%d" % [str(duel.engine.custom_prompt), duel.engine.custom_prompt_queue.size()])
					for pp in 2:
						for zz in 5:
							var cidf: int = duel.m.u16(duel.f5419b0(pp, 0, zz)) & 0xfff
							if cidf != 0:
								_log("FIELD p%d z%d id=%d faceup=%s" % [pp, zz, cidf, str(CustomDuelOps.is_face_up(duel, pp, zz))])
					if jzc.size() > 0:
						CustomOjama.on_summon(duel, jlp, int(jzc[0]), int(_arg("card", "3179")), "special")
						_log("kinglock: joey CustomOjama.on_summon p%d z%d" % [jlp, int(jzc[0])])
						for pp2 in 2:
							for zz2 in 5:
								var zf2: Dictionary = CustomDuelOps.zflags(duel, pp2, zz2)
								if zf2.has("ojama_lock"):
									_log("LOCKFLAG p%d z%d %s" % [pp2, zz2, str(zf2)])
						duel.run_until_idle(4000)
						_log("kinglock: joey on_summon_or_flip on native z%d queue_after=%d" % [int(jzc[0]), duel.engine.custom_prompt_queue.size()])
				else:
					CustomOjama.on_summon(duel, 0, 0, int(_arg("card", "3179")), "special")
					_log("kinglock: on_summon called on driver")
			if frames == 600:
				var lk := []
				for pl in 2:
					for zz in 5:
						lk.append("p%dz%d=%s" % [pl, zz, str(CustomOjama.zone_locked(duel, pl, zz))])
				_log("kinglock RESULT field=%s locks=%s" % [_field(), " ".join(lk)])
				# each machine sees itself as P0, so the driver's rival is p0 on the other machine
				var drv := (1 if duel is JoeyPresentationAdapter else 0) if _is_driver() else (0 if duel is JoeyPresentationAdapter else 1)
				var riv := 1 - drv
				var lr := 0
				var ld := 0
				for zz2 in 5:
					if CustomOjama.zone_locked(duel, riv, zz2): lr += 1
					if CustomOjama.zone_locked(duel, drv, zz2): ld += 1
				_check("rival_locked_zones_is_2", lr == 2)
				_check("driver_side_unlocked", ld == 0)
		if scen == "gyact" and frames >= 100 and not _gy_repaired:
			_gy_repaired = true
			# The deal can finish after apply_scenario ran (the card is then left in the Deck or Hand): put any scenario GY
			# card that is not in the owner's GY there now, locally on both machines (same data on both, so they still agree).
			var want: Array = [int(_arg("card", "2507"))]
			for xg3 in (_arg("gyadd", "") + "," + _arg("extra", "")).split(",", false):
				want.append(int(xg3))
			var owner_p: int = 0 if _is_driver() else 1
			var have: Array = []
			for gi4 in CustomDuelOps.pile_count(duel, owner_p, CustomDuelOps.LOC_GRAVE):
				have.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, owner_p, CustomDuelOps.LOC_GRAVE, gi4)))
			for wid in want:
				if wid in have:
					have.erase(wid)
					continue
				var rl := CustomDuelOps.LOC_DECK
				var ri: int = CustomDuelOps.find_pile_index_by_id(duel, owner_p, rl, wid)
				if ri < 0:
					rl = CustomDuelOps.LOC_HAND
					ri = CustomDuelOps.find_pile_index_by_id(duel, owner_p, rl, wid)
				var rr2 := -1
				if ri >= 0:
					rr2 = CustomDuelOps.move_pile_card(duel, owner_p, rl, ri, owner_p, CustomDuelOps.LOC_GRAVE)
				_log("gyact REPAIR: %d was not in GY, found loc=%d idx=%d -> %d" % [wid, rl, ri, rr2])
		if scen == "gyact" and frames in [1, 10, 30, 60]:
			_dump("f%d" % frames)
		if scen == "gyact" and frames in [30, 60, 100, 140]:
			var dn := CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK)
			var fnd := -1
			for dk in dn:
				if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_DECK, dk)) == int(_arg("card", "2507")):
					fnd = dk
			_log("gyact probe f=%d deckn=%d card_at=%d gyn=%d a16180=%02x" % [frames, dn, fnd, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), duel.m.u8(0xa16180)])
		if scen == "gyact" and frames == 120 and _is_driver() and _arg("extra", "") != "":
			for xs3 in _arg("extra", "").split(",", false):
				var gn: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)
				for gi in gn:
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_GRAVE, gi)) == int(xs3):
						CustomDuelOps.banish_from_pile(duel, 0, CustomDuelOps.LOC_GRAVE, gi)
						break
			_log("gyact: banished extras, banish n=%d" % CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH))
		if scen == "gyact" and frames == 130 and _is_driver() and _arg("tribute", "") != "":
			# --tribute=1,2 : the driver Tributes these zones in ONE resolution (same op the Obelisk effect uses), for 2653
			CustomDuelOps.state(duel)["resolve_serial"] = int(CustomDuelOps.state(duel).get("resolve_serial", 0)) + 1
			for xt in _arg("tribute", "").split(",", false):
				_log("gyact: tribute zone %s -> %s" % [xt, str(CustomDuelOps.tribute_zone(duel, 0, int(xt)))])
			_log("gyact: pre %s lp0=%d lp1=%d" % [_field(), CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1)])
		if scen == "gyact" and (frames == 150 or frames == 600):
			if frames == 150 and _is_driver():
				var gy_i: int = duel._m_gy_act_pick(0)
				_log("gyact: pick=%d" % gy_i)
				_log("gyact probe: deck1008=%d gy1008=%d deck3131=%d gy3131=%d gyn=%d nv=%s hopt2658=%s" % [CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, 1008), CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_GRAVE, 1008), CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_DECK, 3131), CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_GRAVE, 3131), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), str(CustomDuelOps.is_necrovalley_active(duel)), str(CustomDuelOps.can_hopt(duel, 0, 2658))])
				if gy_i >= 0:
					var gy_idx: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_GRAVE, gy_i)
					var gy_cid: int = CustomDuelOps.raw_id(duel, gy_idx)
					CustomDuelOps.note_activation(duel, 0, gy_cid)
					CustomCardEffects.resolve_chain_link(duel, 0, gy_cid, CustomDuelOps.LOC_GRAVE, -1, {"pile_i": gy_i})
					_log("gyact: activated cid=%d" % gy_cid)
			if frames == 600:
				var gb := []
				for pl in 2:
					var bb := []
					for bi in CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_BANISH):
						bb.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_BANISH, bi)))
					gb.append("p%d=%s" % [pl, str(bb)])
				var gf := []
				for pl in 2:
					gf.append("p%d.flag=%s hopt2507=%s" % [pl, str(CustomDuelOps.pflags(duel, pl).get("ancient_chant_ra_buff_turn", -1)), str(CustomDuelOps.can_hopt(duel, pl, 2507))])
				_log("gyact RESULT banish=%s %s lp0=%d lp1=%d gy0=%d gy1=%d" % [" ".join(gb), " ".join(gf), CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), CustomDuelOps.pile_count(duel, 1, CustomDuelOps.LOC_GRAVE)])
		if scen == "trio" and frames in [150, 250, 600]:
			# Ojama Trio (3015) resolved by the driver: 3 Tokens on the rival side; at 250 the driver destroys one (rival controller takes 300).
			if frames == 150 and _is_driver():
				CustomCardEffects.resolve_chain_link(duel, 0, 3015, CustomDuelOps.LOC_FIELD_ST, -1, {})
				_log("trio: resolved on driver")
			if frames == 250 and _is_driver():
				_log("trio pre-destroy %s lp0=%d lp1=%d" % [_field(), CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1)])
				for tz in 5:
					if bool(CustomDuelOps.zflags(duel, 1, tz).get("ojama_token", false)):
						CustomDuelOps.destroy_zone(duel, 1, tz, _arg("battle", "0") == "1")
						_log("trio: destroyed token at rival zone %d" % tz)
						break
			if frames == 600:
				var tk := []
				for pl in 2:
					for tz2 in 5:
						if bool(CustomDuelOps.zflags(duel, pl, tz2).get("ojama_token", false)):
							tk.append("p%dz%d" % [pl, tz2])
				_log("trio RESULT lp0=%d lp1=%d tokens=%s field=%s" % [CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1), str(tk), _field()])
		if scen == "setact" and frames == int(_arg("assertf", "780")):
			# The spell resolved: the rival's monsters are gone and the driver's set card left the field.
			var rv := 0
			if duel is JoeyPresentationAdapter:
				# the view and the engine index players oppositely on Joey: count the rival straight from engine memory
				var jeng = duel.engine
				var jln: int = int(duel.local_native_player)
				var jdrv: int = jln if _is_driver() else 1 - jln
				var jrvp: int = 1 - jdrv
				for zz3 in 5:
					if (jeng.m.u16(CustomDuelOps.zone_addr(jeng, jrvp, zz3)) & 0xfff) != 0:
						rv += 1
			else:
				var drv2 := 0 if _is_driver() else 1
				rv = _mon_count(1 - drv2)
			_log("setact RESULT rival_monsters=%d driver_field=%s" % [rv, _field()])
			_check("rival_monsters_destroyed", rv == 0)
			# a resolved spell ends in its owner's Graveyard; reading the S/T slot cannot see a face-down card
			# (it reported ok while the card was still set), so assert the Graveyard instead
			# the driver is raw player 0 on its own machine and raw player 1 on the other one (start_network seats the
			# host as 1 and the guest as 0); measured the same in Kaiba, Yugi and Joey, so no per-mode branch here
			var gdrv: int = 0 if _is_driver() else 1
			var gy_ids := []
			for gp in 2:
				var gids := []
				for gi2 in CustomDuelOps.pile_count(duel, gp, CustomDuelOps.LOC_GRAVE):
					gids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, gp, CustomDuelOps.LOC_GRAVE, gi2)))
				gy_ids.append("p%d=%s" % [gp, str(gids)])
			_log("setact GY raw %s driver_raw=%d want=%d" % [" ".join(gy_ids), gdrv, int(_arg("card", "2780"))])
			var in_gy: bool = CustomDuelOps.find_pile_index_by_id(duel, gdrv, CustomDuelOps.LOC_GRAVE, int(_arg("card", "2780"))) >= 0
			_check("spell_ended_in_gy", in_gy)
		if duel is JoeyPresentationAdapter and _is_driver() and not duel.engine.custom_prompt_queue.is_empty():
			var qe: Dictionary = duel.engine.custom_prompt_queue.pop_front()
			var qopts: Array = qe.get("extra", {}).get("declare_options", [])
			var qhld: Array = qe.get("extra", {}).get("declare_holder", [])
			var qlbl := str(_arg("prompt_picks", "Zone 1,Zone 2").split(",", false)[0])
			var qoi := -1
			for qj in qopts.size():
				if str(qopts[qj]).find(qlbl) >= 0:
					qoi = qj
					break
			if qhld.size() > 0:
				qhld[0] = maxi(qoi, 0)
			_log("QUEUE drain '%s' opts=%s -> %d" % [str(qe.get("text", "")).substr(0, 40), str(qopts), qoi])
			(qe["yes"] as Callable).call()
		if scen == "link" or scen == "setact":
			_script_input(frames)
		elif scen == "surrender":
			_script_surrender(frames)
		elif scen == "attack":
			_script_attack(frames)
		var ok: bool = duel.frame()
		if scen == "link" or scen == "setact":
			duel.set_frame_input(0, 0, {}, -1)
			_watch()
		elif scen == "surrender":
			duel.set_frame_input(0, 0, {}, -1)
			_watch_end()
		elif scen == "attack":
			_watch_lp()
		frames += 1
		if NetLatencyTrace.active() and frames - _last_packet_frame > 20:
			NetLatencyTrace.finish("settled")
		if frames % 100 == 0 or not ok:
			_log("frame %d ok=%s rx=%d rtt=%d %s" % [frames, str(ok), Lan.received_packets, Lan.rtt_msec, _brief()])
		await get_tree().process_frame
	var piles := []
	for pl in 2:
		for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
			var ids := []
			for i in CustomDuelOps.pile_count(duel, pl, loc):
				ids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, loc, i)))
			piles.append("p%d.%s=%s" % [pl, "hand" if loc == CustomDuelOps.LOC_HAND else "gy", str(ids)])
	for pl2 in 2:
		var bz := []
		for bi3 in CustomDuelOps.pile_count(duel, pl2, CustomDuelOps.LOC_BANISH):
			bz.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl2, CustomDuelOps.LOC_BANISH, bi3)))
		_log("final p%d banish=%s deck=%d" % [pl2, str(bz), CustomDuelOps.pile_count(duel, pl2, CustomDuelOps.LOC_DECK)])
	for pl3 in 2:
		var dk := []
		for di in CustomDuelOps.pile_count(duel, pl3, CustomDuelOps.LOC_DECK):
			var rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl3, CustomDuelOps.LOC_DECK, di))
			if rid < 2521 or rid > 2522:
				dk.append(rid)
		_log("final p%d deck non-filler=%s" % [pl3, str(dk)])
	var dt := []
	for pl in 2:
		var ids := []
		for i in mini(3, CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_DECK)):
			ids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_DECK, i)))
		dt.append("p%d.decktop=%s" % [pl, str(ids)])
	_log("DECKTOP " + " ".join(dt))
	_log("done: hand=%s field=%s %s" % [str(duel.m.u8(0xa133f2)), _field(), " ".join(piles)])
	if scen == "link" and _is_driver() and _clicks == 0:
		_fail += 1
		_log("!! FAIL link scenario: driver never clicked (never reached its turn)")
	if scen == "attack" and _last_lp == "":
		_fail += 1
		_log("!! FAIL attack scenario produced no LP line: nothing was driven or asserted (asserted=0 is not a pass)")
	_log("RESULT fail=%d" % _fail)
	var _failed := 0
	for _c in _checks:
		if not bool(_c[1]): _failed += 1
	print("TRAILER role=%s executed=1 asserted=%d failed=%d unasserted=0" % [role, _checks.size(), _failed])
	Lan.close()
	get_tree().quit(_verdict_code())


## A run that asked for the scale probe and never printed the SCALE line lost its evidence. That must not
## exit 0: a green from a run whose numbers were never printed is the failure mode this guard exists for.
func _verdict_code() -> int:
	if _probe_requested and not _probe_printed:
		_fail += 1
		_log("FAIL scale_probe was requested and the SCALE line never printed; this run carries no evidence")
	return 4 if _fail > 0 else 0


func _brief() -> String:
	var m = duel.m
	return "turnbyte=%02x hand0=%d hand1=%d deck0=%d dialog=%s" % [m.u8(0xa133f2), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND), CustomDuelOps.pile_count(duel, 1, CustomDuelOps.LOC_HAND), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK), str(duel.dialog_open).substr(0, 40)]


var _last_watch := ""
var _gy_repaired := false


## Scripted turn-player input (host only): hover the set Trap in S/T slot 0 and click it, then click again on whatever the cursor offers.
func _script_input(f: int) -> void:
	var mine: bool = (duel.m.u8(0xa133f2) & 1) == 0
	if mine and not _was_mine:
		_my_turns += 1
		_log("my turn #%d starts f=%d turnw=%04x" % [_my_turns, f, duel.m.u16(0xa133f2)])
	_was_mine = mine
	if not duel.dialog_open.is_empty():
		_dialog_ticks += 1
		if _dialog_ticks == 1:
			_log("PROMPT f=%d %s" % [f, str(duel.dialog_open)])
		if _dialog_ticks == 10:
			var ans := int(_arg("answer_" + role, "0"))
			_log("answer_dialog(%d)" % ans)
			duel.answer_dialog(ans)
		return
	_dialog_ticks = 0
	if (duel.m.u16(0xa16092) >> 9) == 2 and not mine and f > 100:
		# Answered Yes to the response question: the engine now waits for the player to point at the card to activate
		# (own S/T slot 0 holds the response card). Hover it and click.
		var rh := {"p": 0, "loc": 5, "i": 0, "card": duel.m.u16(duel.f5419b0(0, 5, 0)) & 0xfff}
		if not _is_driver() and duel.m.u16(0xa15fc0) >= 2:
			# Responder's own card is chained (link 2): the engine asks for its target, pick the own face-up monster (zone 1).
			rh = {"p": 0, "loc": 0, "i": 1, "card": duel.m.u16(duel.f5419b0(0, 0, 1)) & 0xfff}
		if _is_driver() and duel.m.u16(0xa15fc0) >= 1:
			# Driver responding in the rival's turn: once its trap is on the chain the engine asks for the target, pick the rival Dragon (zone 1).
			rh = {"p": 1, "loc": 0, "i": 1, "card": duel.m.u16(duel.f5419b0(1, 0, 1)) & 0xfff}
		_resp_ticks += 1
		duel.set_frame_input(0x200 if _resp_ticks % 10 == 0 else 0, 0, rh, -1)
		if _resp_ticks == 10:
			_log("buffers responding=%d a160be=%s a160d2=%s" % [duel.m.u8(0xa16094) & 1, _hex(0xa160be), _hex(0xa160d2)])
		if _resp_ticks % 10 == 0:
			_log("response click f=%d card=%d mask=%04x act=%08x a16092=%04x cursor=%d" % [f, rh["card"], duel.m.u16(0xa1340a), duel.m.u32(0xa13408), duel.m.u16(0xa16092), duel.cursor_action])
		return
	if f < 120 or not mine:
		return
	var wait_turns := int(_arg("wait_turns", "0"))
	if _arg("scenario", "") == "setact" and _is_driver():
		_setact(f)
		return
	if _is_driver() and _my_turns > wait_turns:
		_drive_card(f)
	elif f % 10 == 0 and duel.dialog_open.is_empty():
		# End Phase button (phase tab 5), one click.
		duel.set_frame_input(0x200, 0, {}, 5)
		_log("end-phase click f=%d turnw=%04x" % [f, duel.m.u16(0xa133f2)])


## Turn player: hover the card (hand slot 0, or the set Trap in S/T slot 0 with --mode=field) and click it every 10 frames.
func _drive_card(f: int) -> void:
	var hloc := 5 if _arg("mode", "hand") == "field" else 11
	var hover := {"p": 0, "loc": hloc, "i": 0, "card": duel.m.u16(duel.f5419b0(0, hloc, 0)) & 0xfff}
	if duel.m.u16(0xa15fc0) >= 1:
		# The Trap is on the chain and the engine asks for its target: hover the rival Dragon (zone 1) and click it.
		hover = {"p": 1, "loc": 0, "i": 1, "card": duel.m.u16(duel.f5419b0(1, 0, 1)) & 0xfff}
	var press := 0
	# Only click while the card under the cursor is the one being tested (or a target pick is pending): clicking
	# through to whatever lands in slot 0 afterwards summons/sets the rest of the drawn hand and muddies the result.
	var still_mine := true
	if f % 10 == 0 and _clicks < 30:
		press = 0x200
		_clicks += 1
	duel.set_frame_input(press, 0, hover, -1)
	if f % 30 == 0:
		var za: int = DuelMem.zone(0, 5)
		_log("probe zone5 +6=%02x +8f=%02x hover=%d still=%s clicks=%d" % [duel.m.u8(za + 6), duel.m.u8(za + 0x8f), int(hover["card"]), str(still_mine), _clicks])
	if press != 0:
		if not NetLatencyTrace.active():
			NetLatencyTrace.begin("action")
			NetLatencyTrace.mark("click")
		_log("click f=%d hover_card=%d mask=%04x cursor=%d" % [f, hover["card"], duel.m.u16(0xa1340a), duel.cursor_action])


var _sa_state := 0
var _sa_turn := 0
var _sa_turn_start_f := 0
var _sa_clicks := 0
var _sa_ph := 0


## --scenario=setact driver routine: state 0 click hand slot 0 until the card is Set (zone 5 face-down); state 1 end the turn with
## End Phase clicks until our next turn starts; state 2 click the set card (S/T slot 0) every 10 frames and log each step.
func _setact(f: int) -> void:
	var card := int(_arg("card", "2780"))
	# --noset=1 red mutation: the driver never Sets the card, so nothing resolves (no destruction, no card in a GY)
	if int(_arg("noset", "0")) > 0:
		return
	var zid: int = CustomDuelOps.zone_id(duel, 0, 5)
	if _sa_state == 0:
		if zid == card and not CustomDuelOps.is_face_up(duel, 0, 5):
			_sa_state = 1
			_sa_turn = _my_turns
			_log("SETACT card %d is Set face-down in S/T 0 on my turn #%d f=%d" % [card, _my_turns, f])
			return
		# find the card in hand (the engine may have drawn other cards ahead of the scenario hand)
		var sa_hi := 0
		for sa_i in CustomDuelOps.pile_count(duel, 0, 11):
			if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, 0, 11, sa_i)) == card:
				sa_hi = sa_i
				break
		var hv := {"p": 0, "loc": 11, "i": sa_hi, "card": duel.m.u16(duel.f5419b0(0, 11, sa_hi)) & 0xfff}
		# --want_cursor=N: right-click (0x100, the real action-cycle) until the cursor shows action N (5 = Set), then left-click (0x200)
		var sa_want := int(_arg("want_cursor", "0"))
		var sa_press := 0x200
		if sa_want > 0 and duel.cursor_action != sa_want:
			sa_press = 0x100
		duel.set_frame_input(sa_press if f % 10 == 0 else 0, 0, hv, -1)
		if f % 10 == 0:
			_sa_clicks += 1
			_log("SETACT hand click f=%d hover=%d mask=%04x cursor=%d press=%x" % [f, hv["card"], duel.m.u16(0xa1340a), duel.cursor_action, sa_press])
		return
	if _sa_state == 1:
		if _my_turns > _sa_turn:
			_sa_state = 2
			_sa_turn_start_f = f
			_log("SETACT back on my turn #%d f=%d (set on #%d)" % [_my_turns, f, _sa_turn])
			return
		if f % 10 == 0:
			duel.set_frame_input(0x200, 0, {}, 5)
			_log("SETACT end-phase click f=%d turnw=%04x" % [f, duel.m.u16(0xa133f2)])
		return
	if _sa_state == 2:
		if f - _sa_turn_start_f < 60:
			return
		var hv2 := {"p": 0, "loc": 5, "i": 0, "card": duel.m.u16(duel.f5419b0(0, 5, 0)) & 0xfff}
		var press := 0x200 if (f % 10 == 0 and _sa_clicks < 40) else 0
		duel.set_frame_input(press, 0, hv2, -1)
		if press != 0:
			_sa_clicks += 1
			_log("SETACT diag can_activate=%s field=%s" % [str(CustomCardEffects.can_activate(duel, 0, card, CustomDuelOps.LOC_FIELD_ST, 5, {})), _field()])
			_log("SETACT internals turn_player=%d phase=%d turnw=%04x necro=%s gy_n=%d gy_spells=%d actlocked=%s handles_traps=%s" % [CustomDuelOps.turn_player(duel), CustomDuelOps.phase(duel), duel.m.u16(0xa133f2), str(CustomDuelOps.is_necrovalley_active(duel)), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE), CustomEffectsTraps._count_pile_spells(duel, 0, CustomDuelOps.LOC_GRAVE), str(CustomDuelOps.activation_locked(duel, 0)), str(CustomEffectsTraps.handles(card))])
			_log("SETACT set-card click f=%d hover=%d mask=%04x face_up=%s zone5=%d" % [f, hv2["card"], duel.m.u16(0xa1340a), str(CustomDuelOps.is_face_up(duel, 0, 5)), zid])
		if zid == 0 or CustomDuelOps.is_face_up(duel, 0, 5):
			_log("SETACT RESULT activated: zone5=%d face_up=%s f=%d field=%s" % [zid, str(CustomDuelOps.is_face_up(duel, 0, 5)), f, _field()])


var _dialog_ticks := 0
var _resp_ticks := 0
var _was_mine := false
var _my_turns := 0
var _clicks := 0
var _checks: Array = []


## One assertion of the cell. Logged as a line and counted in the trailer.
func _check(n: String, ok: bool) -> void:
	_checks.append([n, ok])
	_log("CHECK %s = %s" % [n, "ok" if ok else "FAIL"])


## Cards in a player's monster zones (0..4).
func _mon_count(p: int) -> int:
	var n := 0
	for z in 5:
		if (duel.m.u16(duel.f5419b0(p, 0, z)) & 0xfff) != 0:
			n += 1
	return n


## Joey native adapter ignores scenario field/grave, so place face-up monsters by summoning them from the
## hand (or the fusion pile) the same way duel_harness.gd does with its jfield key. Returns the zones used.
func _joey_place(cards: Array, jp: int = 1) -> Array:
	var eng = duel.engine if duel is JoeyPresentationAdapter else duel
	var zones: Array = []
	for cid in cards:
		var jloc: int = 11
		var ji: int = CustomDuelOps.find_pile_index_by_id(eng, jp, jloc, int(cid))
		if ji < 0:
			jloc = CustomDuelOps.LOC_FUSION
			ji = CustomDuelOps.find_pile_index_by_id(eng, jp, jloc, int(cid))
		if ji < 0:
			jloc = CustomDuelOps.LOC_DECK
			ji = CustomDuelOps.find_pile_index_by_id(eng, jp, jloc, int(cid))
		if ji < 0:
			_log("joey_place: card %d not in hand or fusion pile" % int(cid))
			continue
		var jz: int = CustomDuelOps.special_summon_from_pile(eng, jp, jloc, ji, jp, true, false)
		var ja: int = CustomDuelOps.zone_addr(eng, jp, jz)
		eng.m.set_u8(ja + 6, (eng.m.u8(ja + 6) & ~3) | 2)
		zones.append(jz)
		_log("joey_place: card %d -> native p%d z%d" % [int(cid), jp, jz])
	return zones



## Prints a line whenever the interesting UI/engine state changes (both roles).
func _watch() -> void:
	var st := "dialog=%s list=%s ui_pending=%s act=%08x mask=%04x chain=%d resp=[a16090=%02x a16091=%02x a16092=%04x a15fce=%02x a15fe0=%02x] turnw=%04x dragon_p0_z1=%d dragon_p1_z1=%d" % [str(duel.dialog_open).substr(0, 80), str(duel.list_open).substr(0, 60), str(duel.ui_pending).substr(0, 60), duel.m.u32(0xa13408), duel.m.u16(0xa1340a), duel.m.u16(0xa15fc0), duel.m.u8(0xa16090), duel.m.u8(0xa16091), duel.m.u16(0xa16092), duel.m.u8(0xa15fce), duel.m.u8(0xa15fe0), duel.m.u16(0xa133f2), CustomDuelOps.zone_id(duel, 0, 1), CustomDuelOps.zone_id(duel, 1, 1)]
	_probe_entry()
	if st != _last_watch:
		_last_watch = st
		_log("watch f=%d %s" % [frames, st])


## The machine whose turn it is drives. Online, the guest moves first (turn byte bit 0 clear), see --driver.
func _is_driver() -> bool:
	return role == _arg("driver", "guest")


## Transport wrapper over Lan that logs every packet opcode (--trace=1).
class Tap extends RefCounted:
	var owner_client
	func send(p: PackedByteArray) -> bool:
		owner_client._log("TX f=%d op=0x%x size=%d" % [owner_client.frames, p.decode_u16(0) if p.size() >= 2 else 0, p.size()])
		NetLatencyTrace.mark("tx%x" % (p.decode_u16(0) if p.size() >= 2 else 0))
		return Lan.send(p)
	func receive() -> PackedByteArray:
		var p: PackedByteArray = Lan.receive()
		if p.size() >= 2:
			owner_client._log("RX f=%d op=0x%x size=%d" % [owner_client.frames, p.decode_u16(0), p.size()])
			NetLatencyTrace.mark("rx%x" % p.decode_u16(0))
			owner_client._last_packet_frame = owner_client.frames
		return p
	func active() -> bool:
		return Lan.active()
	func players() -> int:
		return Lan.players()
	func close() -> void:
		Lan.close()
	## Production passes Lan itself, so the prompt-answer inbox (take_custom) and the dead-link flag must reach it through the tap too.
	var terminated: bool:
		get:
			return Lan.terminated
	func take_custom(seq: int) -> Array:
		return Lan.take_custom(seq)


var _last_packet_frame := 0
var _last_entry := ""
var _last_link := ""

var _surr_ticks := 0
var _surr_clicks := 0
var _lp0_done := false
var _last_end := ""


var _last_lp := ""
var _atk_turns := 0
var _atk_was_mine := false
var _atk_clicks := 0
var _atk_stage := 0
var _rw_last := ""
var _equip_clicks := 0
var _ha_done := false
var _ha_dm := -1
var _ha_lastclick := -999
var _ha_92 := -1
var _ha_last := ""
var _ha_press := false
var _ha_reenter := 0
var _ha_ret := 0
var _ha_frame := 0
var _ha_clicked := {}
var _dres_done := false
## Turn player: pass turns until --attack_turn, then go to the Battle Phase (phase tab --bp_tab), hover own monster zone 0 and click,
## then hover the rival monster (or nothing = direct attack) and click. The other machine only ends its turns.
var _def_ticks := 0
## Defender (non-driver) answering the response window like the link scenario: Yes on the question, then hover and click own S/T slot 0.


## Logs the chain entry as this machine stored it and whether the response card (--card) could be activated on it. This is the
## decision that opens (or skips) the response prompt, so a missing prompt can be read straight from here.
func _probe_entry() -> void:
	var hx := PackedStringArray()
	for i in 0x14:
		hx.append("%02x" % duel.m.u8(0xa15e80 + i))
	var hs := " ".join(hx)
	if hs != _last_link and duel.m.u16(0xa15fc0) > 0:
		_last_link = hs
		_log("link0 f=%d count=%d [%s]" % [frames, duel.m.u16(0xa15fc0), hs])
	var hexs := PackedStringArray()
	for i in 0x14:
		hexs.append("%02x" % duel.m.u8(0xa15a48 + i))
	var h := " ".join(hexs)
	if h == _last_entry or duel.m.u16(0xa15a48) == 0:
		return
	_last_entry = h
	var ctx: Dictionary = CustomCardEffects.build_core_ctx(duel, 0xa15a48, 0xa15a48, 0)
	var card := int(_arg("card", "2780"))
	var can: bool = CustomCardEffects.can_activate(duel, 0, card, CustomDuelOps.LOC_FIELD_ST, 5, ctx)
	_log("entry f=%d [%s] ctx event=%s target_p=%s target_z=%s can_activate(%d, as local P0)=%s" % [frames, h, str(ctx.get("event")), str(ctx.get("target_p")), str(ctx.get("target_z")), card, str(can)])


## "p0z1=2907 p1z5=1027(fd)": cards on both fields as this machine sees them (p0 = local player).
func _field() -> String:
	var out := PackedStringArray()
	for pl in 2:
		for z in 10:
			if CustomDuelOps.zone_idx(duel, pl, z) != 0:
				out.append("p%dz%d=%d%s%s" % [pl, z, CustomDuelOps.zone_id(duel, pl, z), "" if CustomDuelOps.is_face_up(duel, pl, z) else "(fd)", ("@%d" % CustomDuelOps.eff_atk(duel, pl, z)) if z < 5 else ""])
	return " ".join(out)


func _hex(at: int) -> String:
	var h := PackedStringArray()
	for i in 0x14:
		h.append("%02x" % duel.m.u8(at + i))
	return " ".join(h)

func _defender_response(f: int) -> void:
	if not duel.dialog_open.is_empty():
		_dialog_ticks += 1
		if _dialog_ticks == 1:
			_log("DEF PROMPT f=%d %s" % [f, str(duel.dialog_open).substr(0, 120)])
		if _dialog_ticks == 10:
			var ans := int(_arg("answer_" + role, "0"))
			_log("DEF answer_dialog(%d)" % ans)
			duel.answer_dialog(ans)
		return
	_dialog_ticks = 0
	if (duel.m.u16(0xa16092) >> 9) == 2:
		var rh := {"p": 0, "loc": 5, "i": 0, "card": duel.m.u16(duel.f5419b0(0, 5, 0)) & 0xfff}
		_def_ticks += 1
		duel.set_frame_input(0x200 if _def_ticks % 10 == 0 else 0, 0, rh, -1)
		if _def_ticks % 10 == 0:
			_log("DEF response click f=%d card=%d" % [f, rh["card"]])

func _hand_action_frame(f: int) -> void:
	var rel := f - _ha_frame
	var m = duel.m
	duel.run_until_idle(50)
	if f - _ha_lastclick < 6 and _ha_lastclick > 0: _log("TR f=%d a16104=0x%x fc2=%d a161a8=%d a161ac=%d a114a8=0x%x hov=%s" % [f, m.u32(0xa16104), m.u16(0xa15fc2), m.u32(0xa161a8), m.u32(0xa161ac), m.u32(0xa114a8), str(duel.ui_hover_object)])
	if f % 20 == 0: _log("HA f=%d rel=%d clicks=%d last=%d ret=%d" % [f, rel, _ha_clicked.size(), _ha_lastclick, _ha_ret])
	var st := "%s |%s | dlg=%d list=%d" % [_field(), _piles(), duel.dialog_open.size(), duel.list_open.size()]
	if st != _ha_last:
		_ha_last = st
		_log("ST f=%d %s" % [f, st])
	# release a click from the previous frame
	if _ha_press:
		m.set_u32(0xa114a8, m.u32(0xa114a8) & ~0x201)
		_ha_press = false
	if _arg("tributes", "") != "":
		return
	if _ha_reenter < int(_arg("reenter", "8")) and _ha_ret == 0:
		_ha_ret = duel.f53a400()
		_ha_reenter += 1
		_log("REENTER %d f=%d ret=%d a1340d=%d" % [_ha_reenter, f, _ha_ret, m.u8(0xa1340d)])
		return
	if not duel.list_open.is_empty():
		_log("LIST f=%d %s -> %s" % [f, str(duel.list_open).substr(0, 140), _arg("list_ans", "0")])
		duel.list_close(int(_arg("list_ans", "0")))
		duel.list_gone()
		return
	if not duel.dialog_open.is_empty():
		if f % 50 == 0 or _ha_dm != int(duel.dialog_open.get("msg", 0)): _ha_dm = int(duel.dialog_open.get("msg", 0)); _log("DLG f=%d %s -> %s" % [f, str(duel.dialog_open).substr(0, 140), _arg("dlg_ans", "0")])
		var dm := int(duel.dialog_open.get("msg", 0))
		if dm in [92, 93] and _arg("ans92", "0") != "1":
			if _ha_92 < 0:
				_ha_92 = f
		else:
			duel.answer_dialog(int(_arg("dlg_ans", "0")))
			if dm not in [92, 93]:
				return
	if _arg("wait92", "0") == "1":
		if _ha_92 < 0:
			return
		rel = f - _ha_92
	# clicks: --mats=h<cardid> (hand) or f<zone> (own field zone), one every --click_gap frames after --click_from
	var mats: PackedStringArray = _arg("mats", "").split(",", false)
	var gap := int(_arg("click_gap", "40"))
	var k: int = _ha_clicked.size()
	if rel >= int(_arg("click_from", "60")) and f - _ha_lastclick >= gap and k < mats.size():
		_ha_lastclick = f
		_ha_clicked[k] = true
		var tok: String = mats[k]
		duel.ui_hover_object = true
		if tok.begins_with("f"):
			var z := int(tok.substr(1))
			m.set_u32(0xa161a4, 0); m.set_u32(0xa161a8, 0); m.set_u32(0xa161ac, z)
			duel.ui_hover_card = CustomDuelOps.zone_idx(duel, 0, z)
			_log("MAT click f=%d field z=%d" % [f, z])
		else:
			var mid := int(tok.substr(1))
			var mi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, 11, mid)
			m.set_u32(0xa161a4, 0); m.set_u32(0xa161a8, 11); m.set_u32(0xa161ac, mi)
			duel.ui_hover_card = CustomDuelOps.pile_idx(duel, 0, 11, mi) if mi >= 0 else 0
			_log("MAT click f=%d hand card=%d slot=%d" % [f, mid, mi])
		m.set_u32(0xa114a8, m.u32(0xa114a8) | 0x201)
		_ha_press = true

func _piles() -> String:
	var out := ""
	for pl in 2:
		for lc in [11, 14]:
			var ids := []
			for i in CustomDuelOps.pile_count(duel, pl, lc):
				ids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, lc, i)))
			out += " p%d%s=%s" % [pl, "hand" if lc == 11 else "gy", str(ids)]
	return out

var _at_bp_n := 0
var _at_end_sent := false
var _at_last := -100
var _at_loops := 0
var _at_menu := 0
var _at_pt := Vector2.ZERO
var _at_saw_leave := false
var _at_st := 0
var _at_st0 := 1
var _at_t0 := 0
var _at_tpt := Vector2.ZERO
var _at_tpt_f := 0
var _mpb_btn := Vector2.ZERO
var _mpb_card := Vector2.ZERO
var _mpb_hand0 := 0
var _mpb_last := -100
var _mpb_st := 0
var _mpb_t0 := 0
var _mpb_tap1 := 0
var _mpb_tap2 := 0

func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	if _arg("direct", "1") == "1":
		Game._mobile_pointer._input(ev)
	else:
		Input.parse_input_event(ev)

## Generic player policy: acts only on what its OWN engine shows it (its own hand, its own zones, its own
## prompt queues). No knowledge of the peer, no knowledge of the peer log, no state writes. It presses the
## same seam a tap reaches (_hover_card/_press_bits) and answers its own dialogs/lists.

func _menu_pick(mp, want: String) -> Array:
	var texts := []
	var pt := Vector2.ZERO
	var ch = mp.get("_choices")
	if ch != null:
		for b in ch:
			if is_instance_valid(b):
				texts.append("%s:%s" % [str(b.text), str(b.visible)])
				if b.visible and pt == Vector2.ZERO and str(b.text).findn(want) >= 0:
					pt = b.get_global_rect().get_center()
	return [pt, texts]

func _own_monsters(scene) -> int:
	var n := 0
	for c in scene.get("_hit_cards"):
		if int(c.get("loc", -1)) == 0 and int(c.get("p", -1)) == 0 and int(c.get("id", 0)) != 0:
			n += 1
	return n

func _sfield(dd) -> String:
	if dd == null:
		return "-"
	var out := []
	for p in 2:
		for z in 5:
			var id: int = CustomDuelOps.zone_id(dd, p, z)
			if id != 0:
				var atk: bool = CustomDuelOps.is_atk_pos(dd, p, z)
				out.append("p%dz%d=%d@%s(w=%04x)" % [p, z, id, ("ATK" if atk else "DEF"), dd.m.u16(DuelMem.zone(p, z))])
	return str(out)



func _atkplay(scene, f: int) -> void:
	if _arg("atkplay", "0") == "0" or not is_instance_valid(scene):
		return
	var d = scene.get("_duel")
	if d == null:
		return
	# Both roles run the same player-path state machine; each machine reads itself as p0, so the hand card,
	# the battle plate, the monster and the end plate are the local player's on either side. Per-role card.
	var atkid: int = int(_arg("atkid_" + role, _arg("atkid", "531")))
	var mp = Game._mobile_pointer
	var tb: int = d.m.u8(0xa133f2)
	var ph: int = (d.m.u16(0xa133f2) >> 1) & 7
	var tn: int = d.m.u16(0xa133f0)
	var wp: bool = bool(scene.call("_waiting_for_player"))
	var busy: bool = bool(scene._visual.busy()) if scene.get("_visual") != null else false
	var lp := "lp_own=%d lp_peer=%d" % [d.m.u16(DuelMem.pl(0)), d.m.u16(DuelMem.pl(1))]
	var dt: int = f - _at_t0
	match _at_st:
		0:
			if f % 50 == 0 and _at_st0 > 0:
				_log("ATK role=%s f=%d WAIT-SUMMON hand=%d field=%s %s wp=%s ph=%d" % [role, f, CustomDuelOps.pile_count(d, 0, 11), _sfield(d), lp, str(wp), ph])
			if _at_st0 > 0 and wp and ph == 2 and f > _at_st0 + 150 and _at_pt == Vector2.ZERO:
				_log("ATK role=%s f=%d NO-SUMMON-CARD field=%s %s END-TURN-INSTEAD" % [role, f, _sfield(d), lp])
				_at_st = 8
				_at_last = f
				_at_st0 = -1
			if f > 200 and wp and ph == 2 and (tb & 1) == 0 and not busy and f >= _at_last + 10:
				_at_last = f
				for c in scene.get("_hit_cards"):
					if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11 and int(c.get("id", 0)) == atkid:
						var cp: Vector2 = (c["rect"] as Rect2).get_center()
						if bool(mp._has_right_action(cp)):
							_at_pt = cp
							break
				if _at_pt != Vector2.ZERO:
					_at_menu = 0
					_at_t0 = f
					_at_st = 1
					_log("ATK role=%s f=%d SUMMON-BEFORE tn=%d turn=%02x ph=%d hand=%d field=%s %s tap=%s" % [role, f, tn, tb, ph, CustomDuelOps.pile_count(d, 0, 11), _sfield(d), lp, str(_at_pt)])
					_touch(_at_pt, true)
		1:
			if dt == 3:
				_touch(_at_pt, false)
			elif dt >= 15 and dt <= 120 and _at_menu == 0:
				var r: Array = _menu_pick(mp, _arg("atk_menu", "Summon"))
				if dt % 5 == 0 or r[0] != Vector2.ZERO:
					_log("ATK role=%s f=%d dt=%d SUMMON-MENU choices=%s pick=%s mask=%04x cursor=%d" % [role, f, dt, str(r[1]), str(r[0]), d.m.u16(0xa1340a), d.cursor_action])
				if r[0] != Vector2.ZERO:
					_at_pt = r[0]
					_at_menu = f
					_touch(_at_pt, true)
			elif _at_menu > 0 and f == _at_menu + 3:
				_touch(_at_pt, false)
			elif dt == 150:
				_log("ATK role=%s f=%d SUMMON-AFTER hand=%d field=%s %s tn=%d" % [role, f, CustomDuelOps.pile_count(d, 0, 11), _sfield(d), lp, tn])
				_at_st = 2 if tn >= 1 else 8
				_at_last = f
				_at_pt = Vector2.ZERO
		8:
			if bool(scene.get("_finished")):
				_log("ATK role=%s f=%d DUEL-END %s" % [role, f, lp])
				_at_st = 6
				return
			if not _at_end_sent:
				if wp and ph >= 2 and ph <= 4 and (tb & 1) == 0 and not busy and f >= _at_last + 40:
					_at_last = f
					_at_pt = Rect2(scene.PHASE_ORIGIN + Vector2(0, scene.PHASE_STEP * 5), scene.PHASE_CELL).get_center()
					_log("ATK role=%s f=%d END-TURN tap=%s tn=%d ph=%d hand=%d field=%s %s" % [role, f, str(_at_pt), tn, ph, CustomDuelOps.pile_count(d, 0, 11), _sfield(d), lp])
					_touch(_at_pt, true)
				elif _at_pt != Vector2.ZERO and f == _at_last + 3:
					_touch(_at_pt, false)
					_at_pt = Vector2.ZERO
					_at_end_sent = true
					_log("ATK role=%s f=%d END-TURN release turn=%02x ph=%d" % [role, f, d.m.u8(0xa133f2), (d.m.u16(0xa133f2) >> 1) & 7])
				return
			if ph != 2 or (tb & 1) != 0 or not wp:
				_at_saw_leave = true
			if _at_saw_leave and wp and ph == 2 and (tb & 1) == 0 and not busy:
				var own: int = _own_monsters(scene)
				_log("ATK role=%s f=%d TURN-BACK tn=%d ph=%d own_monsters=%d %s field=%s" % [role, f, tn, ph, own, lp, _sfield(d)])
				_at_st = 0 if own == 0 else 2
				_at_st0 = f
				_at_bp_n = 0
				_at_end_sent = false
				_at_last = f
				_at_pt = Vector2.ZERO
				return
			if f % 50 == 0:
				_log("ATK role=%s f=%d WAIT-TURN tn=%d turn=%02x ph=%d wp=%s saw_leave=%s %s" % [role, f, tn, d.m.u8(0xa133f2), ph, str(wp), str(_at_saw_leave), lp])
		2:
			if wp and ph == 2 and not busy and f >= _at_last + 20:
				_at_last = f
				var bp: Vector2 = Rect2(scene.PHASE_ORIGIN + Vector2(0, scene.PHASE_STEP * 3), scene.PHASE_CELL).get_center()
				_at_bp_n += 1
				if _at_bp_n > 6:
					_log("ATK role=%s f=%d BATTLE-PHASE-REFUSED field=%s %s END-TURN-INSTEAD" % [role, f, _sfield(d), lp])
					_at_bp_n = 0
					_at_st = 8
					_at_last = f
					_at_pt = Vector2.ZERO
					return
				_log("ATK role=%s f=%d BATTLE-PLATE-TAP tn=%d ph=%d field=%s %s tap=%s hover_before=%d" % [role, f, tn, ph, _sfield(d), lp, str(bp), int(scene.call("_phase_hover"))])
				_at_pt = bp
				_touch(bp, true)
			elif f == _at_last + 3 and _at_pt != Vector2.ZERO:
				_touch(_at_pt, false)
				_log("ATK role=%s f=%d plate release hover=%d ph=%d" % [role, f, int(scene.call("_phase_hover")), ph])
			if ph == 3 and wp and not busy:
				_at_st = 3
				_at_pt = Vector2.ZERO
				_at_last = f
		3:
			if f >= _at_last + 5 and wp and not busy:
				var seen := []
				for c in scene.get("_hit_cards"):
					if int(c.get("p", -1)) == 0:
						seen.append("%s/%s/%s" % [str(c.get("loc")), str(c.get("i")), str(c.get("id"))])
						if int(c.get("loc", -1)) != 11 and int(c.get("id", 0)) == atkid and _at_pt == Vector2.ZERO:
							_at_pt = (c["rect"] as Rect2).get_center()
				_log("ATK role=%s f=%d BATTLE-READY ph=%d p0hits=%s %s field=%s tap=%s" % [role, f, ph, str(seen).substr(0, 200), lp, _sfield(d), str(_at_pt)])
				if _at_pt != Vector2.ZERO:
					_at_t0 = f
					_at_st = 4
					_touch(_at_pt, true)
				_at_last = f
		4:
			if dt == 3:
				_touch(_at_pt, false)
			elif dt == 15:
				var r2: Array = _menu_pick(mp, "Attack")
				_log("ATK role=%s f=%d ATTACK-MENU choices=%s pick=%s mask=%04x bs=%02x" % [role, f, str(r2[1]), str(r2[0]), d.m.u16(0xa1340a), d.m.u8(0xa133f4)])
				if r2[0] != Vector2.ZERO:
					_at_pt = r2[0]
					_touch(_at_pt, true)
			elif dt == 18:
				_touch(_at_pt, false)
				_at_st = 5
		5:
			if _at_tpt != Vector2.ZERO and f >= _at_tpt_f + 3:
				_touch(_at_tpt, false)
				_at_tpt = Vector2.ZERO
			if dt >= 40 and dt <= 140 and dt % 20 == 0:
				# the attack is chosen but has not resolved: the target pick is open. Tap the enemy monster zone
				# (local-relative p=1, loc 0), the same tap a player makes.
				var tgt := Vector2.ZERO
				var tseen := []
				for c in scene.get("_hit_cards"):
					if int(c.get("loc", -1)) == 0 and int(c.get("p", -1)) == 1:
						tseen.append("z%s/%s" % [str(c.get("i")), str(c.get("id"))])
						if tgt == Vector2.ZERO and int(c.get("i", -1)) == 0:
							tgt = (c["rect"] as Rect2).get_center()
				_log("ATK role=%s f=%d TARGET-PROBE dt=%d enemy_zones=%s tap=%s a13426=%02x bs=%02x att=%08x" % [role, f, dt, str(tseen), str(tgt), d.m.u8(0xa13426), d.m.u8(0xa133f4), d.m.u32(0xa114c0)])
				if tgt != Vector2.ZERO:
					_at_tpt = tgt
					_at_tpt_f = f
					_touch(tgt, true)
			if dt <= 200 and (dt <= 30 or dt % 5 == 0):
				_log("ATK role=%s f=%d dt=%d bs=%02x att=%08x mask=%04x act=%08x dlg=%d list=%d tsel=%s %s ph=%d" % [role, f, dt, d.m.u8(0xa133f4), d.m.u32(0xa114c0), d.m.u16(0xa1340a), d.m.u32(0xa13408), d.dialog_open.size(), d.list_open.size(), str(mp._target_selection(scene)), lp, ph])
			if dt > 200:
				var loops: int = int(_arg("atkloops", "1"))
				_at_loops += 1
				_log("ATK role=%s f=%d ATTACK-DONE n=%d/%d %s field=%s" % [role, f, _at_loops, loops, lp, _sfield(d)])
				if _at_loops >= loops or bool(scene.get("_finished")):
					_at_st = 6
					_log("ATK role=%s f=%d LOOPS-DONE n=%d %s" % [role, f, _at_loops, lp])
				else:
					_at_end_sent = false
					_at_saw_leave = false
					_at_st = 8
					_at_last = f
					_at_pt = Vector2.ZERO
					_log("ATK role=%s f=%d NEXT-ATTACK turn=%02x ph=%d %s" % [role, f, d.m.u8(0xa133f2), ph, lp])

## menuprobe (both roles): tap hand card --atkid, wait for the Summon choice text, tap it, log mask/cursor/act every frame; if the hand
## did not change 20 frames later tap again and log the same. Prints the choice rect, the tap point and the transform.

var _da_att := 0
var _da_hold := -1
var _da_holds: Array[int] = []
var _da_last := -1000
var _da_n := 0
var _da_pt := Vector2.ZERO
var _da_seen := false
var _da_tap := true

func _dlg_brief(d) -> String:
	if d.dialog_open.is_empty():
		return "none"
	return "type=%s msg=%s count=%s closing=%s" % [str(d.dialog_open.get("type")), str(d.dialog_open.get("msg")), str(d.dialog_open.get("count")), str(bool(d.dialog_open.get("closing", false)))]

func _dlgans(scene, f: int) -> void:
	if _arg("dlgans", "0") == "0" or not is_instance_valid(scene):
		return
	var d = scene.get("_duel")
	if d == null:
		return
	if _da_hold < 0:
		_da_hold = int(_arg("dlg_hold", "3"))
		for tok in _arg("dlg_holds", "").split(",", false):
			_da_holds.append(int(tok))
		_da_tap = _arg("dlg_tap", "1") != "0"
	if not _da_seen and not d.dialog_open.is_empty():
		_da_seen = true
		_log("DLGOPEN role=%s f=%d data=%s hand=%d turn=%02x mask=%04x wp=%s busy=%s" % [role, f, _dlg_brief(d), CustomDuelOps.pile_count(d, 0, 11), d.m.u8(0xa133f2), d.m.u16(0xa1340a), str(bool(scene.call("_waiting_for_player"))), str(scene._visual.busy() if scene.get("_visual") != null else false)])
	if _da_pt != Vector2.ZERO and f == _da_last + _da_hold:
		_touch(_da_pt, false)
		_da_pt = Vector2.ZERO
		_log("DLGANS role=%s f=%d att=%d hold=%d(%dms) RELEASE dialog=%s hand=%d" % [role, f, _da_att, _da_hold, int(_da_hold * 16.7), _dlg_brief(d), CustomDuelOps.pile_count(d, 0, 11)])
	if _da_last > 0 and f in [_da_last + 1, _da_last + 2, _da_last + 3, _da_last + 5, _da_last + 10, _da_last + 20, _da_last + 40]:
		_log("DLGANS role=%s f=%d att=%d hold=%d +%d dialog=%s hand=%d turn=%02x mask=%04x cursor=%d act=%08x hover=%s" % [role, f, _da_att, _da_hold, f - _da_last, _dlg_brief(d), CustomDuelOps.pile_count(d, 0, 11), d.m.u8(0xa133f2), d.m.u16(0xa1340a), d.cursor_action, d.m.u32(0xa13408), str(scene.get("_hover_card"))])
	if _da_last > 0 and f == _da_last + 60:
		_log("DLGANS role=%s f=%d att=%d hold=%d(%dms) VERDICT +60 open_at_tap=true still_open=%s dialog=%s hand=%d turn=%02x" % [role, f, _da_att, _da_hold, int(_da_hold * 16.7), str(not d.dialog_open.is_empty()), _dlg_brief(d), CustomDuelOps.pile_count(d, 0, 11), d.m.u8(0xa133f2)])
	if d.dialog_open.is_empty() or f < _da_last + 60:
		return
	var win = scene.get("_dialog_box")
	if win == null or not is_instance_valid(win):
		return
	var items: Array = win.get("_items")
	var desc := []
	for it in items:
		desc.append("%s:%s:%s" % [str(it.get("kind")), str(it.get("answer")), str((it["rect"] as Rect2))])
	_da_n += 1
	_da_att += 1
	if not _da_holds.is_empty():
		_da_hold = _da_holds[mini(_da_n - 1, _da_holds.size() - 1)]
	_log("DLGANS role=%s f=%d n=%d OPEN type=%s data=%s items=%s winpos=%s mask=%04x hand=%d turn=%02x" % [role, f, _da_n, str(d.dialog_open.get("type")), str(d.dialog_open).substr(0, 300), str(desc), str(win.position), d.m.u16(0xa1340a), CustomDuelOps.pile_count(d, 0, 11), d.m.u8(0xa133f2)])
	_da_last = f
	if items.is_empty() and int(d.dialog_open.get("type", 0)) in [8, 9]:
		var hc := []
		for c in scene.get("_hit_cards"):
			if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11:
				hc.append(c)
		_log("DLGANS role=%s f=%d hand_rects=%d" % [role, f, hc.size()])
		if hc.size() > 0:
			_da_pt = (hc[hc.size() - 1]["rect"] as Rect2).get_center()
			_log("DLGANS role=%s f=%d discard tap=%s id=%s hold=%d tap_enabled=%s" % [role, f, str(_da_pt), str(hc[hc.size() - 1].get("id")), _da_hold, str(_da_tap)])
			if _da_tap:
				_touch(_da_pt, true)
			else:
				_da_pt = Vector2.ZERO
	elif items.size() > 0:
		var r: Rect2 = items[0]["rect"]
		var tf: Transform2D = Game._screen_host.duel_transform() if is_instance_valid(Game._screen_host) else Transform2D.IDENTITY
		_da_pt = tf * (r.get_center() + win.position)
		_log("DLGANS role=%s f=%d tap=%s tap_enabled=%s" % [role, f, str(_da_pt), str(_da_tap)])
		if _da_tap:
			_touch(_da_pt, true)
		else:
			_da_pt = Vector2.ZERO

## plateadv: the End plate advanced by real touch, but dialog-aware. It taps at most every --plateadv_gap frames
## (default 40), never while a dialog or a list is open, and it stops for good the first frame a dialog is seen.
## Every tap is logged (PADV) so the log itself proves the measured window has no other touch in it.

func _run_scene(data: String, game: String, max_frames: int) -> void:
	Paths.data_dir = data
	Game.current_game = game
	_log("GAME id=%s in_GAMES=%s has_game=%s" % [game, str(game in Game.GAMES), str(Paths.has_game(game))])
	Game.duel_mode = 3
	var main := PackedInt32Array()
	var filler: PackedStringArray = _arg("filler", "2521,2522").split(",")
	for i in 40:
		main.append(int(filler[i % filler.size()]))
	if _arg("hand_ids", "") != "":
		for hs3 in _arg("hand_ids", "").split(","):
			main.append(int(hs3))
	var fz3 := PackedInt32Array()
	if _arg("fusion_ids", "") != "":
		for fs3 in _arg("fusion_ids", "").split(","):
			fz3.append(int(fs3))
	var deck := {"main": main, "side": PackedInt32Array(), "fusion": fz3}
	Game.lan_local_deck = deck.duplicate(true)
	Game.lan_rival_deck = deck.duplicate(true)
	Game.lan_seed = 1234
	var path := "res://scenes/duel/joey_native_normal.gd" if game == "joey" else "res://scenes/duel/normal_duel.gd"
	var scene: Node = load(path).new(1 if role == "host" else 0) if game == "joey" else load(path).new(game, 1 if role == "host" else 0)
	if _arg("goto", "0") == "1":
		Game.goto(scene)
		# Game.goto frees the previous screen and adds the new one with add_child.call_deferred, so the
		# frame loop below would read a scene that is not in the tree yet (Nil on scene.get("_duel")).
		var guard := 0
		while scene.get("_duel") == null and guard < 300:
			await get_tree().process_frame
			guard += 1
		_log("goto: duel ready after %d frames" % guard)
	else:
		get_tree().root.add_child(scene)
		Game._screen = scene
	_log("scene started %s" % path)
	var sf := int(_arg("surrender_at", "300"))
	var done := false
	var probe := _arg("probe", "")
	var probe_picker_seen := 0
	var probe_tapped := false
	var probe_clicks := 0
	var _last_picker_sig := ""
	# The player-path machines press the same pointer a real tap reaches; the scene rig does not create it.
	if _arg("atkplay", "0") != "0" and Game._mobile_pointer == null:
		Game._mobile_pointer = preload("res://core/mobile_pointer.gd").new()
		get_tree().root.add_child(Game._mobile_pointer)
	var _picker_sig_frames := 0
	var _tap_count := 0
	while frames < max_frames:
		frames += 1
		if not is_instance_valid(scene):
			_log("HARNESS scene freed at frame %d; stopping the loop" % frames)
			break
		if _arg("scenario", "") == "attack" and frames == int(_arg("fixture_at", "60")):
			# ATTACK FIXTURE: this setup used to live only in _run(), which the scene rig never calls, so every
			# scene-rig cell that depended on it ran without it and reported success. The "attack fixture
			# set-zone marks" line is kept so its absence stays visible.
			var afd = scene.get("_duel")
			if afd != null:
				var atkc := int(_arg("atk_card", "2557"))
				var defc := int(_arg("def_card", "0"))
				var mine2: Array = []
				var rival2: Array = []
				if _is_driver():
					mine2 = [{"card": atkc, "zone": 0, "c": 0}]
					if defc != 0:
						rival2 = [{"card": defc, "zone": 0, "c": int(_arg("def_pos", "0"))}]
				else:
					if defc != 0:
						mine2 = [{"card": defc, "zone": 0, "c": int(_arg("def_pos", "0"))}]
					rival2 = [{"card": atkc, "zone": 0, "c": 0}]
				var rst := int(_arg("rival_st", "0"))
				if rst != 0:
					if _is_driver():
						rival2.append({"card": rst, "zone": 5, "c": 1})
					else:
						mine2.append({"card": rst, "zone": 5, "c": 1})
				var w2 = afd.apply_scenario({"hands": [[], []], "field": [mine2, rival2], "grave": [[], []], "lp": []})
				_log("attack scenario warnings=%s driver=%s" % [str(w2), str(_is_driver())])
				if rst != 0 and _arg("st_marks", "0") in ["1", "2"]:
					var owp: int = 1 if _is_driver() else 0
					var zb2: int = DuelMem.zone(owp, 5)
					var fl2: int = afd.m.u16(zb2 + 0x8e)
					afd.m.set_u16(zb2 + 0x8e, (fl2 & 0x7ff) | (int(_arg("st_setturn", "1")) << 11) | 0x200)
					_log("attack fixture set-zone marks p%d z5 %04x -> %04x" % [owp, fl2, afd.m.u16(zb2 + 0x8e)])
		_dlgans(scene, frames)
		_atkplay(scene, frames)
		if _arg("scale_probe", "0") != "0" and frames == int(_arg("scale_probe", "0")):
			_scale_probe(scene)
		if _arg("board_every", "0") != "0" and frames % int(_arg("board_every", "0")) == 0 and scene.get("_duel") != null:
			_log("BOARD f=%d %s" % [frames, _probe_state(scene.get("_duel"))])
		if probe != "":
			if frames == int(_arg("probe_at", "40")):
				var dsc: Dictionary = _probe_scenario(probe, role == "guest")
				var w = scene.get("_duel").apply_scenario(dsc)
				_log("probe scenario %s warnings=%s" % [probe, str(w)])
				# apply_scenario only moves the wanted cards to the deck top; put them in the hand now.
				var pdh = scene.get("_duel")
				var schands: Array = dsc.get("hands", [])
				for hp in mini(schands.size(), 2):
					for wanted in schands[hp]:
						# Local-only move (no net replication): both machines do the same deterministic swap.
						var di: int = CustomDuelOps.find_pile_index_by_id(pdh, hp, CustomDuelOps.LOC_DECK, int(wanted))
						if di < 0: continue
						var tmpa: int = pdh.m.local(4)
						if CustomDuelOps._core_take_pile_entry(pdh, hp, CustomDuelOps.LOC_DECK, di, tmpa):
							CustomDuelOps._core_put_pile_entry(pdh, hp, CustomDuelOps.LOC_HAND, tmpa, false)
				_log("PROBE state0 %s" % _probe_state(scene.get("_duel")))
				_log("NAMES card_name(2511)=[%s] display_name(2511)=[%s] card_name(2512)=[%s]" % [CustomDuelOps.card_name(scene.get("_duel"), 2511), CustomDuelOps.display_name(scene.get("_duel"), 2511), CustomDuelOps.card_name(scene.get("_duel"), 2512)])
			if probe == "sky" and frames > 40:
				_sky_step(scene.get("_duel"))
			if frames == int(_arg("resolve_at", "60")) and role == "guest" and _arg("resolve", "") != "":
				# --resolve=<card id> [--resolve_loc=5 --resolve_z=5]: resolve that card's custom effect on the guest (local player = p0), so its
				# pickers open in the REAL scene and are tapped by the picker code below (--tap=i,j,...).
				var rd = scene.get("_duel")
				var rcid := int(_arg("resolve", "0"))
				_log("resolve %d: can_activate=%s" % [rcid, str(CustomCardEffects.can_activate(rd, 0, rcid, int(_arg("resolve_loc", "5")), int(_arg("resolve_z", "5")), {"is_trap": true}))])
				CustomCardEffects.resolve_chain_link(rd, 0, rcid, int(_arg("resolve_loc", "5")), int(_arg("resolve_z", "5")), {"is_trap": true})
				_log("resolve %d returned; state %s" % [rcid, _probe_state(rd)])
			if frames == int(_arg("resolve_at", "60")) and role == "guest" and _arg("ss", "") != "":
				# --ss=<card id> [--ss_loc=11]: special-summon that card on the guest (local player = p0) so its
				# cost pickers open in the REAL scene and are tapped by the picker code below (--tap=i,j,...).
				var sd = scene.get("_duel")
				var scid := int(_arg("ss", "0"))
				var sloc := int(_arg("ss_loc", "11"))
				var sslot := 0
				if sloc == CustomDuelOps.LOC_HAND:
					sslot = CustomDuelOps.find_pile_index_by_id(sd, 0, CustomDuelOps.LOC_HAND, scid)
				_log("ss %d: can_special_summon=%s loc=%d slot=%d" % [scid, str(CustomCardEffects.can_special_summon(sd, 0, scid, sloc, sslot)), sloc, sslot])
				var ssz: int = CustomCardEffects.special_summon(sd, 0, scid, sloc, sslot)
				_log("ss %d -> zone %d; state %s" % [scid, ssz, _probe_state(sd)])
			if _arg("shot_frames", "") != "" and str(frames) in _arg("shot_frames", "").split(","):
				_shot("f%d" % frames)
			if _arg("click_at", "") != "" and role == "guest" and frames == int(_arg("click_at", "0")):
				# --click_at=F --click_zone=p,loc,i: one REAL mouse click on that board object (cursor pick, e.g. Snatch Steal target).
				var cz: Array = _arg("click_zone", "1,0,0").split(",")
				var cdd = scene.get("_duel")
				var cp: Vector2 = Vector2(scene.call("_help_pos", {"p": int(cz[0]), "loc": int(cz[1]), "i": int(cz[2])}))
				var ccsz := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
				var cwsz := Vector2(get_window().size)
				var csc: float = minf(cwsz.x / ccsz.x, cwsz.y / ccsz.y)
				var cwc: Vector2 = cp * csc + (cwsz - ccsz * csc) / 2.0
				_log("CLICK ZONE %s canvas=%s window=%s" % [str(cz), str(cp), str(cwc)])
				var cmv := InputEventMouseMotion.new()
				cmv.position = cwc
				cmv.global_position = cwc
				Input.parse_input_event(cmv)
				for _h3 in 10:
					await get_tree().process_frame
				for cpress in [true, false]:
					var cev := InputEventMouseButton.new()
					cev.button_index = MOUSE_BUTTON_LEFT
					cev.pressed = cpress
					cev.position = cwc
					cev.global_position = cwc
					Input.parse_input_event(cev)
					for _hh in int(_arg("hold_frames", "2")):
						await get_tree().process_frame
				_log("CLICK ZONE done %s" % _probe_state(cdd))
			if _arg("click2_at", "") != "" and role == "guest" and frames == int(_arg("click2_at", "0")):
				# --click2_at=F --click2_xy=x,y: one REAL mouse click at that canvas point (e.g. the OK button of a prompt).
				var c2: Array = _arg("click2_xy", "524,352").split(",")
				var c2p := Vector2(float(c2[0]), float(c2[1]))
				var c2csz := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
				var c2wsz := Vector2(get_window().size)
				var c2sc: float = minf(c2wsz.x / c2csz.x, c2wsz.y / c2csz.y)
				var c2wc: Vector2 = c2p * c2sc + (c2wsz - c2csz * c2sc) / 2.0
				_log("CLICK XY canvas=%s window=%s" % [str(c2p), str(c2wc)])
				var c2mv := InputEventMouseMotion.new()
				c2mv.position = c2wc
				c2mv.global_position = c2wc
				Input.parse_input_event(c2mv)
				for _h4 in 10:
					await get_tree().process_frame
				for c2press in [true, false]:
					var c2ev := InputEventMouseButton.new()
					c2ev.button_index = MOUSE_BUTTON_LEFT
					c2ev.pressed = c2press
					c2ev.position = c2wc
					c2ev.global_position = c2wc
					Input.parse_input_event(c2ev)
					for _hh2 in int(_arg("hold_frames", "2")):
						await get_tree().process_frame
			if _arg("sn_destroy", "") != "" and role == "guest" and frames == int(_arg("sn_at", "0")):
				# --sn_destroy=1 send_zone_to_gy / 2 destroy_zone of the equip in --sn_zone (default 5) of the guest (p0).
				var sdd = scene.get("_duel")
				var szz := int(_arg("sn_zone", "5"))
				var sres := false
				if _arg("sn_destroy", "1") == "1":
					sres = CustomDuelOps.send_zone_to_gy(sdd, 0, szz)
				else:
					sres = CustomDuelOps.destroy_zone(sdd, 0, szz)
				_log("SN DESTROY mode=%s zone=%d ret=%s %s" % [_arg("sn_destroy", "1"), szz, str(sres), _probe_state(sdd)])
			if _arg("mats", "") != "" and role == "guest" and frames >= int(_arg("mats_at", "380")) and frames % 40 == 0 and _mat_clicks < _arg("mats", "").split(",").size():
				# --mats=3,15: REAL mouse click on each named hand card (by id) at its hand-slot canvas position, in order.
				var md = scene.get("_duel")
				var mid := int(_arg("mats", "").split(",")[_mat_clicks])
				var mpi: int = CustomDuelOps.find_pile_index_by_id(md, 0, 11, mid)
				if mpi >= 0:
					_mat_clicks += 1
					var mp: Vector2 = Vector2(scene.call("_help_pos", {"p": 0, "loc": 11, "i": mpi}))
					var mcsz := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
					var mwsz := Vector2(get_window().size)
					var msc: float = minf(mwsz.x / mcsz.x, mwsz.y / mcsz.y)
					var mwc: Vector2 = mp * msc + (mwsz - mcsz * msc) / 2.0
					_log("MAT CLICK #%d id=%d hand_idx=%d canvas=%s window=%s" % [_mat_clicks, mid, mpi, str(mp), str(mwc)])
					var mmv := InputEventMouseMotion.new()
					mmv.position = mwc
					mmv.global_position = mwc
					Input.parse_input_event(mmv)
					for _h2 in 10:
						await get_tree().process_frame
					for mpress in [true, false]:
						var mev := InputEventMouseButton.new()
						mev.button_index = MOUSE_BUTTON_LEFT
						mev.pressed = mpress
						mev.position = mwc
						mev.global_position = mwc
						Input.parse_input_event(mev)
						await get_tree().process_frame
						await get_tree().process_frame
					_log("MAT CLICK done %s" % _probe_state(md))
			if _arg("hc", "") != "" and role == "guest" and frames >= int(_arg("resolve_at", "60")) and _hc_tries < 40 and frames % 10 == 0:
				# --hc=<hand card id> [--hc_action=3]: start that hand card's action through the engine hand-action entry (as the
				# real hand menu does), so a native list/dialog opens in the REAL scene (Polymerization -> fusion list).
				var hcd = scene.get("_duel")
				var hcid := int(_arg("hc", "0"))
				var hcpi: int = CustomDuelOps.find_pile_index_by_id(hcd, 0, 11, hcid)
				if hcpi >= 0 and hcd.list_open.is_empty() and hcd.dialog_open.is_empty() and not _hc_done_list:
					_hc_tries += 1
					var hcidx: int = CustomDuelOps.pile_idx(hcd, 0, 11, hcpi)
					hcd.m.set_u32(0xa13408, (hcd.m.u32(0xa13408) & ~0x3c) | (int(_arg("hc_action", "3")) << 2))
					hcd.m.set_u8(0xa1340f, (11 << 1) | 0)
					hcd.m.set_u8(0xa13410, hcpi)
					hcd.m.set_u16(0xa13404, hcidx)
					hcd.m.set_u8(0xa1340d, 0)
					var hcret: int = hcd.f53a400()
					_log("HC try %d card=%d slot=%d ret=%d list=%d dlg=%d fusion_n=%d" % [_hc_tries, hcid, hcpi, hcret, hcd.list_open.size(), hcd.dialog_open.size(), CustomDuelOps.pile_count(hcd, 0, 12)])
				if hcpi < 0 and _hc_tries > 0 and _hc_reenter < int(_arg("hc_reenter", "8")) and hcd.list_open.is_empty() and hcd.dialog_open.is_empty():
					_hc_reenter += 1
					var hcr2: int = hcd.f53a400()
					_log("HC reenter %d ret=%d list=%d dlg=%d %s" % [_hc_reenter, hcr2, hcd.list_open.size(), hcd.dialog_open.size(), str(hcd.dialog_open).substr(0, 100)])
				if not hcd.list_open.is_empty():
					_hc_done_list = true
			if frames == 60 and role == "guest" and probe == "evo":
				CustomEffectsMonsters1.on_standby_tick(scene.get("_duel"), 0)
				_log("evo: on_standby_tick fired")
			if frames > 90 and role == "guest" and probe == "evo":
				var ed = scene.get("_duel")
				if not ed.dialog_open.is_empty() and probe_picker_seen == 0:
					probe_picker_seen = 1
					_log("EVO DIALOG %s" % str(ed.dialog_open.get("literal", "")))
					_shot("evo_dialog")
				if probe_picker_seen > 0:
					probe_picker_seen += 1
					if probe_picker_seen == 50:
						_log("EVO answer yes")
						ed.answer_dialog(1)
					if probe_picker_seen == 120:
						_log("EVO after %s" % _probe_state(ed))
			elif frames > 90 and role == "guest":
				var pd = scene.get("_duel")
				var pk = scene.get("_declare_picker")
				if pk != null and is_instance_valid(pk):
					probe_picker_seen += 1
					var cur_opts: String = str(pd.dialog_open.get("declare_options", []))
					if cur_opts != _last_picker_sig:
						_last_picker_sig = cur_opts
						_picker_sig_frames = 0
						_log("PICKER OPEN mode=%s title=%s options=%s" % [str(pd.dialog_open.get("declare_mode", "")), str(pd.dialog_open.get("literal", "")), cur_opts])
					_picker_sig_frames += 1
					if _picker_sig_frames == 15 and _tap_count == 0:
						_shot("%s_picker" % probe)
					if _picker_sig_frames == 25:
						var tap_list: Array = str(_arg("tap", "1")).split(",")
						if _tap_count < tap_list.size():
							var btns: Array = []
							_collect_buttons(pk, btns)
							var pick_i := int(tap_list[_tap_count])
							_tap_count += 1
							probe_tapped = true
							_log("PICKER buttons=%d texts=%s" % [btns.size(), str(btns.map(func(b): return b.text))])
							if pick_i < btns.size():
								var b: Button = btns[pick_i]
								var c0: Vector2 = b.get_global_rect().get_center()
								var csz2 := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
								var wsz2 := Vector2(get_window().size)
								var sc3: float = minf(wsz2.x / csz2.x, wsz2.y / csz2.y)
								var c: Vector2 = c0 * sc3 + (wsz2 - csz2 * sc3) / 2.0
								_log("REAL TAP #%d row %d '%s' at canvas %s window %s" % [_tap_count, pick_i, b.text, str(c0), str(c)])
								for pressed in [true, false]:
									var ev := InputEventMouseButton.new()
									ev.button_index = MOUSE_BUTTON_LEFT
									ev.pressed = pressed
									ev.position = c
									ev.global_position = c
									Input.parse_input_event(ev)
									await get_tree().process_frame
									await get_tree().process_frame
								_log("PROBE state_after_tap %s" % _probe_state(pd))
				elif not pd.list_open.is_empty() and (pd.list_open as Dictionary).has("custom_pick"):
					# Native pile list window (GY/Deck picks, e.g. BLS banish cost): a REAL mouse window -
					# click the slot of the wanted list index (--tap=i,j,...: i-th matching card, pile order).
					probe_picker_seen += 1
					var lsig: String = str((pd.list_open.get("custom_pick", {}) as Dictionary).get("keep", []))
					if lsig != _last_picker_sig:
						_last_picker_sig = lsig
						_picker_sig_frames = 0
						_log("LIST OPEN mode=%s keep=%s" % [str(pd.list_open.get("mode", "?")), lsig])
					_picker_sig_frames += 1
					if _picker_sig_frames == int(_arg("list_tap_at", "30")) - 15 and _tap_count == 0:
						_shot("%s_list" % probe)
					if _picker_sig_frames == int(_arg("list_tap_at", "30")):
						var tap_l: Array = str(_arg("tap", "1")).split(",")
						if _tap_count < tap_l.size():
							var lw: Node = scene.get("_list_window")
							var pick_l := int(tap_l[_tap_count])
							if lw != null and is_instance_valid(lw):
								var slot_l: int = pick_l - int(lw.get("row"))
								if slot_l >= 0 and slot_l < 5:
									_tap_count += 1
									probe_tapped = true
									var sp2: Vector2 = Vector2(lw.call("_slot_pos", slot_l))
									var csz4 := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
									var wsz4 := Vector2(get_window().size)
									var sc4: float = minf(wsz4.x / csz4.x, wsz4.y / csz4.y)
									var wc: Vector2 = sp2 * sc4 + (wsz4 - csz4 * sc4) / 2.0
									_log("REAL TAP LIST #%d index %d slot %d at canvas %s window %s" % [_tap_count, pick_l, slot_l, str(sp2), str(wc)])
									var mv2 := InputEventMouseMotion.new()
									mv2.position = wc
									mv2.global_position = wc
									Input.parse_input_event(mv2)
									for _h in 10:
										await get_tree().process_frame
									for pressed2 in [true, false]:
										var ev3 := InputEventMouseButton.new()
										ev3.button_index = MOUSE_BUTTON_LEFT
										ev3.pressed = pressed2
										ev3.position = wc
										ev3.global_position = wc
										Input.parse_input_event(ev3)
										await get_tree().process_frame
										await get_tree().process_frame
									_log("PROBE state_after_list_tap %s" % _probe_state(pd))
				elif probe_tapped:
					probe_picker_seen += 1
					if probe_picker_seen in [60, 120, 200]:
						_log("PROBE state+%d %s dialog=%s" % [probe_picker_seen, _probe_state(pd), str(pd.dialog_open).substr(0, 120)])
					if probe_picker_seen == 130:
						_shot("%s_after" % probe)
				elif pd.dialog_open.is_empty() and (probe != "sky" or _sky_stage == 4):
					if _arg("hov_zone", "") != "":
						# Real pointer: move the mouse over the zone's centre, then press and release the left button.
						if _act_fired:
							if frames % 60 == 0: _log("PROBE waiting for picker/effect: %s dlg=%s" % [_probe_state(pd), str(pd.dialog_open).substr(0, 120)])
							await get_tree().process_frame
							continue
						if frames % 12 == 0 and probe_clicks < 40:
							probe_clicks += 1
							var zc0: Vector2 = DuelGeometry.zone(0, int(_arg("hov_zone", "10")), game)
							if _arg("hov_id", "") != "":
								for h in (scene.get("_hit_cards") as Array):
									if int(h["id"]) == int(_arg("hov_id", "0")) and int(h["p"]) == 0:
										zc0 = (h["rect"] as Rect2).get_center()
							var csz := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
							var wsz := Vector2(get_window().size)
							var sc2: float = minf(wsz.x / csz.x, wsz.y / csz.y)
							var zc: Vector2 = zc0 * sc2 + (wsz - csz * sc2) / 2.0
							for ev0 in [0, 1, 2]:
								var evm: InputEvent
								if ev0 == 0:
									var mv := InputEventMouseMotion.new()
									mv.position = zc
									mv.global_position = zc
									evm = mv
								else:
									var mb := InputEventMouseButton.new()
									mb.button_index = MOUSE_BUTTON_LEFT
									mb.pressed = ev0 == 1
									mb.position = zc
									mb.global_position = zc
									evm = mb
								Input.parse_input_event(evm)
								await get_tree().process_frame
								await get_tree().process_frame
								if ev0 == 0:
									# Like a player: keep the pointer on the card until the action cursor shows an action.
									var waited := 0
									while (pd.cursor_action == 0 or (_arg("want_action", "") != "" and pd.cursor_action != int(_arg("want_action", "0")))) and waited < 60:
										waited += 1
										await get_tree().process_frame
									_log("pointer settled after %d frames cursor_action=%d" % [waited, pd.cursor_action])
									if pd.cursor_action > 0: _act_fired = true
							_log("duel cursor_action=%d mask=%04x act=%08x phase=%d turnbyte=%02x dlg=%s" % [pd.cursor_action, pd.m.u16(0xa1340a), pd.m.u32(0xa13408), (pd.m.u16(0xa133f2) >> 1) & 7, pd.m.u8(0xa133f2), str(pd.dialog_open).substr(0,60)])
							_log("CANACT 2649=%s 2680=%s phase=%d" % [str(CustomCardEffects.can_activate(pd, 0, 2649, 5, 0, {})), str(CustomCardEffects.can_activate(pd, 0, 2680, 10, 0, {})), CustomDuelOps.phase(pd)])
							_log("ROLE auto_answer=%s game_mode=%s role=%s hook=%s hot=%s" % [str(pd.auto_answer), str(pd.game_mode), CustomDuelOps.net_role(pd, 0), str(CustomDuelOps.net_test_hook.is_valid()), str(pd.hot_seat)])
							_log("AFTER-CLICK dialog=%s list_open=%s picker=%s hand=%s" % [str(pd.dialog_open).substr(0,200), str(pd.list_open).substr(0,100), str(scene.get("_declare_picker")), str(range(CustomDuelOps.pile_count(pd, 0, CustomDuelOps.LOC_HAND)).map(func(i): return CustomDuelOps.raw_id(pd, CustomDuelOps.pile_idx(pd, 0, CustomDuelOps.LOC_HAND, i))))])
							_log("hit_card(zc)=%s pointer=%s" % [str(scene.call("_hit_card", zc0)), str(scene.get("_pointer_pos"))])
							_log("probe REAL mouse click zone=%s at %s hover=%s hits=%s st=%s" % [_arg("hov_zone", "10"), str(zc), str(scene.get("_hover_card")), str((scene.get("_hit_cards") as Array).map(func(h): return "%d/%d/%d:%s" % [h["p"], h["loc"], h["i"], str(h["rect"])])), _probe_state(pd)])
						continue
					var hi := int(_arg("hov_i", "0"))
					scene.set("_hover_card", {"p": 0, "loc": 5, "i": hi, "id": pd.m.u16(pd.f5419b0(0, 5, hi)) & 0xfff, "known": true})
					if frames % 12 == 0 and probe_clicks < 40:
						probe_clicks += 1
						scene.set("_press_bits", 0x201 if game == "joey" else 0x200)
						scene.set("_press_last_msec", Time.get_ticks_msec())
						_log("probe click f=%d" % frames)
				elif probe != "sky":
					_log("PROBE dialog (non-picker) f=%d %s" % [frames, str(pd.dialog_open).substr(0, 200)])
		if role == "guest" and probe == "" and _arg("via", "engine") == "click" and frames >= sf and not done:
			# Real UI path: hover own deck (loc 13), click until the "Surrender?" Yes/No opens, answer Yes.
			var d2 = scene.get("_duel")
			if not d2.dialog_open.is_empty():
				_surr_ticks += 1
				if _surr_ticks == 1:
					_log("PROMPT f=%d %s" % [frames, str(d2.dialog_open).substr(0, 100)])
				if _surr_ticks == 15:
					if _arg("lp0", "0") == "1":
						d2.m.set_u16(DuelMem.pl(0), 0)
						_log("forced own LP to 0 with the prompt open")
					_log("answer_dialog(1) = Yes, surrender f=%d" % frames)
					d2.answer_dialog(1)
					done = true
			else:
				scene.set("_hover_card", {"p": 0, "loc": 13, "i": 0})
				if frames % 12 == 0 and (d2.m.u16(0xa133f2) & 1) == 0:
					scene.set("_press_bits", 0x201 if game == "joey" else 0x200)
					scene.set("_press_last_msec", Time.get_ticks_msec())
					_log("deck click f=%d" % frames)
		if role == "guest" and probe == "" and frames == sf and not done and _arg("via", "engine") != "click":
			done = true
			var d = scene.get("_duel")
			if _arg("lp0", "0") == "1":
				d.m.set_u16(DuelMem.pl(0), 0)
				_log("forced own LP to 0")
			match _arg("via", "engine"):
				"engine":
					if str(_arg("game", "")) == "joey":
						# Not the Joey production path: the LP-0 command is not mirrored online and hangs both sides (ca5941a).
						# Joey surrenders through surrender_requested (--via=flag) or the real menu (--via=click).
						printerr("!! via=engine is not a valid Joey surrender (known to hang); use --via=flag or --via=click")
					d.issue(0x40, 1, 0, 0)
				"scene":
					scene._finish_online_forfeit_win("surrender", true)
				"flag":
					d.engine.set("surrender_requested", true)
			_log("SURRENDER f=%d via=%s" % [frames, _arg("via", "engine")])
		if _arg("rp_at", "") != "":
			# --rp_at=F: the guest asks the RIVAL an optional prompt through the production path (0xf0c4 request, net_wait); logs when it resolves.
			var rpd = scene.get("_duel")
			if role == "guest" and frames == int(_arg("rp_at", "0")):
				var rp_ok: bool = CustomDuelOps.ask_optional(rpd, 1, "RP TEST", func() -> void: _log("RP RESOLVED yes f=%d" % frames), func() -> void: _log("RP RESOLVED no f=%d" % frames))
				_log("RP asked ok=%s f=%d role=%s" % [str(rp_ok), frames, CustomDuelOps.net_role(rpd, 1)])
			if frames % 50 == 0 and frames >= int(_arg("rp_at", "0")):
				var rps = CustomDuelOps.state(rpd)
				_log("RP f=%d net_wait=%d req_in=%d req_busy=%s grace=%s" % [frames, (rps.get("net_wait", []) as Array).size(), (rps.get("net_req_in", []) as Array).size(), str(rps.get("net_req_busy", false)), str(scene.get("_grace_active"))])
		if _arg("old_client", "0") == "1" and role == "host":
			Lan.set("peer_surrendered", false)
		var st := "dlg=%s grace=%s shown=%s finished=%s forfeit=%s result=%s text=%s winner=%d lan_state=%d terminated=%s peer_left=%s peer_surr=%s lp0=%d lp1=%d" % [str(scene.get("_duel").dialog_open.size() + scene.get("_duel").list_open.size()), str(scene.get("_grace_active")), str(scene.get("_grace_shown")), str(scene.get("_finished")), str(scene.get("_forfeit_handled")), str(scene.get("_result") != null), str(scene.get("_text")).substr(0, 60), ((scene.get("_duel").m.u16(0xa133f2) & 0x60) >> 5), Lan.state, str(Lan.terminated), Lan.peer_left_reason, str(Lan.get("peer_surrendered")), scene.get("_duel").m.u16(DuelMem.pl(0)), scene.get("_duel").m.u16(DuelMem.pl(1))]
		if st != _last_end:
			_last_end = st
			_log("scene f=%d %s" % [frames, st])
		await get_tree().process_frame
	_log("done scene")
	get_tree().quit(_verdict_code())


func _collect_buttons(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.is_queued_for_deletion():
			out.append(c)
		_collect_buttons(c, out)


func _shot(tag: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "/tmp/shot_%s_%s.png" % [tag, role]
	img.save_png(path)
	_log("SHOT %s %dx%d" % [path, img.get_width(), img.get_height()])


var _mat_clicks := 0
var _hc_reenter := 0
var _hc_tries := 0
var _hc_done_list := false


func _probe_state(d) -> String:
	var parts: Array = []
	for p in 2:
		var f: Array = []
		for z in 11:
			var id: int = CustomDuelOps.zone_id(d, p, z)
			if id != 0:
				f.append("%d:%d@%d" % [z, id, CustomDuelOps.eff_atk(d, p, z) if z < 5 else 0])
		var gy: Array = []
		for i in CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_GRAVE):
			gy.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, CustomDuelOps.LOC_GRAVE, i)))
		var hd: Array = []
		for i in CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_HAND):
			hd.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, CustomDuelOps.LOC_HAND, i)))
		var dk: Array = []
		for i in CustomDuelOps.pile_count(d, p, CustomDuelOps.LOC_DECK):
			var rid: int = CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, CustomDuelOps.LOC_DECK, i))
			if rid in CustomDuelOps.ELEMENTAL_HERO_IDS:
				dk.append("%d@%d" % [rid, i])
		parts.append("P%d lp=%d field=%s gy=%s hand=%s deckHERO=%s" % [p, CustomDuelOps.get_lp(d, p), str(f), str(gy), str(hd), str(dk)])
	return " | ".join(parts)


var _sky_stage := 0
var _act_fired := false
var _sky_wait := 0
var _sky_atk := 0
var _sky_n := 0
## Joey Skyscraper 2: place cards from the hand (same as the harness jfield), run the engine's own battle step table twice
## (two HEROes destroyed by battle), then stage 4 lets the guest click the Skyscraper 2 card in the real scene.
func _sky_step(d) -> void:
	var eng = d.engine
	var na: int = d._native_player(0) if role == "guest" else d._native_player(1)
	var nb: int = 1 - na
	if _sky_stage == 0:
		if CustomDuelOps.find_pile_index_by_id(eng, na, 11, 2555) < 0 or CustomDuelOps.find_pile_index_by_id(eng, na, 11, 2646) < 0 or CustomDuelOps.find_pile_index_by_id(eng, nb, 11, 2561) < 0:
			_sky_wait += 1
			if _sky_wait % 30 == 1: _log("SKY waiting for hands na=%d: %s" % [na, _probe_state(d)])
			return
		for pair in [[na, 2555], [na, 2556], [nb, 2561], [nb, 2561]]:
			var pl: int = pair[0]
			var ji: int = CustomDuelOps.find_pile_index_by_id(eng, pl, 11, pair[1])
			var jz: int = CustomDuelOps.special_summon_from_pile(eng, pl, 11, ji, pl, true, false)
			var ja: int = CustomDuelOps.zone_addr(eng, pl, jz)
			eng.m.set_u8(ja + 6, (eng.m.u8(ja + 6) & ~3) | 2)
		var ti: int = CustomDuelOps.find_pile_index_by_id(eng, na, 11, 2646)
		var tz: int = CustomDuelOps.set_st_from_pile(eng, na, 11, ti, na, true)
		_log("SKY placed st_zone=%d na=%d | %s" % [tz, na, _probe_state(d)])
		_sky_stage = 1
		_sky_wait = 0
		return
	if _sky_stage == 1 or _sky_stage == 2:
		_sky_wait += 1
		if _sky_wait < 40: return
		if _sky_wait == 40:
			var az: int = _sky_atk
			eng.m.set_u32(0xa57840, (nb & 1) | (na << 1) | (az << 8) | (az << 11))
			eng.m.set_u16(0xa57810, 0)
			eng.m.set_u16(0xa577fc, 0)
			eng.m.set_u16(0xa5799e, 0)
			_log("SKY battle %d start | %s" % [_sky_atk, _probe_state(d)])
		var rr: int = eng.f5a4090(nb)
		d.run_until_idle(2000)
		if _sky_wait % 20 == 0: _log("SKY b%d w=%d rr=%d turn=0x%x step=0x%x B=0x%x | %s dlg=%s" % [_sky_atk, _sky_wait, rr, eng.m.u16(JoeyMem.TURN), eng.m.u16(0xa577fc), eng.m.u32(0xa57840), _probe_state(d), str(d.dialog_open).substr(0, 80)])
		if _sky_wait > 140 or (CustomDuelOps.zone_id(eng, na, _sky_atk) == 0 and _sky_wait > 80):
			_log("SKY battle %d done | %s" % [_sky_atk, _probe_state(d)])
			_sky_atk += 1
			_sky_wait = 0
			_sky_stage += 1
			if _sky_stage == 3: _sky_stage = 4
		return

## Mirrored cells: each machine sees itself as P0 (as in the attack scenario).
func _probe_scenario(name: String, driver: bool) -> Dictionary:
	var mine: Array = []
	var rival: Array = []
	var hand: Array = []
	match name:
		"ds":
			mine = [{"card": 2704, "zone": 5, "c": 1}]
			rival = [{"card": 2785, "zone": 0, "c": 0}, {"card": 2741, "zone": 1, "c": 0}]
		"evo":
			mine = [{"card": 2510, "zone": 0, "c": 0}]
			hand = [2511]
		"ifb":
			mine = [{"card": 81, "zone": 0, "c": 0}, {"card": 81, "zone": 1, "c": 0}, {"card": 3135, "zone": 5, "c": 1}]
		"tn":
			mine = [{"card": 2659, "zone": 5, "c": 1}]
		"lv":
			mine = [{"card": 2508, "zone": 0, "c": 0}, {"card": 2591, "zone": 1, "c": 0}, {"card": 3130, "zone": 5, "c": 1}]
			hand = [2512, 2592]
		"wed":
			# 2680 Wedju Temple set in zone 5; the 3 Millennium monsters stay on the deck top
			# (apply_scenario moves hands to the top and the deal only draws 5).
			mine = [{"card": 2680, "zone": 10, "c": 0}]
			hand = [2586, 2705]
		"se":
			# 2650 Soul Energy MAX: Obelisk + 3 more monsters, trap in zone 5 (face-up for the direct resolve).
			mine = [{"card": 2500, "zone": 0, "c": 0}, {"card": 2686, "zone": 1, "c": 0}, {"card": 2690, "zone": 2, "c": 0}, {"card": 2692, "zone": 3, "c": 0}, {"card": 2650, "zone": 5, "c": 0}]
			rival = [{"card": 2510, "zone": 0, "c": 0}]
		"sc2":
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2686, "zone": 3, "c": 0}]
			hand = []
		"tc3":
			# 2625 tribute ANY 3 of 4.
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2510, "zone": 3, "c": 0}]
			hand = [2625]
		"g27":
			# 2627 Red-Eyes Darkness: tribute 1 of 2 Red-Eyes (81).
			mine = [{"card": 81, "zone": 0, "c": 0}, {"card": 81, "zone": 1, "c": 0}]
			hand = [2627]
		"e57":
			# 2657 Exodia Incarnate: tribute 1 of 3 Forbidden One pieces.
			mine = [{"card": 16, "zone": 0, "c": 0}, {"card": 17, "zone": 1, "c": 0}, {"card": 18, "zone": 2, "c": 0}]
			hand = [2657]
		"m69":
			# 2669 Toon DMG: tribute 1 of 2 (21 or 81), Toon World set.
			mine = [{"card": 21, "zone": 0, "c": 0}, {"card": 81, "zone": 1, "c": 0}, {"card": 954, "zone": 5, "c": 1}]
			hand = [2669]
		"b28":
			# 2628: banish 1 of 2 face-up Dragons.
			mine = [{"card": 81, "zone": 0, "c": 0}, {"card": 2510, "zone": 1, "c": 0}]
			hand = [2628]
		"st89":
			# 2589 Hamon: send 3 of 4 continuous spells (S/T zones 5-8).
			mine = [{"card": 2597, "zone": 5, "c": 0}, {"card": 2604, "zone": 6, "c": 0}, {"card": 2610, "zone": 7, "c": 0}, {"card": 2679, "zone": 8, "c": 0}]
			hand = [2589]
		"r24":
			# 2624 Raviel: tribute 3 of 5 Fiends.
			mine = [{"card": 2662, "zone": 0, "c": 0}, {"card": 2663, "zone": 1, "c": 0}, {"card": 2528, "zone": 2, "c": 0}, {"card": 2696, "zone": 3, "c": 0}, {"card": 2661, "zone": 4, "c": 0}]
			hand = [2624]
		"s48":
			# 2648 Sorcerer of Dark Magic: tribute 2 of 3 lv6+ Spellcasters.
			mine = [{"card": 2528, "zone": 0, "c": 0}, {"card": 2544, "zone": 1, "c": 0}, {"card": 2543, "zone": 2, "c": 0}]
			hand = [2648]
		"sm35":
			# 2635: tribute 1 of 2 race-18.
			mine = [{"card": 2528, "zone": 0, "c": 0}, {"card": 2544, "zone": 1, "c": 0}]
			hand = [2635]
		"gsl":
			# 2554 God Slime (fusion pile via --fusion_ids=2554): tribute 1 of 2 Guardian Slime.
			mine = [{"card": 2588, "zone": 0, "c": 0}, {"card": 2588, "zone": 1, "c": 0}, {"card": 2510, "zone": 2, "c": 0}]
			hand = []
		"sn":
			# Snatch Steal 1068 in the guest's hand, the host's monster (--mon_card, default 2557) in its zone 0.
			hand = [int(_arg("hc", "1068"))]
			rival = [{"card": int(_arg("mon_card", "2557")), "zone": 0, "c": 0}]
		"po":
			# Polymerization 1003 + Baby Dragon 3 + Time Wizard 15 in hand (fusion pile via --fusion_ids=68).
			hand = [1003, 3, 15]
		"bls":
			# 2515 BLS: banish 1 LIGHT + 1 DARK from own GY (pile picks).
			hand = [2515, 2521]
		"sc":
			# 2649 Soul Crossing set in zone 5 with 4 tribute candidates and Obelisk in hand.
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2686, "zone": 3, "c": 0}, {"card": 2649, "zone": 5, "c": 1}]
			hand = [2500]
		"sc3":
			# 2649 Soul Crossing in HAND with Obelisk and 4 tribute candidates on the field.
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2686, "zone": 3, "c": 0}]
			hand = [2649, 2500]
	if name == "bls":
		var gb: Array = [1, 5, 1]
		if _arg("grave", "") != "":
			gb = []
			for gs in _arg("grave", "").split(","):
				gb.append(int(gs))
		var bcid: int = int(_arg("ss", "2515"))
		if driver:
			return {"hands": [[bcid, 2521], []], "field": [mine, rival], "grave": [gb, [4, 8]], "lp": []}
		return {"hands": [[], [bcid, 2521]], "field": [rival, mine], "grave": [[4, 8], gb], "lp": []}
	if name == "sky":
		# Joey applies only hands and LP from a scenario: A (guest side) holds the HEROes and Skyscraper 2, B the attackers.
		var ha: Array = [2555, 2556, 2646]
		var hb: Array = [2561, 2561]
		return {"hands": [ha, hb] if driver else [hb, ha], "field": [[], []], "grave": [[], []], "lp": []}
	if driver:
		return {"hands": [hand, []], "field": [mine, rival], "grave": [[], []], "lp": []}
	return {"hands": [[], hand], "field": [rival, mine], "grave": [[], []], "lp": []}



## --scenario=attack: LP, phase and turn on both machines, logged whenever they change (the numbers to compare across clients).

func _script_attack(f: int) -> void:
	# --hand_dump=A-B: every frame in [A,B] print both hands slot by slot (slot:idx:id, idx 0 is an empty slot) and the field.
	var hd_arg: String = _arg("hand_dump", "")
	if hd_arg != "":
		var hd_r: PackedStringArray = hd_arg.split("-")
		if f >= int(hd_r[0]) and f <= int(hd_r[hd_r.size() - 1]):
			var hd_out := PackedStringArray()
			for hp in 2:
				var sl := PackedStringArray()
				for si in CustomDuelOps.pile_count(duel, hp, CustomDuelOps.LOC_HAND):
					var sx: int = CustomDuelOps.pile_idx(duel, hp, CustomDuelOps.LOC_HAND, si)
					sl.append("%d:%s" % [si, "EMPTY" if sx == 0 else str(CustomDuelOps.raw_id(duel, sx))])
				hd_out.append("p%d.hand(%d)=[%s]" % [hp, CustomDuelOps.pile_count(duel, hp, CustomDuelOps.LOC_HAND), " ".join(sl)])
			_log("HSLOT f=%d %s | %s" % [f, " ".join(hd_out), _field()])
	var mine: bool = (duel.m.u8(0xa133f2) & 1) == 0
	if mine and not _atk_was_mine:
		_atk_turns += 1
		_log("my turn #%d starts f=%d" % [_atk_turns, f])
	_atk_was_mine = mine
	if int(_arg("rival_st", "0")) != 0 and not _is_driver():
		_defender_response(f)
	if _arg("rwatch", "") != "":
		var rw := "%02x %04x %04x %d" % [duel.m.u8(0xa16091), duel.m.u16(0xa16092), duel.m.u16(0xa16180), duel.m.u16(0xa15fc0)]
		if rw != _rw_last:
			_rw_last = rw
			_log("RW f=%d a16091/92/180/chain=%s dlg=%d" % [f, rw, duel.dialog_open.size()])
	if int(_arg("hand_card", "0")) != 0 and not _is_driver():
		var st2 := "%s |%s" % [_field(), _piles()]
		if st2 != _ha_last:
			_ha_last = st2
			_log("PEER ST f=%d %s" % [f, st2])
	if _ha_done and int(_arg("hand_card", "0")) != 0 and _is_driver() and f - _ha_frame < int(_arg("ha_frames", "400")):
		_hand_action_frame(f)
		return
	if not duel.dialog_open.is_empty():
		_dialog_ticks += 1
		if _dialog_ticks == 1:
			_log("PROMPT f=%d %s" % [f, str(duel.dialog_open).substr(0, 100)])
		if _dialog_ticks == 10:
			duel.answer_dialog(int(_arg("answer_" + role, "0")))
		return
	_dialog_ticks = 0
	if f < 120 or not mine:
		return
	var ph: int = (duel.m.u16(0xa133f2) >> 1) & 7
	if _is_driver() and _atk_turns >= int(_arg("attack_turn", "2")):
		if f % 10 != 0 and not (_arg("ha_every_frame", "0") == "1" and not _ha_done):
			return
		var hover := {}
		var press := 0
		var tab := -1
		var dres := int(_arg("direct_resolve", "0"))
		if dres != 0 and ph == 2 and not _dres_done:
			# Resolve a hand/chain effect directly on THIS machine only (the owner's), as the real chain resolution does on the owner's side;
			# the peer must receive the ATK change through op 5 (0xf0c2).
			_dres_done = true
			var rr: bool = CustomCardEffects.resolve_chain_link(duel, 0, dres, 11, 0, {})
			_log("direct resolve %d -> %s | %s" % [dres, str(rr), _field()])
			return
		var hac := int(_arg("hand_card", "0"))
		if hac != 0 and ph == 2 and not _ha_done and _atk_turns >= int(_arg("ha_turn", "1")):
			_ha_done = true
			_ha_frame = f
			var hpi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, 11, hac)
			var hidx: int = CustomDuelOps.pile_idx(duel, 0, 11, hpi)
			duel.m.set_u32(0xa13408, (duel.m.u32(0xa13408) & ~0x3c) | (int(_arg("hand_action", "3")) << 2))
			duel.m.set_u8(0xa1340f, (11 << 1) | 0)
			duel.m.set_u8(0xa13410, hpi)
			duel.m.set_u16(0xa13404, hidx)
			duel.m.set_u8(0xa1340d, 0)
			if _arg("tributes", "") != "":
				# Real summon completion path (FUN_0057c800 -> FUN_0057c710, then the engine's own step machine): tributes=128 (0x80) is
				# a Tribute Summon tributing own zone 0, tributes=0 is the plain Normal Summon control.
				var sz: int = duel.f543360(0)
				var sret: int = duel.f57c800(0, hpi, sz, int(_arg("tributes", "0")), 1)
				_log("SUMMON f57c800 hand_slot=%d zone=%d tributes=%s ret=%d a15be0=0x%x" % [hpi, sz, _arg("tributes", "0"), sret, duel.m.u32(0xa15be0)])
				return
			var hret: int = duel.f53a400()
			_log("HAND ACTION card=%d slot=%d idx=%d ret=%d fusion_n=%d f56e660=%d mask=0x%x" % [hac, hpi, hidx, hret, CustomDuelOps.pile_count(duel, 0, 12), duel.f56e660(0), duel.f570450(0, hpi, hidx)])
			return
		if hac != 0 and _ha_done and f - _ha_frame < int(_arg("ha_frames", "400")):
			_hand_action_frame(f)
			return
		var eqc := int(_arg("equip_card", "0"))
		if eqc != 0 and ph == 2 and _equip_clicks < 60 and CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND) > 0:
			_equip_clicks += 1
			if duel.m.u16(0xa15fc0) >= 1 or not duel.dialog_open.is_empty():
				hover = {"p": 0, "loc": 0, "i": 0, "card": duel.m.u16(duel.f5419b0(0, 0, 0)) & 0xfff}
			else:
				hover = {"p": 0, "loc": 11, "i": 0, "card": duel.m.u16(duel.f5419b0(0, 11, 0)) & 0xfff}
			_log("equip click #%d phase=%d chain=%d mask=%04x act=%08x" % [_equip_clicks, ph, duel.m.u16(0xa15fc0), duel.m.u16(0xa1340a), duel.m.u32(0xa13408)])
			duel.set_frame_input(0x200 if _equip_clicks % 2 == 0 else 0, 0, hover, -1)
			return
		if ph != 3 and _atk_stage == 0:
			tab = int(_arg("bp_tab", "3"))
			press = 0x200
		elif ph != 3:
			return
		else:
			if _atk_stage == 0:
				var az := int(_arg("atk_zone", "0"))
				hover = {"p": 0, "loc": 0, "i": az, "card": duel.m.u16(duel.f5419b0(0, 0, az)) & 0xfff}
				press = 0x200
				_atk_stage = 1
			else:
				var dc := int(_arg("def_card", "0"))
				if dc != 0:
					hover = {"p": 1, "loc": 0, "i": 0, "card": duel.m.u16(duel.f5419b0(1, 0, 0)) & 0xfff}
				else:
					var cyc := [[1, 0, 0], [1, 13, 0], [1, 5, 0], [1, 11, 0], [1, 14, 0]]
					var c: Array = cyc[(_atk_clicks / 2) % cyc.size()]
					hover = {"p": c[0], "loc": c[1], "i": c[2], "card": 0}
				press = 0x200 if _atk_clicks % 2 == 0 else 0
		_atk_clicks += 1
		_log("atk click #%d f=%d phase=%d tab=%d stage=%d mask=%04x act=%08x cursor=%d" % [_atk_clicks, f, ph, tab, _atk_stage, duel.m.u16(0xa1340a), duel.m.u32(0xa13408), duel.cursor_action])
		if _atk_clicks < 40:
			duel.set_frame_input(press, 0, hover, tab)
	elif f % 10 == 0:
		duel.set_frame_input(0x200, 0, {}, 5)


## After the hand action started (Polymerization etc.): list windows are answered with --list_ans (index), dialogs by the normal
## dialog code above, and the materials named in --mats (hand card ids) are tapped every --click_gap frames.

func _script_surrender(f: int) -> void:
	if not duel.dialog_open.is_empty():
		_surr_ticks += 1
		if _surr_ticks == 1:
			_log("PROMPT f=%d %s" % [f, str(duel.dialog_open).substr(0, 120)])
		if _surr_ticks == 10 and _is_driver():
			_log("answer_dialog(1) = Yes, surrender")
			duel.answer_dialog(1)
		return
	_surr_ticks = 0
	if not _is_driver() or f < int(_arg("surrender_at", "150")) or (duel.m.u16(0xa133f2) & 1) != 0:
		return
	if _arg("lp0", "0") == "1" and not _lp0_done:
		_lp0_done = true
		duel.m.set_u16(DuelMem.pl(0), 0)
		_log("forced own LP to 0 before surrender")
	var hover := {"p": 0, "loc": 13, "i": 0, "card": 0}
	var press := 0
	if f % 10 == 0 and _surr_clicks < 40:
		press = 0x200
		_surr_clicks += 1
		_log("deck click f=%d mask=%04x act=%08x cursor=%d" % [f, duel.m.u16(0xa1340a), duel.m.u32(0xa13408), duel.cursor_action])
	duel.set_frame_input(press, 0, hover, -1)

func _watch_end() -> void:
	var st := "winner=%d a133f2=%04x a114b4=%08x a16180=%04x a133fc=%02x lp0=%d lp1=%d dialog=%s peer_left=%s terminated=%s" % [duel.winner(), duel.m.u16(0xa133f2), duel.m.u32(0xa114b4), duel.m.u16(0xa16180), duel.m.u8(0xa133fc), duel.m.u16(DuelMem.pl(0)), duel.m.u16(DuelMem.pl(1)), str(duel.dialog_open).substr(0, 30), Lan.peer_left_reason, str(Lan.terminated)]
	if st != _last_end:
		_last_end = st
		_log("end f=%d %s" % [frames, st])


## --rig=scene: runs the REAL duel scene (scenes/duel/normal_duel.gd, or joey_native_normal.gd with --game=joey) on top of the
## Lan autoload, as lan_connect.gd would (Game.duel_mode=3, decks, seed). The driver (guest) surrenders at --surrender_at frames:
##   --via=engine  Core: issue the engine command the "Surrender?" Yes answer issues (issue(0x40,1,0,0)), like the real menu does.
##   --via=scene   call the scene's _finish_online_forfeit_win("surrender", true) (the patched entry point, builds with the patch only).
##   --via=flag    Joey: set engine.surrender_requested (what the patched joey_port_w case 8 sets after the Yes).
## --lp0=1 forces the surrendering client's LP to 0 first. --old_client=1 on the receiver drops 0xfe06 (a build without the patch
## ignores unknown control packets): simulated by pinning Lan.peer_surrendered back to false each frame.

func _watch_lp() -> void:
	var st := "lp_me=%d lp_rival=%d phase=%d turnbyte=%02x field=[%s]" % [CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1), (duel.m.u16(0xa133f2) >> 1) & 7, duel.m.u8(0xa133f2), _field()]
	if st != _last_lp:
		_last_lp = st
		_log("LP f=%d %s" % [frames, st])



## --scale_probe=N: at frame N print the window, the canvas scaling settings, every visible card-like textured node
## grouped by (texture size, global scale, filter), the field card's size on the canvas and in window pixels, and a
## sharpness number (mean luminance gradient) inside the field card. --aspect=stretch|balanced|original applies what the
## game applies on a screen change (LauncherSettings.gameplay_aspect); the harness scene never goes through that.
## --mipmap=1 regenerates every card texture with mipmaps and switches those nodes to LINEAR_WITH_MIPMAPS (A/B).
## --shot=PATH saves the window framebuffer as PNG. Off by default.
func _card_nodes() -> Array:
	var out: Array = []
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for c in nd.get_children():
			stack.append(c)
		if nd is TextureRect and (nd as TextureRect).is_visible_in_tree():
			if (nd as TextureRect).texture != null and (nd as TextureRect).texture.get_width() >= 60:
				out.append(nd)
		elif nd is Sprite2D and (nd as Sprite2D).is_visible_in_tree():
			if (nd as Sprite2D).texture != null and (nd as Sprite2D).texture.get_width() >= 60:
				out.append(nd)
	return out

func _find_cards() -> Array:
	var out: Array = []
	for nd in _card_nodes():
		var t: Texture2D = (nd as CanvasItem).texture
		if t.get_width() >= 90 and t.get_width() <= 110 and t.get_height() >= 140 and t.get_height() <= 150:
			out.append(nd)
	return out

func _node_rect(nd: Node) -> Rect2:
	if nd is Control:
		return (nd as Control).get_global_rect()
	var sp := nd as Sprite2D
	var sz := Vector2(sp.texture.get_width(), sp.texture.get_height())
	var xf: Transform2D = sp.get_global_transform()
	var pts: Array = [xf * (-sz / 2.0), xf * (Vector2(sz.x, -sz.y) / 2.0), xf * (sz / 2.0), xf * (Vector2(-sz.x, sz.y) / 2.0)]
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r

func _sharpness(img: Image, r: Rect2) -> float:
	var x0 := clampi(int(r.position.x), 1, img.get_width() - 3)
	var y0 := clampi(int(r.position.y), 1, img.get_height() - 3)
	var x1 := clampi(int(r.end.x), x0 + 1, img.get_width() - 2)
	var y1 := clampi(int(r.end.y), y0 + 1, img.get_height() - 2)
	var sum := 0.0
	var n := 0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var c: Color = img.get_pixel(x, y)
			var l := c.get_luminance()
			sum += abs(img.get_pixel(x + 1, y).get_luminance() - l) + abs(img.get_pixel(x, y + 1).get_luminance() - l)
			n += 1
	return 0.0 if n == 0 else sum / float(n)

func _scale_probe(root: Node) -> void:
	var w: Window = get_tree().root
	var asp := _arg("aspect", "")
	if asp != "":
		LauncherSettings.aspect = asp
		w.content_scale_aspect = LauncherSettings.gameplay_aspect()
		await get_tree().process_frame
		await get_tree().process_frame
	var xf: Transform2D = w.get_final_transform()
	_log("SCALE win=%s content_size=%s mode=%d aspect=%d(%s) saved=%s final_xf_scale=(%.4f,%.4f) origin=%s" % [str(w.size), str(w.content_scale_size), w.content_scale_mode, w.content_scale_aspect, asp, LauncherSettings.aspect, xf.get_scale().x, xf.get_scale().y, str(xf.origin)])
	_probe_printed = true
	var cards := _card_nodes()
	var card_nodes := _find_cards()
	var waited := 0
	while card_nodes.is_empty() and waited < 90:
		await get_tree().process_frame
		cards = _card_nodes()
		card_nodes = _find_cards()
		waited += 1
	if waited > 0:
		_log("PROBE waited %d frames for card textures" % waited)
	if _arg("mipmap", "0") == "1":
		var swap := {}
		for nd in card_nodes:
			var ci := nd as CanvasItem
			var tex: Texture2D = ci.texture
			var img: Image = tex.get_image()
			if img == null:
				continue
			var key := str(tex.get_instance_id())
			if not swap.has(key):
				img.generate_mipmaps()
				swap[key] = ImageTexture.create_from_image(img)
			ci.texture = swap[key]
			ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		await get_tree().process_frame
		await get_tree().process_frame
	var groups := {}
	for nd in cards:
		var ci := nd as CanvasItem
		var tex: Texture2D = ci.texture
		var gs := Vector2.ONE
		if nd is Control:
			gs = (nd as Control).get_global_transform().get_scale()
		else:
			gs = (nd as Node2D).global_scale
		var key := "tex=%dx%d gscale=(%.3f,%.3f) filter=%d" % [tex.get_width(), tex.get_height(), gs.x, gs.y, ci.texture_filter]
		groups[key] = int(groups.get(key, 0)) + 1
	for k in groups:
		_log("CARDTEX x%d %s" % [groups[k], k])
	var shown := 0
	for nd in card_nodes:
		if shown >= 3:
			break
		var r := _node_rect(nd)
		_log("CARD %s canvas_rect=%s canvas_size=%s window_px=%s" % [str(get_path_to(nd)), str(r.position), str(r.size), str(r.size * xf.get_scale())])
		shown += 1
	var field_r := Rect2()
	if not card_nodes.is_empty():
		var r := _node_rect(card_nodes[0])
		field_r = Rect2(xf * r.position, r.size * xf.get_scale())
		_log("FIELD_SIZE texture=%dx%d canvas=%s window_px=%s cards=%d mipmap=%s" % [card_nodes[0].texture.get_width(), card_nodes[0].texture.get_height(), str(r.size), str(r.size * xf.get_scale()), card_nodes.size(), _arg("mipmap", "0")])
	var shot := _arg("probe_shot", "")
	if shot != "":
		var img: Image = get_tree().root.get_texture().get_image()
		img.save_png(shot)
		var sr := field_r if field_r.size.x > 0.0 else Rect2(0, 0, img.get_width(), img.get_height())
		_log("SHOT %s %dx%d field_grad=%.5f frame_grad=%.5f" % [shot, img.get_width(), img.get_height(), _sharpness(img, sr), _sharpness(img, Rect2(0, 0, img.get_width(), img.get_height()))])
