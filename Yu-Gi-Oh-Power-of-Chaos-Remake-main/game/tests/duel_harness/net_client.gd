extends Node
## Headless online client (dev tool). Two processes talk through a real relay (relay-server/server.js, local) with the
## real Lan autoload, then run a Core duel with Lan as the transport.
##   godot --headless --path game res://tests/duel_harness/net_client.tscn -- --role=host|guest --data=DIR \
##       --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt [--frames=600] [--game=yugi]
## Prints one line per packet (frame, direction, opcode, msec) so latency can be read from the log.

var duel: Duel
var role := ""
var frames := 0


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
	role = _arg("role", "host")
	var relay := _arg("relay", "ws://127.0.0.1:8099")
	var codefile := _arg("codefile", "/tmp/room.txt")
	var game := _arg("game", "yugi")
	var data := _arg("data")
	var max_frames := int(_arg("frames", "600"))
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
	if scen == "link":
		decks.clear()
		for _p in 2:
			var mc := PackedInt32Array()
			for i in 40:
				mc.append(2521 + (i % 2))
			mc.append(card)
			mc.append(trap)
			mc.append(trap)
			mc.append(dragon)
			mc.append(dragon)
			decks.append({"main": mc, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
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
	var tap := Tap.new()
	tap.owner_client = self
	duel.start_network(decks, 1 if role == "host" else 0, 1234, tap if _arg("trace", "0") == "1" else Lan)
	if scen == "link":
		# Each machine sees itself as P0. Host holds the targeting Trap (set), guest holds the Dragon and the response card (set).
		var mine: Array = []
		var rival: Array = []
		if _is_driver():
			mine = [{"card": trap, "zone": 5, "c": 1}] if _arg("mode", "hand") == "field" else []
			rival = [{"card": dragon, "zone": 1, "c": 0}, {"card": card, "zone": 5, "c": 1}]
		else:
			mine = [{"card": dragon, "zone": 1, "c": 0}, {"card": card, "zone": 5, "c": 1}]
			rival = []
		var w := duel.apply_scenario({"hands": [[trap] if _is_driver() and _arg("mode", "hand") == "hand" else ([dragon] if not _is_driver() else []), []], "field": [mine, rival], "grave": [[], []], "lp": []})
		_log("scenario warnings=%s" % str(w))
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
		var w2 := duel.apply_scenario({"hands": [hand_mine, []], "field": [mine2, rival2], "grave": [[], []], "lp": []})
		_log("attack scenario warnings=%s" % str(w2))
	_log("duel started")
	while frames < max_frames:
		Lan._poll()
		if scen == "link":
			_script_input(frames)
		elif scen == "surrender":
			_script_surrender(frames)
		elif scen == "attack":
			_script_attack(frames)
		var ok: bool = duel.frame()
		if scen == "link":
			duel.set_frame_input(0, 0, {}, -1)
			_watch()
		elif scen == "surrender":
			duel.set_frame_input(0, 0, {}, -1)
			_watch_end()
		elif scen == "attack":
			_watch_lp()
		frames += 1
		if frames % 100 == 0 or not ok:
			_log("frame %d ok=%s rx=%d rtt=%d %s" % [frames, str(ok), Lan.received_packets, Lan.rtt_msec, _brief()])
		await get_tree().process_frame
	_log("done: hand=%s field=%s" % [str(duel.m.u8(0xa133f2)), _field()])
	Lan.close()
	get_tree().quit(0)


func _brief() -> String:
	var m = duel.m
	return "turnbyte=%02x hand0=%d hand1=%d deck0=%d dialog=%s" % [m.u8(0xa133f2), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND), CustomDuelOps.pile_count(duel, 1, CustomDuelOps.LOC_HAND), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK), str(duel.dialog_open).substr(0, 40)]


var _last_watch := ""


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
	if f % 10 == 0 and _clicks < 30:
		press = 0x200
		_clicks += 1
	duel.set_frame_input(press, 0, hover, -1)
	if f % 30 == 0:
		var za: int = DuelMem.zone(0, 5)
		_log("probe zone5 +6=%02x +8f=%02x f551cb0=%s f551c40=%s" % [duel.m.u8(za + 6), duel.m.u8(za + 0x8f), str(duel.f551cb0(0, 5, 0)), str(duel.f551c40(0, duel.m.u16(za) & 0xfff, 5))])
	if press != 0:
		_log("click f=%d hover_card=%d mask=%04x cursor=%d" % [f, hover["card"], duel.m.u16(0xa1340a), duel.cursor_action])


var _dialog_ticks := 0
var _resp_ticks := 0
var _was_mine := false
var _my_turns := 0
var _clicks := 0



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
		return Lan.send(p)
	func receive() -> PackedByteArray:
		var p: PackedByteArray = Lan.receive()
		if p.size() >= 2:
			owner_client._log("RX f=%d op=0x%x size=%d" % [owner_client.frames, p.decode_u16(0), p.size()])
		return p
	func active() -> bool:
		return Lan.active()
	func players() -> int:
		return Lan.players()
	func close() -> void:
		Lan.close()


var _last_entry := ""
var _last_link := ""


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
				var tf := "[TRIB]" if z < 5 and bool(CustomDuelOps.zflags(duel, pl, z).get("tribute_summoned", false)) else ""
				out.append("p%dz%d=%d%s%s%s" % [pl, z, CustomDuelOps.zone_id(duel, pl, z), "" if CustomDuelOps.is_face_up(duel, pl, z) else "(fd)", ("@%d" % CustomDuelOps.eff_atk(duel, pl, z)) if z < 5 else "", tf])
	return " ".join(out)


func _hex(at: int) -> String:
	var h := PackedStringArray()
	for i in 0x14:
		h.append("%02x" % duel.m.u8(at + i))
	return " ".join(h)


## --scenario=surrender: the turn player (guest, see --driver) hovers its own deck (loc 13), clicks to get the "Surrender?" Yes/No,
## answers Yes. --lp0=1 first forces the surrendering client's own LP to 0 (the state in the reported hang). Both roles log the
## end state every time it changes (see _watch_end). --surrender_notice=0 drops the 0xfe06 packet on the surrendering side, so an
## old client (which does not know it) can be simulated on the receiving side with --ignore_fe06=1.
var _surr_ticks := 0
var _surr_clicks := 0
var _lp0_done := false
var _last_end := ""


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
func _run_scene(data: String, game: String, max_frames: int) -> void:
	Paths.data_dir = data
	Game.current_game = game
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
	var _picker_sig_frames := 0
	var _tap_count := 0
	var dsc_keep: Dictionary = {}
	var _joey_field_done := false
	while frames < max_frames:
		frames += 1
		if probe != "":
			if frames == 40:
				var dsc: Dictionary = _probe_scenario(probe, role == "guest")
				dsc_keep = dsc
				var w = scene.get("_duel").apply_scenario(dsc)
				_log("probe scenario %s warnings=%s" % [probe, str(w)])
				# The Joey scene loader applies hands and LP only: field/grave in a scenario are ignored, so a cell that
				# needs cards on the field cannot be proven in the Joey scene. Say so in one machine-readable line, and
				# refuse to run the probe when --strict_scenario=1 so a sweep cannot read a half-applied fixture as a result.
				if not w.is_empty():
					_log("SCENARIO_HAND_ONLY %s ignored=%s" % [probe, str(w)])
					if _arg("strict_scenario", "0") == "1":
						_log("CELL %s scenario -> FAIL (joey scene applies hand and LP only; --strict_scenario)" % probe)
						get_tree().quit(3)
						return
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
			if game == "joey" and not dsc_keep.is_empty() and frames > 40 and not _joey_field_done:
				# The adapter applies hands and LP only, so place the scenario field cards on the NATIVE engine with the
				# same calls the harness jfield/jst helpers use. Retry until the deal has put the cards in the hand/deck.
				var jd2 = scene.get("_duel")
				var jeng = jd2.get("engine")
				if jeng != null:
					var frows3: Array = dsc_keep.get("field", [])
					var placed := 0
					var wanted := 0
					for fp2 in mini(frows3.size(), 2):
						var np2: int = jd2._native_player(fp2)
						for row4 in (frows3[fp2] if frows3[fp2] is Array else []):
							if not (row4 is Dictionary):
								continue
							wanted += 1
							var cid4 := int(row4.get("card", 0))
							var zone4 := int(row4.get("zone", 0))
							var loc4 := 11
							var ji4: int = CustomDuelOps.find_pile_index_by_id(jeng, np2, 11, cid4)
							if ji4 < 0:
								loc4 = 12
								ji4 = CustomDuelOps.find_pile_index_by_id(jeng, np2, 12, cid4)
							if ji4 < 0:
								continue
							if zone4 < 5:
								CustomDuelOps.special_summon_from_pile(jeng, np2, loc4, ji4, np2, true, false)
							else:
								CustomDuelOps.set_st_from_pile(jeng, np2, loc4, ji4, np2, int(row4.get("c", 0)) == 0)
							placed += 1
					if wanted > 0 and placed >= wanted:
						_joey_field_done = true
						_log("JOEY_FIELD placed %d/%d | %s" % [placed, wanted, _probe_state(jd2)])
			if _arg("cell_at", "") != "" and frames == int(_arg("cell_at", "0")):
				_cell_check(scene.get("_duel"), "%s ss=%s" % [probe, _arg("ss", "")])
			if probe == "sky" and frames > 40:
				_sky_step(scene.get("_duel"))
			if frames == int(_arg("resolve_at", "60")) and role == "guest" and _arg("resolve", "") != "":
				# --resolve=<card id> [--resolve_loc=5 --resolve_z=5]: resolve that card's custom effect on the guest (local player = p0), so its
				# pickers open in the REAL scene and are tapped by the picker code below (--tap=i,j,...).
				var rd = scene.get("_duel")
				if game == "joey" and _arg("resolve_engine", "0") == "1":
					# Same reason as --ss_engine: the adapter m is a read-only copy, so a card resolved on it moves nothing.
					rd = rd.get("engine")
				var rcid := int(_arg("resolve", "0"))
				_log("resolve %d: can_activate=%s" % [rcid, str(CustomCardEffects.can_activate(rd, 0, rcid, int(_arg("resolve_loc", "5")), int(_arg("resolve_z", "5")), {"is_trap": true}))])
				CustomCardEffects.resolve_chain_link(rd, 0, rcid, int(_arg("resolve_loc", "5")), int(_arg("resolve_z", "5")), {"is_trap": true})
				_log("resolve %d returned; state %s" % [rcid, _probe_state(rd)])
			if frames == int(_arg("resolve_at", "60")) and role == "guest" and _arg("ss", "") != "":
				# Fixture timing guard. The duel applies a scenario's field cards a little after the hand forcing at
				# frame 40, so firing the effect too early summons into a zone the fixture then overwrites: the summon
				# happens, the state read afterwards shows the fixture cards instead, and the cell looks broken.
				var want_field: Array = []
				var frows: Array = dsc_keep.get("field", [])
				for row2 in (frows[0] if frows.size() > 0 and frows[0] is Array else []):
					if row2 is Dictionary:
						want_field.append(int(row2.get("card", 0)))
				var have_field: Array = []
				for z2 in 5:
					var id2: int = CustomDuelOps.zone_id(scene.get("_duel"), 0, z2)
					if id2 != 0:
						have_field.append(id2)
				if not want_field.is_empty() and have_field.is_empty():
					_log("FIXTURE_FIELD_PENDING mine=%s field=%s: fire later with --resolve_at" % [str(want_field), str(have_field)])

				# --ss=<card id> [--ss_loc=11]: special-summon that card on the guest (local player = p0) so its
				# cost pickers open in the REAL scene and are tapped by the picker code below (--tap=i,j,...).
				var sd = scene.get("_duel")
				var sp := 0
				if game == "joey" and _arg("ss_engine", "0") == "1":
					# Joey: run the effect on the NATIVE engine. The adapter's m is a read-only copy of the engine
					# memory (joey_presentation_adapter.gd header), so an effect resolved on the adapter moves
					# cards nowhere. The guest's native player index is local_native_player = int(is_host) = 0.
					sd = sd.get("engine")
					sp = int(_arg("ss_p", "0"))
				var scid := int(_arg("ss", "0"))
				var sloc := int(_arg("ss_loc", "11"))
				var sslot := 0
				if sloc == CustomDuelOps.LOC_HAND:
					sslot = CustomDuelOps.find_pile_index_by_id(sd, sp, CustomDuelOps.LOC_HAND, scid)
				_log("ss %d: can_special_summon=%s loc=%d slot=%d p=%d" % [scid, str(CustomCardEffects.can_special_summon(sd, sp, scid, sloc, sslot)), sloc, sslot, sp])
				var ssz: int = CustomCardEffects.special_summon(sd, sp, scid, sloc, sslot)
				_log("ss %d -> zone %d; state %s" % [scid, ssz, _probe_state(sd)])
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
				# Joey has no _declare_picker: its custom prompts land in dialog_open (2 native buttons) with the
				# option labels in "declare_options". Log it once per prompt so a run shows whether the player can
				# actually see and tap the choices.
				if game == "joey" and not str(pd.dialog_open.get("declare_options", [])).is_empty() and probe_picker_seen == 0:
					probe_picker_seen = 1
					_log("JOEY DIALOG buttons=%s title=%s options=%s" % [str(pd.dialog_open.get("buttons", 0)), str(pd.dialog_open.get("literal", "")), str(pd.dialog_open.get("declare_options", []))])
					_shot("%s_joey_dialog" % probe)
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
					if _picker_sig_frames == 15 and _tap_count == 0:
						_shot("%s_list" % probe)
					if _picker_sig_frames == 30:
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
					if probe_picker_seen == 60 and (_arg("expect_field", "") != "" or _arg("expect_gy", "") != ""):
						_cell_check(pd, "%s ss=%s" % [probe, _arg("ss", "")])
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
					d.issue(0x40, 1, 0, 0)
				"scene":
					scene._finish_online_forfeit_win("surrender", true)
				"flag":
					d.engine.set("surrender_requested", true)
			_log("SURRENDER f=%d via=%s" % [frames, _arg("via", "engine")])
		if _arg("old_client", "0") == "1" and role == "host":
			Lan.set("peer_surrendered", false)
		var st := "finished=%s forfeit=%s result=%s text=%s winner=%d lan_state=%d terminated=%s peer_left=%s peer_surr=%s lp0=%d lp1=%d" % [str(scene.get("_finished")), str(scene.get("_forfeit_handled")), str(scene.get("_result") != null), str(scene.get("_text")).substr(0, 60), scene.get("_duel").winner(), Lan.state, str(Lan.terminated), Lan.peer_left_reason, str(Lan.get("peer_surrendered")), scene.get("_duel").m.u16(DuelMem.pl(0)), scene.get("_duel").m.u16(DuelMem.pl(1))]
		if st != _last_end:
			_last_end = st
			_log("scene f=%d %s" % [frames, st])
		await get_tree().process_frame
	_log("done scene")
	get_tree().quit(0)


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


## Cell assertion for the Joey --ss_engine path: read the NATIVE engine (the adapter's m is a read-only copy of
## engine memory, so an effect resolved on the adapter moves nothing) and compare field/GY against --expect_field /
## --expect_gy. Prints one machine-readable CELL line so the run asserts instead of relying on a reader's eye.
func _cell_check(d, tag: String) -> void:
	var eng = d.get("engine")
	if eng == null:
		eng = d
	var sp := int(_arg("ss_p", "0"))
	var fld: Array = []
	for z in 5:
		var id: int = CustomDuelOps.zone_id(eng, sp, z)
		if id != 0:
			fld.append(id)
	var gy: Array = []
	for i in CustomDuelOps.pile_count(eng, sp, CustomDuelOps.LOC_GRAVE):
		gy.append(CustomDuelOps.raw_id(eng, CustomDuelOps.pile_idx(eng, sp, CustomDuelOps.LOC_GRAVE, i)))
	var ef := str(_arg("expect_field", ""))
	var eg := str(_arg("expect_gy", ""))
	var ef_ids: Array = []
	if ef != "":
		for x in ef.split(","):
			ef_ids.append(int(x))
	var eg_ids: Array = []
	if eg != "":
		for x in eg.split(","):
			eg_ids.append(int(x))
	var ok := true
	for id in ef_ids:
		if not fld.has(id):
			ok = false
	for id in eg_ids:
		if not gy.has(id):
			ok = false
	var ef_n := int(_arg("expect_field_count", "-1"))
	var eg_n := int(_arg("expect_gy_count", "-1"))
	if ef_n >= 0 and fld.size() != ef_n:
		ok = false
	if eg_n >= 0 and gy.size() != eg_n:
		ok = false
	var dlg_open: bool = not (d.get("dialog_open") as Dictionary).is_empty()
	if dlg_open:
		ok = false
	_log("CELL %s engine_field=%s engine_gy=%s expect_field=%s expect_gy=%s field_count=%d/%d gy_count=%d/%d dialog_open=%s -> %s" % [tag, str(fld), str(gy), str(ef_ids), str(eg_ids), fld.size(), ef_n, gy.size(), eg_n, str(dlg_open), "PASS" if ok else "FAIL"])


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
		parts.append("P%d lp=%d field=%s gy=%s" % [p, CustomDuelOps.get_lp(d, p), str(f), str(gy)])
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
		"bls":
			# 2515 BLS: banish 1 LIGHT + 1 DARK from own GY (pile picks).
			hand = [2515, 2521]
		"sc":
			# 2649 Soul Crossing set in zone 5 with 4 tribute candidates and Obelisk in hand.
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2686, "zone": 3, "c": 0}, {"card": 2649, "zone": 5, "c": 1}]
			hand = [2500]
		"gig":
			# 2585 Gigarays Gandora: send 2 other monsters from hand/field to the GY. Candidates: 2528 + 2544 on
			# the field, 2510 + 2511 in hand; the picker lists field monsters first, then hand monsters.
			mine = [{"card": 2528, "zone": 0, "c": 0}, {"card": 2544, "zone": 1, "c": 0}]
			hand = [2585, 2510, 2511]
		"sc4":
			# 2649 Soul Crossing set in zone 5 with 4 monsters on the field and Obelisk in hand.
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2686, "zone": 3, "c": 0}, {"card": 2649, "zone": 5, "c": 1}]
			hand = [2500]
		"sc3":
			# 2649 Soul Crossing in HAND with Obelisk and 4 tribute candidates on the field.
			mine = [{"card": 2686, "zone": 0, "c": 0}, {"card": 2690, "zone": 1, "c": 0}, {"card": 2692, "zone": 2, "c": 0}, {"card": 2686, "zone": 3, "c": 0}]
			hand = [2649, 2500]
	if name == "bls":
		var gb: Array = [1, 5, 1]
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
var _last_lp := ""
func _watch_lp() -> void:
	var st := "lp_me=%d lp_rival=%d phase=%d turnbyte=%02x field=[%s]" % [CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1), (duel.m.u16(0xa133f2) >> 1) & 7, duel.m.u8(0xa133f2), _field()]
	if st != _last_lp:
		_last_lp = st
		_log("LP f=%d %s" % [frames, st])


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
func _script_attack(f: int) -> void:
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
		if f % 10 != 0:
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
func _piles() -> String:
	var out := ""
	for pl in 2:
		for lc in [11, 14]:
			var ids := []
			for i in CustomDuelOps.pile_count(duel, pl, lc):
				ids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, lc, i)))
			out += " p%d%s=%s" % [pl, "hand" if lc == 11 else "gy", str(ids)]
	return out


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


var _def_ticks := 0
## Defender (non-driver) answering the response window like the link scenario: Yes on the question, then hover and click own S/T slot 0.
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
