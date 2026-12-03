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
	if scen == "setact":
		decks.clear()
		for _p in 2:
			var sc_main := PackedInt32Array()
			for i in 40:
				sc_main.append(2521)
			sc_main.append(card)
			sc_main.append(2907)
			sc_main.append(2901)
			sc_main.append(2902)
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
	var tap := Tap.new()
	tap.owner_client = self
	duel.start_network(decks, 1 if role == "host" else 0, 1234, tap if _arg("trace", "0") == "1" else Lan)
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
			sa_gy = [[2842, 2901, 2902], [2901, 2902]]
		var sa_w := duel.apply_scenario({"hands": [[card] if _is_driver() else [], [] if _is_driver() else [card]], "field": [[{"card": 2907, "zone": 0, "c": 0}], sa_rival], "grave": sa_gy, "lp": []})
		_log("setact scenario warnings=%s" % str(sa_w))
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
	if _arg("pickhook", "") != "":
		# Answers the in-effect prompts (ask_pick / ask_optional) that a headless client cannot show; logs every one.
		var pick_i := int(_arg("pickhook", "0"))
		CustomDuelOps.net_test_hook = func(kind: String, text: String, extra: Dictionary) -> Dictionary:
			var opts: Array = extra.get("declare_options", [])
			_log("HOOK %s '%s' mode=%s options=%s -> val=%d" % [kind, text.substr(0, 40), str(extra.get("declare_mode", "")), str(opts), clampi(pick_i, 0, maxi(opts.size() - 1, 0))])
			return {"yes": true, "val": clampi(pick_i, 0, maxi(opts.size() - 1, 0))}
	_log("duel started")
	while frames < max_frames:
		Lan._poll()
		if scen == "link" or scen == "setact":
			_script_input(frames)
		var ok: bool = duel.frame()
		if scen == "link" or scen == "setact":
			duel.set_frame_input(0, 0, {}, -1)
			_watch()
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
	_log("done: hand=%s field=%s %s" % [str(duel.m.u8(0xa133f2)), _field(), " ".join(piles)])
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
		duel.set_frame_input(0x200 if f % 10 == 0 else 0, 0, hv, -1)
		if f % 10 == 0:
			_sa_clicks += 1
			_log("SETACT hand click f=%d hover=%d mask=%04x" % [f, hv["card"], duel.m.u16(0xa1340a)])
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

func _run_scene(data: String, game: String, max_frames: int) -> void:
	Paths.data_dir = data
	Game.current_game = game
	Game.duel_mode = 3
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521 + (i % 2))
	var deck := {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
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
	while frames < max_frames:
		frames += 1
		if role == "guest" and _arg("via", "engine") == "click" and frames >= sf and not done:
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
		if role == "guest" and frames == sf and not done and _arg("via", "engine") != "click":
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


## --scenario=attack: LP, phase and turn on both machines, logged whenever they change (the numbers to compare across clients).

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

