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
			if int(_arg("handmon", "0")) > 0:
				mc.append(int(_arg("handmon", "0")))
			decks.append({"main": mc, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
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
			rival = [{"card": trap, "zone": 5, "c": 1}] if _arg("mode", "hand") == "field" else []
		var drv_hand: Array = [trap] if _arg("mode", "hand") == "hand" else []
		var hold_hand: Array = [dragon, int(_arg("handmon", "0"))] if int(_arg("handmon", "0")) > 0 else [dragon]
		# both sims must agree on both hands (local player is p0 on each side), else the driver's sim cannot see the holder's hand
		var my_hand: Array = drv_hand if _is_driver() else hold_hand
		var rival_hand: Array = hold_hand if _is_driver() else drv_hand
		var w := duel.apply_scenario({"hands": [my_hand, rival_hand], "field": [mine, rival], "grave": [[], []], "lp": []})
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
		if scen == "link":
			_script_input(frames)
		var ok: bool = duel.frame()
		if scen == "link":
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
		if not NetLatencyTrace.active():
			NetLatencyTrace.begin("action")
			NetLatencyTrace.mark("click")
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
