extends Node
## Type 8/9 auto-end pair cell. Two clients over a LOCAL relay, the REAL duel scene on each side, no
## input from either one, and the turn clock driven to zero so the auto-end path
## (_online_step_auto_end) is reached in seconds instead of after a 120 s turn.
##
## WHAT IT ASSERTS: a type 8 window ("Discard from your hand.", msg 0xeb) opened in a running online
## duel, and it was closed by the engine routine f578be0 running to completion - not by the window
## merely going away, and not by a set_frame_input press. The completion is the load-bearing evidence
## and the only thing that can pass this cell; the sampled opening is corroboration, because a window
## that opens and closes between two 50 ms samples is invisible to the opening counter. The evidence for "the routine ran" is the
## routine's own state byte 0xa1617d reaching 2 (the consume branch: it decrements the discard
## counter 0xa16101 and returns 1) together with 0xa16101 dropping. A press writes neither: it writes
## input memory that nothing reads while the engine is parked in the window.
##
## WHAT IT DOES NOT MEASURE, and nobody should quote it as if it did: the 0xa161b0 seat read. An
## online duel never presents a window owned by the rival - measured here across every type 8 window
## in these runs, on both machines, every one had 0xa161b0 = 0, and the non-turn machine raised no
## window at all while the rival held the turn (it waits for the rival's command). So the seat read
## is UNEXERCISED by this cell: at owner 0 it resolves to player 0 and is behaviourally identical to
## the hardcoded read it replaced, and no run here shows it helping at any other owner. Proving it
## would need an online path that raises a rival-owned type 8/9 window; this rig has none, and a
## hot-seat variant would measure the local duel while claiming the online one.
##
##
##   godot --headless --path game res://tests/duel_harness/type89_autoend_pair.tscn -- \
##       --role=host|guest --data=DIR --relay=ws://127.0.0.1:8111 --codefile=/tmp/f --seconds=70 --force=1
##
## Exit code 0 = the cell passed, 1 = it failed. Only the guest (the turn player that reaches the
## discard) reports the verdict; the host logs its own trace for the record.

var role := ""
var scene: Node
var game := "yugi"
var _last_k := ""
var _forced_turn := -1
var _type8_open := 0
var _type8_closed_ok := 0
var _type8_owners := {}
var _counter_drops := 0
var _last_c101 := -1
var _auto_calls_in_type8 := 0
var _auto_fail_seen := 0
var _conceded := false
var _lost := false
var _trace: Array = []

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _log(s: String) -> void:
	print("[%s %6d ms] %s" % [role, Time.get_ticks_msec(), s])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	role = _arg("role", "host")
	var relay := _arg("relay", "ws://127.0.0.1:8111")
	var codefile := _arg("codefile", "/tmp/type89-room.txt")
	game = _arg("game", "yugi")
	var data := _arg("data", "")
	var seconds := float(_arg("seconds", "70"))
	var force := _arg("force", "1") == "1"
	await get_tree().process_frame
	if role == "host":
		var err: int = Lan.host_online(relay, "Host", game, "competitive")
		_log("host_online err=%d" % err)
		var t0 := Time.get_ticks_msec()
		while Lan.room_code == "" and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		_log("room code %s" % Lan.room_code)
		var f := FileAccess.open(codefile, FileAccess.WRITE)
		f.store_string(Lan.room_code)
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
	_log("lan state=%d players=%d is_host=%s err=%s" % [Lan.state, Lan.players(), str(Lan.is_host), Lan.status_error])
	if Lan.state != Lan.State.CONNECTED:
		_log("CELL type89_autoend FAIL reason=no_online_session")
		get_tree().quit(1)
		return
	Paths.data_dir = data
	Game.current_game = game
	Game.duel_mode = 3
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var deck := {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}
	Game.lan_local_deck = deck.duplicate(true)
	Game.lan_rival_deck = deck.duplicate(true)
	Game.lan_seed = 1234
	var path := "res://scenes/duel/normal_duel.gd"
	scene = load(path).new(game, 1 if role == "host" else 0)
	get_tree().root.add_child(scene)
	Game._screen = scene
	_log("scene started %s" % path)
	var start := Time.get_ticks_msec()
	var next_tick := 0.0
	while true:
		await get_tree().create_timer(0.05, true, false, true).timeout
		var el := float(Time.get_ticks_msec() - start) / 1000.0
		if scene != null and is_instance_valid(scene):
			_sample()
			if force:
				_force_clock()
		if el >= next_tick:
			next_tick += 10.0
			_log("t=%.0f %s" % [el, _state()])
		if el >= seconds:
			break
	_log("END elapsed=%.1f %s" % [float(Time.get_ticks_msec() - start) / 1000.0, _state()])
	var ok := _verdict()
	get_tree().quit(0 if ok else 1)


## Drives the turn clock to zero on MY turn, once per turn, so the auto-end runs now instead of
## after 120 s. Nothing else is touched: the auto-end, the dialog and the engine are the real ones.
func _force_clock() -> void:
	var t = scene.get("_online_timer")
	if t == null:
		return
	if int(t.get("turn_owner")) != 0:
		return
	if bool(t.get("auto_ending")):
		return
	if (int(scene.get("_duel").m.u16(0xa133f2)) & 1) != 0:
		return
	if float(t.get("turn_left")) > 0.5:
		t.set("turn_left", 0.3)
		_forced_turn = 0


func _sample() -> void:
	var d = scene.get("_duel")
	if d == null:
		return
	var dlg: Dictionary = d.dialog_open
	var dt := int(dlg.get("type", -1)) if not dlg.is_empty() else -1
	var dm := int(dlg.get("msg", -1)) if not dlg.is_empty() else -1
	var dc := int(dlg.get("count", -1)) if not dlg.is_empty() else -1
	var owner := int(d.m.u32(0xa161b0)) & 1
	var c101 := int(d.m.u8(0xa16101))
	var c17d := int(d.m.u8(0xa1617d))
	var h0 := int(d.m.u8(DuelMem.pl(0) + 2))
	var h1 := int(d.m.u8(DuelMem.pl(1) + 2))
	var tick := int(scene.get("_online_auto_tick"))
	var ex := int(d.executed)
	var tb := int(d.m.u16(0xa133f2))
	var fin := bool(scene.get("_finished"))
	var t = scene.get("_online_timer")
	var auto := bool(t.get("auto_ending")) if t != null else false
	var afail := int(t.get("auto_fail")) if t != null else -1
	var conc := bool(t.get("local_conceded")) if t != null else false
	var prev_type8 := _last_k.split("|")[0] == "8"
	if dt == 8 and not prev_type8:
		_type8_open += 1
		_type8_owners[owner] = int(_type8_owners.get(owner, 0)) + 1
		_log("TYPE8 OPEN msg=%d count=%d owner=%d hand=%d/%d c101=%d c17d=%d tick=%d ex=%d turn=%02x" % [dm, dc, owner, h0, h1, c101, c17d, tick, ex, tb])
	if dt == 8 and auto:
		_auto_calls_in_type8 += 1
	if _last_c101 >= 0 and c101 < _last_c101:
		_counter_drops += 1
		_log("COUNTER %d -> %d c17d=%d (dialog=%d) tick=%d ex=%d" % [_last_c101, c101, c17d, dt, tick, ex])
		if c17d == 2:
			_type8_closed_ok += 1
			_log("ROUTINE COMPLETE: f578be0 consumed a discard (0xa1617d=2, 0xa16101 %d -> %d)" % [_last_c101, c101])
	_last_c101 = c101
	if prev_type8 and dt != 8:
		_log("TYPE8 CLOSED c101=%d c17d=%d hand=%d/%d tick=%d ex=%d turn=%02x fin=%s" % [c101, c17d, h0, h1, tick, ex, tb, str(fin)])
	var k := "%d|%d|%d|%d|%d|%d|%d|%s|%d" % [dt, dm, owner, c101, c17d, h0, h1, str(auto), afail]
	if k != _last_k:
		_trace.append("t=%.1f dlg=%d/%d owner=%d c101=%d c17d=%d h=%d/%d auto=%s afail=%d tick=%d ex=%d turn=%02x fin=%s" % [
			float(Time.get_ticks_msec()) / 1000.0, dt, dm, owner, c101, c17d, h0, h1, str(auto), afail, tick, ex, tb, str(fin)])
		_last_k = k
	if afail > _auto_fail_seen:
		_auto_fail_seen = afail
		_log("AUTO_FAIL %d" % afail)
	if conc and not _conceded:
		_conceded = true
		_log("LOCAL_CONCEDED")
	if bool(scene.get("_forfeit_handled")) and role == "guest":
		_lost = true


func _state() -> String:
	if scene == null or not is_instance_valid(scene):
		return "no scene"
	var d = scene.get("_duel")
	var tb := 0
	if d != null:
		tb = int(d.m.u16(0xa133f2))
	var t = scene.get("_online_timer")
	var ts := "timer=?"
	if t != null:
		ts = "own=%.0f opp=%.0f owner=%d auto=%s auto_ends=%d afail=%d" % [
			float(t.get("turn_left")), float(t.get("opponent_turn_left")), int(t.get("turn_owner")),
			str(t.get("auto_ending")), int(t.get("auto_ends")), int(t.get("auto_fail"))]
	var dlg := ""
	if d != null and not d.dialog_open.is_empty():
		dlg = "dlg=%d/%d count=%d" % [int(d.dialog_open.get("type", -1)), int(d.dialog_open.get("msg", -1)), int(d.dialog_open.get("count", -1))]
	return "turn=%02x finished=%s handled=%s %s %s" % [
		tb, str(scene.get("_finished")), str(scene.get("_forfeit_handled")), dlg, ts]


func _verdict() -> bool:
	var owners := ""
	for k in _type8_owners:
		owners += "owner%d=%d " % [k, _type8_owners[k]]
	_log("TRACE_BEGIN")
	for line in _trace:
		print("TRACE " + str(line))
	_log("TRACE_END")
	_log("MEASURED type8_open=%d (%s) routine_complete=%d counter_drops=%d auto_calls_in_type8=%d auto_fail=%d lost=%s" % [
		_type8_open, owners, _type8_closed_ok, _counter_drops, _auto_calls_in_type8, _auto_fail_seen, str(_lost)])
	if role != "guest":
		_log("CELL type89_autoend N/A role=%s (the guest holds the turn that reaches the discard)" % role)
		return true
	# The load-bearing evidence is the routine completion, not the sampled opening: this cell samples
	# every 50 ms and a window that opens and closes between two samples is invisible to the opening
	# counter, which is a false RED if it is allowed to decide (measured: routine_complete=5,
	# counter_drops=5, auto_fail=0, lost=false and the old rule printed no_type8_window_opened). So
	# zero completions never pass, whatever the openings say, and one completion is enough.
	if _type8_closed_ok < 1:
		_log("CELL type89_autoend FAIL reason=type8_window_never_closed_by_f578be0 auto_calls_in_type8=%d auto_fail=%d" % [_auto_calls_in_type8, _auto_fail_seen])
		return false
	if _lost:
		_log("CELL type89_autoend FAIL reason=duel_lost_by_timeout_after_discard_window")
		return false
	_log("CELL type89_autoend PASS type8_open=%d routine_complete=%d lost=false" % [_type8_open, _type8_closed_ok])
	return true
